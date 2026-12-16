# github actions workflow access to the KMS keys that environments/<env> creates (templates/kms).
# Key IDs are random, so keys are matched by the tag Owner = pipeline 
# https://docs.aws.amazon.com/kms/latest/developerguide/abac.html

# Plan role - read only
data "aws_iam_policy_document" "github_plan_kms" {
  statement {
    sid       = "ListAliases"
    actions   = ["kms:ListAliases"]
    resources = ["*"] # action does not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }
  }

  statement {
    sid = "ReadPipelineKeys"
    actions = [
      "kms:DescribeKey",
      "kms:GetKeyPolicy",
      "kms:GetKeyRotationStatus",
      "kms:ListResourceTags",
    ]
    resources = [local.kms_key_arns]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }
}

resource "aws_iam_role_policy" "github_plan_kms" {
  name   = "${var.environment}-github-plan-kms"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_kms.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_kms" {
  statement {
    sid       = "ListAliases"
    actions   = ["kms:ListAliases"]
    resources = ["*"] # action does not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }
  }

  # Only keys created with the tag can be created at all
  statement {
    sid       = "CreatePipelineKeys"
    actions   = ["kms:CreateKey"]
    resources = ["*"] # action does not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "TagNewPipelineKeys"
    actions   = ["kms:TagResource"]
    resources = [local.kms_key_arns]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "ManagePipelineKeys"
    actions = [
      "kms:DescribeKey",
      "kms:GetKeyPolicy",
      "kms:GetKeyRotationStatus",
      "kms:ListResourceTags",
      "kms:PutKeyPolicy",
      "kms:EnableKeyRotation",
      "kms:UpdateKeyDescription",
      "kms:TagResource",
      "kms:UntagResource",
      "kms:ScheduleKeyDeletion",
      "kms:CreateAlias",
      "kms:UpdateAlias",
      "kms:DeleteAlias",
    ]
    resources = [local.kms_key_arns]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "ManagePipelineAliases"
    actions   = ["kms:CreateAlias", "kms:UpdateAlias", "kms:DeleteAlias"]
    resources = local.kms_alias_arns
  }

  statement {
    sid       = "DenyTaggingStateKey"
    effect    = "Deny"
    actions   = ["kms:TagResource"]
    resources = [aws_kms_key.terraform_state.arn]
  }
}

resource "aws_iam_policy" "github_apply_kms" {
  name   = "${var.environment}-github-apply-kms"
  policy = data.aws_iam_policy_document.github_apply_kms.json
}

resource "aws_iam_role_policy_attachment" "github_apply_kms" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_kms.arn
}

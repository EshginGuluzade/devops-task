# github actions workflow access to the ECR repository that environments/<env> creates (templates/ecr).

# Plan role - read only
data "aws_iam_policy_document" "github_plan_ecr" {
  statement {
    sid = "ReadRepository"
    actions = [
      "ecr:DescribeRepositories",
      "ecr:DescribeImages", # data "aws_ecr_image" in services/health-check
      "ecr:GetLifecyclePolicy",
      "ecr:GetRepositoryPolicy",
      "ecr:ListTagsForResource",
    ]
    resources = [local.ecr_repository_arn]
  }
}

resource "aws_iam_role_policy" "github_plan_ecr" {
  name   = "${var.environment}-github-plan-ecr"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_ecr.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_ecr" {
  statement {
    sid = "ManageRepository"
    actions = [
      "ecr:CreateRepository",
      "ecr:DeleteRepository",
      "ecr:DescribeRepositories",
      "ecr:PutImageScanningConfiguration",
      "ecr:PutImageTagMutability",
      "ecr:PutLifecyclePolicy",
      "ecr:GetLifecyclePolicy",
      "ecr:DeleteLifecyclePolicy",
      "ecr:SetRepositoryPolicy",
      "ecr:GetRepositoryPolicy",
      "ecr:DeleteRepositoryPolicy",
      "ecr:DescribeImages",
      "ecr:ListTagsForResource",
      "ecr:TagResource",
      "ecr:UntagResource",
    ]
    resources = [local.ecr_repository_arn]
  }

  statement {
    sid       = "EcrGrantsOnPipelineKeys"
    actions   = ["kms:CreateGrant", "kms:RetireGrant"]
    resources = [local.kms_key_arns]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }

    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["ecr.eu-west-1.amazonaws.com"]
    }
  }
}

resource "aws_iam_policy" "github_apply_ecr" {
  name   = "${var.environment}-github-apply-ecr"
  policy = data.aws_iam_policy_document.github_apply_ecr.json
}

resource "aws_iam_role_policy_attachment" "github_apply_ecr" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_ecr.arn
}

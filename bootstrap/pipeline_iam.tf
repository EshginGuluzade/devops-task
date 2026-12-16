# github actions workflow access to the IAM roles that environments/<env> creates for workloads
# Only the exact role names in local.workload_role_arns

# Plan role - read only
data "aws_iam_policy_document" "github_plan_iam" {
  statement {
    sid = "ReadWorkloadRoles"
    actions = [
      "iam:GetRole",
      "iam:GetRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
    ]
    resources = local.workload_role_arns
  }
}

resource "aws_iam_role_policy" "github_plan_iam" {
  name   = "${var.environment}-github-plan-iam"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_iam.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_iam" {
  statement {
    sid = "ManageWorkloadRoles"
    actions = [
      "iam:CreateRole",
      "iam:DeleteRole",
      "iam:GetRole",
      "iam:UpdateRole",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:PutRolePolicy",
      "iam:GetRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole",
    ]
    resources = local.workload_role_arns
  }

  # API Gateway rejected scoped policy on its account-level CloudWatch role - so it gets the AWS managed one.
  statement {
    sid       = "AttachApiGatewayLoggingPolicy"
    actions   = ["iam:AttachRolePolicy", "iam:DetachRolePolicy"]
    resources = [local.api_gateway_cloudwatch_role_arn]

    condition {
      test     = "ArnEquals"
      variable = "iam:PolicyARN"
      values   = [local.api_gateway_logging_policy_arn]
    }
  }
}

resource "aws_iam_policy" "github_apply_iam" {
  name   = "${var.environment}-github-apply-iam"
  policy = data.aws_iam_policy_document.github_apply_iam.json
}

resource "aws_iam_role_policy_attachment" "github_apply_iam" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_iam.arn
}

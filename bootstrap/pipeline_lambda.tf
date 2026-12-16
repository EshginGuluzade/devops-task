# github actions workflow access to the health-check Lambda that environments/<env> creates (templates/lambda):
# the function, its log group, its security group, and passing its role (the role itself is in pipeline_iam.tf).
# https://docs.aws.amazon.com/lambda/latest/dg/configuration-vpc.html

# Plan role - read only
data "aws_iam_policy_document" "github_plan_lambda" {
  statement {
    sid = "ReadFunction"
    actions = [
      "lambda:GetFunction",
      "lambda:ListVersionsByFunction",
      "lambda:ListTags", # GetFunction returns tags only with this
    ]
    resources = [local.health_check_function_arn]
  }

  statement {
    sid       = "ReadLogGroup"
    actions   = ["logs:ListTagsForResource"]
    resources = [local.health_check_log_group_arn, "${local.health_check_log_group_arn}:*"]
  }

  statement {
    sid       = "DescribeSecurityGroupRules"
    actions   = ["ec2:DescribeSecurityGroupRules"]
    resources = ["*"] # action does not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }
  }
}

resource "aws_iam_role_policy" "github_plan_lambda" {
  name   = "${var.environment}-github-plan-lambda"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_lambda.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_lambda" {
  statement {
    sid = "ManageFunction"
    actions = [
      "lambda:CreateFunction",
      "lambda:DeleteFunction",
      "lambda:GetFunction",
      "lambda:GetFunctionConfiguration",
      "lambda:ListVersionsByFunction",
      "lambda:ListTags",
      "lambda:TagResource",
      "lambda:UntagResource",
      "lambda:UpdateFunctionConfiguration",
    ]
    resources = [local.health_check_function_arn]
  }

  statement {
    sid       = "PassFunctionRole"
    actions   = ["iam:PassRole"]
    resources = [local.health_check_role_arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com"]
    }
  }

  # Lambda checks the subnets and security groups with the caller's permissions (Describe* are in pipeline_vpc.tf)
  statement {
    sid       = "VerifyFunctionNetwork"
    actions   = ["ec2:GetSecurityGroupsForVpc"]
    resources = ["${local.ec2_arn_prefix}:vpc/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "ManageLogGroup"
    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:TagLogGroup",
      "logs:UntagResource",
    ]
    resources = [local.health_check_log_group_arn, "${local.health_check_log_group_arn}:*"]
  }

  # Security group: created with the tag, only inside the pipeline VPC
  statement {
    sid       = "CreateTaggedSecurityGroup"
    actions   = ["ec2:CreateSecurityGroup"]
    resources = ["${local.ec2_arn_prefix}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "CreateSecurityGroupInsidePipelineVpc"
    actions   = ["ec2:CreateSecurityGroup"]
    resources = ["${local.ec2_arn_prefix}:vpc/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "AuthorizeEgressOnPipelineSecurityGroups"
    actions   = ["ec2:AuthorizeSecurityGroupEgress"]
    resources = ["${local.ec2_arn_prefix}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "CreateTaggedSecurityGroupRules"
    actions   = ["ec2:AuthorizeSecurityGroupEgress"]
    resources = ["${local.ec2_arn_prefix}:security-group-rule/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid     = "TagOnCreate"
    actions = ["ec2:CreateTags"]
    resources = [
      "${local.ec2_arn_prefix}:security-group/*",
      "${local.ec2_arn_prefix}:security-group-rule/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["CreateSecurityGroup", "AuthorizeSecurityGroupEgress"]
    }
  }

  # RevokeSecurityGroupEgress and tags on pipeline security groups are already in pipeline_vpc.tf
  statement {
    sid       = "DeletePipelineSecurityGroups"
    actions   = ["ec2:DeleteSecurityGroup"]
    resources = ["${local.ec2_arn_prefix}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }
}

resource "aws_iam_policy" "github_apply_lambda" {
  name   = "${var.environment}-github-apply-lambda"
  policy = data.aws_iam_policy_document.github_apply_lambda.json
}

resource "aws_iam_role_policy_attachment" "github_apply_lambda" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_lambda.arn
}

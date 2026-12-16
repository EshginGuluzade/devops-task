# Plan role - read only
data "aws_iam_policy_document" "github_plan_apigateway" {
  statement {
    sid     = "ReadPipelineApis"
    actions = ["apigateway:GET"]
    resources = [
      "${local.apigateway_arn_prefix}/restapis/*",
      "${local.apigateway_arn_prefix}/apikeys/*",
      "${local.apigateway_arn_prefix}/usageplans/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  # One setting per account and Region, no tags
  statement {
    sid       = "ReadAccountSettings"
    actions   = ["apigateway:GET"]
    resources = ["${local.apigateway_arn_prefix}/account"]
  }

  statement {
    sid       = "ReadAccessLogGroup"
    actions   = ["logs:ListTagsForResource"]
    resources = [local.health_check_api_log_group_arn, "${local.health_check_api_log_group_arn}:*"]
  }

  statement {
    sid       = "ReadInvokePermission"
    actions   = ["lambda:GetPolicy"]
    resources = [local.health_check_function_arn]
  }
}

resource "aws_iam_role_policy" "github_plan_apigateway" {
  name   = "${var.environment}-github-plan-apigateway"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_apigateway.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_apigateway" {
  statement {
    sid     = "CreateTaggedApis"
    actions = ["apigateway:POST"]
    resources = [
      "${local.apigateway_arn_prefix}/restapis",
      "${local.apigateway_arn_prefix}/apikeys",
      "${local.apigateway_arn_prefix}/usageplans",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "ManagePipelineApis"
    actions = [
      "apigateway:GET",
      "apigateway:POST",
      "apigateway:PUT",
      "apigateway:PATCH",
      "apigateway:DELETE",
    ]
    resources = [
      "${local.apigateway_arn_prefix}/restapis/*",
      "${local.apigateway_arn_prefix}/apikeys/*",
      "${local.apigateway_arn_prefix}/usageplans/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "ManageTags"
    actions = [
      "apigateway:GET",
      "apigateway:PUT",
      "apigateway:DELETE",
    ]
    resources = ["${local.apigateway_arn_prefix}/tags/*"]
  }

  # aws_api_gateway_account - the cloudwatch role API Gateway uses for logging
  statement {
    sid = "ManageAccountSettings"
    actions = [
      "apigateway:GET",
      "apigateway:PATCH",
    ]
    resources = ["${local.apigateway_arn_prefix}/account"]
  }

  statement {
    sid       = "PassCloudWatchRole"
    actions   = ["iam:PassRole"]
    resources = [local.api_gateway_cloudwatch_role_arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["apigateway.amazonaws.com"]
    }
  }

  statement {
    sid = "ManageAccessLogGroup"
    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:TagLogGroup",
      "logs:UntagResource",
    ]
    resources = [local.health_check_api_log_group_arn, "${local.health_check_api_log_group_arn}:*"]
  }

  # aws_lambda_permission - lets this API invoke the function
  statement {
    sid = "ManageInvokePermission"
    actions = [
      "lambda:AddPermission",
      "lambda:RemovePermission",
      "lambda:GetPolicy",
    ]
    resources = [local.health_check_function_arn]
  }
}

resource "aws_iam_policy" "github_apply_apigateway" {
  name   = "${var.environment}-github-apply-apigateway"
  policy = data.aws_iam_policy_document.github_apply_apigateway.json
}

resource "aws_iam_role_policy_attachment" "github_apply_apigateway" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_apigateway.arn
}

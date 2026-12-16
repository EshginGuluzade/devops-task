# github actions workflow access to the DynamoDB table that environments/<env> creates (templates/dynamodb).

# Plan role - read only
data "aws_iam_policy_document" "github_plan_dynamodb" {
  statement {
    sid = "ReadTable"
    actions = [
      "dynamodb:DescribeTable",
      "dynamodb:DescribeContinuousBackups",
      "dynamodb:DescribeTimeToLive",
      "dynamodb:ListTagsOfResource",
    ]
    resources = [local.requests_table_arn]
  }
}

resource "aws_iam_role_policy" "github_plan_dynamodb" {
  name   = "${var.environment}-github-plan-dynamodb"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_dynamodb.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_dynamodb" {
  statement {
    sid = "ManageTable"
    actions = [
      "dynamodb:CreateTable",
      "dynamodb:UpdateTable",
      "dynamodb:DeleteTable",
      "dynamodb:DescribeTable",
      "dynamodb:DescribeContinuousBackups",
      "dynamodb:UpdateContinuousBackups",
      "dynamodb:DescribeTimeToLive",
      "dynamodb:ListTagsOfResource",
      "dynamodb:TagResource",
      "dynamodb:UntagResource",
    ]
    resources = [local.requests_table_arn]
  }

  statement {
    sid       = "DynamodbGrantsOnPipelineKeys"
    actions   = ["kms:CreateGrant"]
    resources = [local.kms_key_arns]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }

    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["dynamodb.eu-west-1.amazonaws.com"]
    }
  }
}

resource "aws_iam_policy" "github_apply_dynamodb" {
  name   = "${var.environment}-github-apply-dynamodb"
  policy = data.aws_iam_policy_document.github_apply_dynamodb.json
}

resource "aws_iam_role_policy_attachment" "github_apply_dynamodb" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_dynamodb.arn
}

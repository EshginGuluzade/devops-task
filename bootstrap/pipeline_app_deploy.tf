# Role for the app workflow (.github/workflows/app.yml): push the image to ECR and point the Lambda at it.
# Terraform will own the infra side - this role will only update the image

data "aws_iam_policy_document" "github_app_deploy_trust" {
  statement {
    sid     = "GithubAppEnvironment"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${local.github_sub_prefix}:environment:${var.environment}-app"]
    }
  }
}

resource "aws_iam_role" "github_app_deploy" {
  name               = "${var.environment}-github-app-deploy"
  description        = "Assumed by GitHub Actions in the ${var.environment}-app environment to push the image and deploy the Lambda code"
  assume_role_policy = data.aws_iam_policy_document.github_app_deploy_trust.json
}

# https://docs.aws.amazon.com/AmazonECR/latest/userguide/image-push-iam.html
data "aws_iam_policy_document" "github_app_deploy" {
  statement {
    sid       = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # action does not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }
  }

  statement {
    sid = "PushImage"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages", 
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = [local.ecr_repository_arn]
  }

  statement {
    sid = "DeployFunctionCode"
    actions = [
      "lambda:GetFunction", # skip the deploy while the function doesn't exist
      "lambda:GetFunctionConfiguration", 
      "lambda:UpdateFunctionCode",
    ]
    resources = [local.health_check_function_arn]
  }
}

resource "aws_iam_role_policy" "github_app_deploy" {
  name   = "${var.environment}-github-app-deploy"
  role   = aws_iam_role.github_app_deploy.id
  policy = data.aws_iam_policy_document.github_app_deploy.json
}

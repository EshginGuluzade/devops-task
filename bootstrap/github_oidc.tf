# https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws
# https://docs.github.com/en/actions/reference/security/oidc

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com" # iss claim
  client_id_list = ["sts.amazonaws.com"]                         # aud claim
  # TODO: check if we need thumbprint_list = [] 
  # it seems aws checks the cert against its own trusted root CAs
}

# For terraform plan workflow - read-only
data "aws_iam_policy_document" "github_plan_trust" {
  statement {
    sid     = "GithubPullRequest"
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
      values   = ["${local.github_sub_prefix}:pull_request"]
    }
  }
}

resource "aws_iam_role" "github_plan" {
  name               = "${var.environment}-github-plan"
  description        = "Assumed by GitHub Actions on pull requests to run terraform plan"
  assume_role_policy = data.aws_iam_policy_document.github_plan_trust.json
}

data "aws_iam_policy_document" "github_plan_state" {
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.terraform_state.arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.terraform_state.arn}/${local.environment_state_key}"]
  }

  statement {
    sid       = "UseStateLock"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.terraform_state.arn}/${local.environment_state_key}.tflock"]
  }

  statement {
    sid       = "UseStateKey"
    actions   = ["kms:DescribeKey", "kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.terraform_state.arn]
  }
}

resource "aws_iam_role_policy" "github_plan_state" {
  name   = "${var.environment}-github-plan-state"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_state.json
}

# For terraform apply workflow - write access (runs only from main branch)
data "aws_iam_policy_document" "github_apply_trust" {
  statement {
    sid     = "GithubEnvironment"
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
      values   = ["${local.github_sub_prefix}:environment:${var.environment}"]
    }
  }
}

# Apply role permissions are managed policies now (aws_iam_policy + attachment), one per pipeline_*.tf file:
# all inline policies on role share 10240 chars limit, which the apply role hit at API Gateway.
# https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html
resource "aws_iam_role" "github_apply" {
  name               = "${var.environment}-github-apply"
  description        = "Assumed by GitHub Actions in the ${var.environment} environment to run terraform apply"
  assume_role_policy = data.aws_iam_policy_document.github_apply_trust.json
}

data "aws_iam_policy_document" "github_apply_state" {
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.terraform_state.arn]
  }

  statement {
    sid       = "ReadWriteState"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["${aws_s3_bucket.terraform_state.arn}/${local.environment_state_key}"]
  }

  statement {
    sid       = "UseStateLock"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.terraform_state.arn}/${local.environment_state_key}.tflock"]
  }

  statement {
    sid       = "UseStateKey"
    actions   = ["kms:DescribeKey", "kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.terraform_state.arn]
  }
}

resource "aws_iam_policy" "github_apply_state" {
  name   = "${var.environment}-github-apply-state"
  policy = data.aws_iam_policy_document.github_apply_state.json
}

resource "aws_iam_role_policy_attachment" "github_apply_state" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_state.arn
}

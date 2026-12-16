# github actions workflow access to the VPC that environments/<env> creates (templates/vpc).

# Plan role - read only
data "aws_iam_policy_document" "github_plan_vpc" {
  statement {
    sid = "DescribeNetwork"
    actions = [
      "ec2:DescribeVpcs",
      "ec2:DescribeSubnets",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeNetworkAcls",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribePrefixLists",
      "ec2:DescribeFlowLogs",
      "logs:DescribeLogGroups",
    ]
    resources = ["*"] # actions do not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }
  }

  statement {
    sid       = "ReadPipelineVpcAttributes"
    actions   = ["ec2:DescribeVpcAttribute"]
    resources = ["${local.ec2_arn_prefix}:vpc/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "ReadFlowLogsLogGroup"
    actions   = ["logs:ListTagsForResource"]
    resources = [local.flow_logs_log_group_arn, "${local.flow_logs_log_group_arn}:*"]
  }
}

resource "aws_iam_role_policy" "github_plan_vpc" {
  name   = "${var.environment}-github-plan-vpc"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.github_plan_vpc.json
}

# Apply role - read + write
data "aws_iam_policy_document" "github_apply_vpc" {
  statement {
    sid = "DescribeNetwork"
    actions = [
      "ec2:DescribeVpcs",
      "ec2:DescribeSubnets",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "ec2:DescribeNetworkAcls",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribePrefixLists",
      "ec2:DescribeFlowLogs",
      "logs:DescribeLogGroups",
    ]
    resources = ["*"] # actions do not support resource-level permissions

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-west-1"]
    }
  }

  # New resources must be created with the tag
  statement {
    sid = "CreateTaggedResources"
    actions = [
      "ec2:CreateVpc",
      "ec2:CreateSubnet",
      "ec2:CreateRouteTable",
      "ec2:CreateVpcEndpoint",
      "ec2:CreateFlowLogs",
    ]
    resources = [
      "${local.ec2_arn_prefix}:vpc/*",
      "${local.ec2_arn_prefix}:subnet/*",
      "${local.ec2_arn_prefix}:route-table/*",
      "${local.ec2_arn_prefix}:vpc-endpoint/*",
      "${local.ec2_arn_prefix}:vpc-flow-log/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "CreateInsidePipelineVpc"
    actions = [
      "ec2:CreateSubnet",
      "ec2:CreateRouteTable",
      "ec2:CreateVpcEndpoint",
      "ec2:CreateFlowLogs",
    ]
    resources = [
      "${local.ec2_arn_prefix}:vpc/*",
      "${local.ec2_arn_prefix}:route-table/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid       = "TagOnCreate"
    actions   = ["ec2:CreateTags"]
    resources = local.vpc_resource_arns

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["CreateVpc", "CreateSubnet", "CreateRouteTable", "CreateVpcEndpoint", "CreateFlowLogs"]
    }
  }

  # Terraform tags default security groups first, then removes its rules
  statement {
    sid       = "TagDefaultSecurityGroup"
    actions   = ["ec2:CreateTags"]
    resources = ["${local.ec2_arn_prefix}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "ManagePipelineNetwork"
    actions = [
      "ec2:DescribeVpcAttribute",
      "ec2:AssociateRouteTable",
      "ec2:DisassociateRouteTable",
      "ec2:ModifyVpcEndpoint",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:CreateTags",
      "ec2:DeleteTags",
      "ec2:DeleteVpc",
      "ec2:DeleteSubnet",
      "ec2:DeleteRouteTable",
      "ec2:DeleteVpcEndpoints",
      "ec2:DeleteFlowLogs",
    ]
    resources = local.vpc_resource_arns

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Owner"
      values   = [local.owner_tag]
    }
  }

  statement {
    sid = "ManageFlowLogsLogGroup"
    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:TagLogGroup",
      "logs:UntagResource",
    ]
    resources = [local.flow_logs_log_group_arn, "${local.flow_logs_log_group_arn}:*"]
  }

  statement {
    sid       = "PassFlowLogsRole"
    actions   = ["iam:PassRole"]
    resources = [local.flow_logs_role_arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

resource "aws_iam_policy" "github_apply_vpc" {
  name   = "${var.environment}-github-apply-vpc"
  policy = data.aws_iam_policy_document.github_apply_vpc.json
}

resource "aws_iam_role_policy_attachment" "github_apply_vpc" {
  role       = aws_iam_role.github_apply.name
  policy_arn = aws_iam_policy.github_apply_vpc.arn
}

locals {
  issuer_host_path  = trimprefix(var.issuer_url, "https://")
  subject_pattern   = "v1:env:${var.environment_id}:*"
  oidc_provider_arn = var.existing_oidc_provider == null ? aws_iam_openid_connect_provider.chalk[0].arn : var.existing_oidc_provider.arn
}

moved {
  from = aws_iam_openid_connect_provider.chalk
  to   = aws_iam_openid_connect_provider.chalk[0]
}

resource "aws_iam_openid_connect_provider" "chalk" {
  count = var.existing_oidc_provider == null ? 1 : 0

  url            = var.issuer_url
  client_id_list = ["sts.amazonaws.com"]
  tags           = var.tags
}

data "aws_iam_policy_document" "chalk_assume_role" {
  lifecycle {
    precondition {
      condition     = try(endswith(local.oidc_provider_arn, ":oidc-provider/${local.issuer_host_path}"), false)
      error_message = "The OIDC provider ARN must match issuer_url."
    }
  }

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.issuer_host_path}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.issuer_host_path}:sub"
      values   = [local.subject_pattern]
    }
  }
}

resource "aws_iam_role" "chalk" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.chalk_assume_role.json
  tags               = var.tags
}

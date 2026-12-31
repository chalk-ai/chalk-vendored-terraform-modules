# Plan offline with the real IAM policy document renderer.
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  skip_region_validation      = true
}

variables {
  issuer_url     = "https://api.chalk.ai"
  environment_id = "chlk618429b5"
  role_name      = "chalk-chlk618429b5"
}

run "creates_provider_by_default" {
  command = plan

  assert {
    condition = (
      length(aws_iam_openid_connect_provider.chalk) == 1 &&
      aws_iam_openid_connect_provider.chalk[0].url == var.issuer_url &&
      contains(aws_iam_openid_connect_provider.chalk[0].client_id_list, "sts.amazonaws.com")
    )
    error_message = "The default provider must trust the Chalk issuer for AWS STS."
  }
}

run "shares_provider_and_scopes_role_to_environment" {
  command = plan

  variables {
    existing_oidc_provider = { arn = "arn:aws:iam::123456789012:oidc-provider/api.chalk.ai" }
  }

  assert {
    condition = (
      length(aws_iam_openid_connect_provider.chalk) == 0 &&
      output.oidc_provider_arn == var.existing_oidc_provider.arn
    )
    error_message = "Reusing a provider must return its ARN without creating a duplicate."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.chalk.assume_role_policy).Statement[0].Principal.Federated == var.existing_oidc_provider.arn &&
      jsondecode(aws_iam_role.chalk.assume_role_policy).Statement[0].Condition.StringEquals["api.chalk.ai:aud"] == "sts.amazonaws.com" &&
      jsondecode(aws_iam_role.chalk.assume_role_policy).Statement[0].Condition.StringLike["api.chalk.ai:sub"] == "v1:env:${var.environment_id}:*"
    )
    error_message = "The role must trust the shared provider only for this environment and audience."
  }
}

run "rejects_provider_for_another_issuer" {
  command = plan

  variables {
    existing_oidc_provider = { arn = "arn:aws:iam::123456789012:oidc-provider/other.example.com" }
  }

  expect_failures = [data.aws_iam_policy_document.chalk_assume_role]
}

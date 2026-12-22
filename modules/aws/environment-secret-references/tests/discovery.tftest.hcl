mock_provider "aws" {}

variables {
  environment_id = "example"
}

run "exact_environment_and_owner" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secrets.environment
    values = {
      arns = [
        "arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-matching-123456",
        "arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-wrong-environment-123456",
        "arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-wrong-owner-123456",
        "arn:aws:secretsmanager:us-east-2:123456789012:secret:unrelated-123456",
      ]
    }
  }

  override_data {
    target = data.aws_secretsmanager_secret.environment["arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-matching-123456"]
    values = {
      name = "env-example-matching"
      tags = { environment = "example", "chalk.ai/managed-by" = "chalk" }
    }
  }

  override_data {
    target = data.aws_secretsmanager_secret.environment["arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-wrong-environment-123456"]
    values = {
      name = "env-example-wrong-environment"
      tags = { environment = "other", "chalk.ai/managed-by" = "chalk" }
    }
  }

  override_data {
    target = data.aws_secretsmanager_secret.environment["arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-wrong-owner-123456"]
    values = {
      name = "env-example-wrong-owner"
      tags = { environment = "example", "chalk.ai/managed-by" = "other" }
    }
  }

  override_data {
    target = data.aws_secretsmanager_secret.environment["arn:aws:secretsmanager:us-east-2:123456789012:secret:unrelated-123456"]
    values = {
      name = "unrelated"
      tags = { environment = "example", "chalk.ai/managed-by" = "chalk" }
    }
  }

  assert {
    condition = output.secret_arns_by_name == tomap({
      "env-example-matching" = "arn:aws:secretsmanager:us-east-2:123456789012:secret:env-example-matching-123456"
    })
    error_message = "Discovery must return only the exact ARN matching the name, environment tag, and Chalk ownership tag."
  }
}

run "no_secrets" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secrets.environment
    values = { arns = [] }
  }

  assert {
    condition     = length(output.secret_arns_by_name) == 0
    error_message = "An environment without discovered secrets must return an empty map."
  }
}

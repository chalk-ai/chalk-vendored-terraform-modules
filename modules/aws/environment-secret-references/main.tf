terraform {
  required_version = ">= 1.3"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

variable "environment_id" {
  description = "The Chalk environment ID whose managed AWS secret references should be discovered."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]+$", var.environment_id))
    error_message = "Provide a non-empty Chalk environment ID containing only letters, digits, underscores, or hyphens."
  }
}

locals {
  secret_name_prefix = "env-${var.environment_id}-"
}

data "aws_secretsmanager_secrets" "environment" {
  filter {
    name   = "name"
    values = [local.secret_name_prefix]
  }
}

data "aws_secretsmanager_secret" "environment" {
  for_each = toset(data.aws_secretsmanager_secrets.environment.arns)
  arn      = each.value
}

output "secret_arns_by_name" {
  description = "Exact AWS Secret ARNs keyed by physical Secrets Manager name for the specified Chalk environment."
  value = tomap({
    for arn, secret in data.aws_secretsmanager_secret.environment : secret.name => arn
    if startswith(secret.name, local.secret_name_prefix) &&
    lookup(secret.tags, "environment", "") == var.environment_id &&
    lookup(secret.tags, "chalk.ai/managed-by", "") == "chalk"
  })
}

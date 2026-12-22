# AWS Chalk environment secret references

Discover the AWS Secrets Manager ARNs for Chalk-managed environment secrets. Use the ARN output for an IAM policy that needs exact secret resources. The module reads secret metadata and creates no resources or IAM grants.

```hcl
module "chalk_environment_secret_references" {
  source         = "git::https://github.com/chalk-ai/chalk-vendored-terraform-modules.git//modules/aws/environment-secret-references"
  environment_id = "example-environment"
}

output "chalk_secret_arns" {
  value = values(module.chalk_environment_secret_references.secret_arns_by_name)
}
```

Configure the AWS provider for the account and region where Chalk stores the secrets. The provider identity needs `secretsmanager:ListSecrets`, `secretsmanager:DescribeSecret`, and `secretsmanager:GetResourcePolicy`. The lookup requires a name beginning with `env-<environment_id>-` and exact matches for the `environment` and `chalk.ai/managed-by` tags. The output maps physical AWS names to ARNs. Logical Chalk secret IDs come from Chalk's environment secrets API.

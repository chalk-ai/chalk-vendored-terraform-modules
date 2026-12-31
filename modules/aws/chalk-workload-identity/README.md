# AWS Chalk workload identity

Requires the AWS provider `>= 5.81.0`. By default this module creates an IAM
OIDC provider and an IAM role for one Chalk environment.

```hcl
module "chalk_workload_identity" {
  source = "git::https://github.com/chalk-ai/chalk-vendored-terraform-modules.git//modules/aws/chalk-workload-identity?ref=<release-tag>"

  issuer_url     = "https://api.chalk.ai"
  environment_id = "chlk618429b5"
  role_name      = "chalk-chlk618429b5"
}
```

- `issuer_url`: exact Chalk token `iss` claim.
- Role trust: `aud = sts.amazonaws.com`; `sub = v1:env:<environment_id>:*`.
- Workload setup: enable `container_spec.chalk_workload_identity`.
- Token exchange: pass `ConnectClient().get_workload_identity_token("sts.amazonaws.com")` to STS `AssumeRoleWithWebIdentity` with `role_arn`.
- Role permissions: attach IAM policies separately.

## Share a provider across environments

AWS allows one OIDC provider per issuer URL in each account. Keep the provider
in the module that created it. For each additional environment, pass its ARN
and choose a distinct role name.

```hcl
module "chalk_workload_identity_staging" {
  source = "git::https://github.com/chalk-ai/chalk-vendored-terraform-modules.git//modules/aws/chalk-workload-identity?ref=<release-tag>"

  issuer_url     = "https://api.chalk.ai"
  environment_id = "chlk12345678"
  role_name      = "chalk-chlk12345678"
  existing_oidc_provider = {
    arn = module.chalk_workload_identity.oidc_provider_arn
  }
}
```

You can also supply the ARN of a provider managed outside this module. It must
match `issuer_url` and include `sts.amazonaws.com` in its client ID list.
Only the provider owner manages its tags and lifecycle.

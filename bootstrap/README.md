# Bootstrap

This folder creates what CI/CD pipeline needs before it can run. It is applied from a laptop with aws admin access. The pipeline never runs it - so it can not change its own permissions.

Per as account it creates:

- the S3 bucket for Terraform state and the KMS key that encrypts it
- the GitHub OIDC provider
- three roles for GitHub Actions: `<env>-github-plan`, `<env>-github-apply`, `<env>-github-app-deploy`

| File | What is inside |
| --- | --- |
| `terraform_state.tf` | state bucket and its KMS key |
| `github_oidc.tf` | OIDC provider, plan and apply roles, their access to the state |
| `pipeline_*.tf` | what the plan and apply roles can do, one file per area (kms, vpc, ecr, ...) |
| `terraform.sh` | wrapper to run Terraform against the right account |

## You need

- AWS CLI profiles named `staging` and `production` with admin access
- Terraform 1.11 - 1.17.1
- GitHub CLI (`gh`)

## First time in a new account

The state bucket does not exist yet, so the first apply uses the local state file. After the bucket is created the state is moved to S3.

The steps below are for staging. For production repeat steps 2 - 4 with `production`.

**1. Tell Terraform which GitHub repo can assume the roles** (once, same for both accounts)

```bash
gh api 'repos/{owner}/{repo}' --jq '"\(.owner.login)@\(.owner.id)/\(.name)@\(.id)"'
```

Put the result into `bootstrap/github.auto.tfvars`:

```hcl
github_repository = "<result>"
```

**2. Switch to local state for now**

Create `bootstrap/backend_override.tf`:

```hcl
terraform {
  backend "local" {}
}
```

**3. Apply**

```bash
cd bootstrap
export AWS_PROFILE=staging
terraform init -reconfigure
terraform apply -var="environment=staging"
```

**4. Move the state into the new bucket**

```bash
rm backend_override.tf
account_id=$(aws sts get-caller-identity --query Account --output text)
kms_key_arn=$(aws kms describe-key --key-id alias/staging-terraform-state --query KeyMetadata.Arn --output text)
terraform init -migrate-state -backend-config="bucket=staging-terraform-state-$account_id" -backend-config="kms_key_id=$kms_key_arn"
```

Answer `yes` when Terraform asks to copy the state. Then delete the local leftovers, otherwise the next account would start from this account's state:

```bash
rm -f terraform.tfstate terraform.tfstate.backup
```

## Every time after first apply

```bash
./bootstrap/terraform.sh plan staging
./bootstrap/terraform.sh apply staging
```

Same with `production`. One folder is used for two accounts, so the script points Terraform at the right account on every run: it sets the AWS profile, finds that account's bucket and KMS key, runs `terraform init -reconfigure` and then the command.

## When do I need to run it again

The plan and apply roles can only touch the resources listed in `pipeline_*.tf`. So when the Terraform code needs a new type of resource, the permission comes first:

1. Add the permission in `pipeline_<resource or some logical name>.tf`: read for the plan role, read and write for the apply role.
2. Apply it to both accounts with `terraform.sh`.
3. Open the PR. The permission change and the new resource can be in the same PR, but the permission must be applied before the PR's plan runs, because the plan needs it.

# Serverless health-check API

Terraform deploys Nodejs Lambda API to separate staging and production AWS accounts. The API accepts authenticated `GET` and `POST` requests at `/health`, logs each accepted request, and saves it to DynamoDB.

## Architecture

The AWS Organization has one management and two workload accounts: `Staging` and `Production` - the `Management` account has no application resources, it is only used for billing and SSO. 

- Each workload account has its own VPC, API gateway, Lambda, Docker registry, and DynamoDB table. 

- API Gateway is the public HTTPS entry point - the VPC itself has no internet gateway.

```mermaid
flowchart LR
  subgraph org[AWS Organization]
    mgmt[Management account: billing and SSO only]
    subgraph staging[Staging account]
      sApi[API Gateway REST API]
      subgraph svpc[Staging VPC — no internet route]
        sLambda[Lambda in private subnets]
        sEndpoint[DynamoDB gateway endpoint]
        sLambda -->|HTTPS egress only| sEndpoint
      end
      sDb[(Staging DynamoDB)]
      sApi -->|Invoke| sLambda
      sEndpoint --> sDb
    end
    subgraph production[Production account]
      pApi[API Gateway REST API]
      subgraph pvpc[Production VPC — no internet route]
        pLambda[Lambda in private subnets]
        pEndpoint[DynamoDB gateway endpoint]
        pLambda -->|HTTPS egress only| pEndpoint
      end
      pDb[(Production DynamoDB)]
      pApi -->|Invoke| pLambda
      pEndpoint --> pDb
    end
  end
  client -->|HTTPS + API key| sApi
  client -->|HTTPS + API key| pApi
```

- Lambda can write only to its environment's dynamoDB table, and IAM policy requires the request to use that VPC's DynamoDB endpoint. 
  - The DynamoDB table uses a customer-managed KMS key and point-in-time recovery. 

- API Gateway is the only public part. It requires an API key, throttles, and rejects a POST without payload before it reaches to Lambda

## Repo layout
```
app/                    Lambda code, tests, Dockerfile
templates/              Reusable resources that includes "best" practices
stack/                  Composed module: what every aws account/environment needs once (for ex: all accounts needs VPC setup)
services/               Composed module: Contains Lambda services that are built from templates
environments/<env>/     The only place Terraform runs - each environment folder passes its own settings to the modules
bootstrap/              Setup for TF state bucket, GitHub OIDC provider and the pipeline roles. Applied from my laptop
```

Each account has two state files in its own S3 bucket: one for `bootstrap/` and one for `environments/<env>/`. The CI/CD pipeline can only reach environment state file.

## Prerequisites

**AWS**

1. An Organization with a staging and a production account, and AWS CLI profiles named `staging` and `production` with admin access. They are used only for bootstrap.
2. Bootstrap both accounts. This creates the state bucket, the OIDC provider and the three pipeline roles. The steps are in [bootstrap/README.md](bootstrap/README.md).

**GitHub**

| What | Name | Setting |
| --- | --- | --- |
| Secrets | `STAGING_AWS_ACCOUNT_ID`, `PRODUCTION_AWS_ACCOUNT_ID` | the only secrets, there are no AWS keys (actually account ids are not secrets but from the beginning i treated them as secret and did not chnage them later - consider it as tech debt) |
| Environments | `staging`, `production`, `production-app` | Restricted to only deployment branch: `main` |
| Environment | `staging-app` | any branch is allowed - this github environment must allow non-main branch runs for on-demand staging releases |
| Labels | `staging`, `production` | `./scripts/workflow-prerequisites.sh` creates labels that will be used by terraform apply job|
| Ruleset on `main` | `main-required-checks` | `Terraform plan` must pass and the branch must be up to date before PR is merged to main. You can't bypass checks |
| Ruleset on `main` | `main-review` | PRs are required to have 1 approval before merge. Repo admin can bypass |


No long-lived AWS credentials are stored in GitHub. Each job assumes its environment-specific IAM role through GitHub OIDC.

## CI/CD

**Infrastructure:** 

- You open PR and Terraform Plan github action workflow starts running - Workflow uses only `github-plan` IAM roles which have only read access.

- Every PR runs formatting, validation, and Trivy Terraform configuration checks, then creates read-only plans for both aws accounts in parallel. 

- Each plan job puts one or both of the labels (`staging` or `production`) in PR based on detected infra changes per environment

- After merge, the Terraform Apply workflow reads those labels and re-plans/applies only changed environments, staging first then production. Terraform apply workflow uses dedicated `github-apply` role which has read+write access on infra.
 
- Trivy configuration scanning runs again before apply. There is no separate manual production approval: the required PR review is the approval gate.

**Application:** 

- You open [PR](https://github.com/EshginGuluzade/devops-task/pull/18) which chnages `app/` folder files. The App workflow starts running

- The app workflow runs unit tests, Trivy dependency scanning and builds an image, and scans the image before deployment. 

- Actions are pinned to commit SHAs and are expected to be updated by the dependabot

- A merge to `main` builds and deploys the same commit-SHA-tagged image to staging and then production. 

- Terraform creates the Lambda service from the first built image, then ignores image changes - because after the terraform creates service resources, the app workflow will own the later code releases.

## Deploy to staging

### Infrastructure change

1. Open PR ([example](https://github.com/EshginGuluzade/devops-task/pull/17)) with the Terraform change. Wait for checks and both account plans.
2. Confirm the terraform plan output and `staging` label show the intended staging changes. The label is added automatically when that plan has changes.
3. Get the required approval, then merge. The apply workflow applies staging; it applies production only if that PR also has the `production` label and staging succeeded.
    - In case, your infra change contains both staging and prod but you want to deploy only staging then you can remove `production` label and merge. Since `production` is removed apply workflow will only apply staging environment.

### Application change

1. Open PR ([example](https://github.com/EshginGuluzade/devops-task/pull/18)) and wait for checks to finish.
2. To try the branch changes in staging, open **Actions → App → Run workflow** ([example](https://github.com/EshginGuluzade/devops-task/actions/runs/49854617213)), select the branch, and run it. This deploys to staging only. 
3. If you are satisfied with app changes then merge to `main` so that it will be deployed to prouction too.


## Test the API

After Terraform apply, the environment outputs include `health_check_url` and `health_check_api_key_id`. Retrieve the key value using credentials for the aws account:

```sh
aws apigateway get-api-key --api-key <health_check_api_key_id> --include-value --query value --output text
```

Then set `API_URL` and `API_KEY` to those values and call:

```sh
curl -i -H "x-api-key: $API_KEY" "$API_URL"
curl -i -X POST -H "x-api-key: $API_KEY" -H 'Content-Type: application/json' \
  -d '{"payload":"hello"}' "$API_URL"
```

| Request | Response |
| --- | --- |
| POST without `payload` | 400 |
| no API key or a wrong one | 403 |
| over the rate limit or the daily quota | 429 |

### Test my deployment

If you want to test my own deployment, both environments are running:

| Environment | URL |
| --- | --- |
| Staging | `https://xvfs98q2t5.execute-api.eu-west-1.amazonaws.com/staging/health` |
| Production | `https://euklx5962b.execute-api.eu-west-1.amazonaws.com/production/health` |

You will need an API key. Each environment has its own key and both are here: https://eu.pwpush.com/p/eyavtk6kfw6qgqa/r

Small easter egg for you: the passphrase is the first name (all small letters) of the HR who sent me the invite for the technical interview with you.

```sh
API_URL="https://xvfs98q2t5.execute-api.eu-west-1.amazonaws.com/staging/health"
API_KEY="<staging key from the link>"

# 200 {"status":"healthy","message":"Request processed and saved."}
curl -i -H "x-api-key: $API_KEY" "$API_URL"
curl -i -X POST -H "x-api-key: $API_KEY" -H 'Content-Type: application/json' -d '{"payload":"hello"}' "$API_URL"

# 400 - no payload
curl -i -X POST -H "x-api-key: $API_KEY" -H 'Content-Type: application/json' -d '{}' "$API_URL"

# 403 - no API key
curl -i "$API_URL"
```

For production use the production URL and the production key.

## Design choices and assumptions

- **Separate AWS account per environment** 
  - The task does not say if I need to have shared or seprate aws accounts but `env-` prefix hints at one shared account. However, I went with one account per environment because it fully isolates production. 
    - In my opinion, with separate accounts the `env-`prefix does not add too much value, but the task asks for it so i implemented it too.

- **No `.tfvars` files**
  - Task mentions deploying a specific environment with a `.tfvars` file. I assumed this is meant for one root module shared by both environments. Here each environment has its own folder, so `environments/staging/main.tf` does the job of `staging.tfvars`. The differences between environments are still passed as variables to the modules (for ex: VPC CIDR, throttling limits, log retention).

- **"Deployment for staging"** 
  - Task mentions staging deployment - I assumed it is mostly about the app. Staging infrastructure lives in the repo like everything else, so it is applied only from `main` branch. Only the app changes can go to staging from non-main branch aka **on-demand deployment**

- **Least privilege** 
  - The CI/CD plan/apply roles started with zero permissions and got them one resource type at a time (`bootstrap/pipeline_*.tf`). Resources with a known name are matched by exact ARN. Resources with random IDs (ex: KMS keys) are matched by the tag `Owner = pipeline`.
    - honestly, i feel that bootstrap folder got a bit messier so it could be refactored to make it much more readable.
 
- **Scanning.** 
  - Trivy covers Terraform, npm dependencies and the image. The image scan fails only on CRITICAL because the AWS base image already had some HIGH findings. Actions are pinned by commit SHA and Dependabot updates them.

- **The app code is minimal** 
  - because it is not part of the evaluation. There are only a few unit tests and no e2e tests.

- **Commits and PRs**
  -  Until my CI/CD pipeline is ready I committed directly to main. Later all the changes are done by PRs.

## Possible next steps

- Review all TODOs and check which ones are relevant and needed to be implemented
- Implement `"Manual Deployment"` workflow that will allow to deploy specific environment terraform code - still only from `main` branch but it will just allow us to redeploy speific envs in case of any previous terraform apply failures, etc
- Implement drift detection workflow that can run daily
- Implement another secure pipeline to move manual run of bootsrap to specific pipeline - ideally separate than existing terraform plan/apply workflows

NOTE: I am not planning to commit any changes after 17.12.2026 13:00 UTC unless there is some kind of security incident that will force me to do
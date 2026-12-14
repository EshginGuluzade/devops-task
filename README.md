Serverless Health Check API

Stack: AWS, Terraform, Nodejs, Docker

## Initial plan:
- Create aws org with 2 different accounts under it. Note: Task does not mention if we should have shared account or different acounts per env but from resource name requiremtn, as I understand it is meant to have one aws account. However, I think it is better to have different aws accounts per staging and prod for complete separation and security reasons.
- Create sample docker img for lambda (no aws yet - just build locally)
- Bootstrap aws accounts - Use local state file for bootstrapping
- Conneect github to aws: use federated identity
- We will have 2 workflow: terraform plan and terraform apply. 
    - Plan should only have read access and will run only from the PR. 
    - Apply will have the write access and will run only from the master branch

Everhting till here will run from the local state file and directly commited to the master branch. After workflow setup is done, we can migrate the local state to S3, set up KMS, etc. And later all the chnages should be done by the PRs.

We can plan app architecture and the terraform directory structure once repo can do applies in AWS.
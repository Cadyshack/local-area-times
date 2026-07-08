# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

Terraform IaC for the "Local Area Times" AWS infrastructure — a Udacity cloud-security-hardening lab. The lab flow is: API Gateway → SQS → Lambda → EFS → EC2 web server. Most of that infrastructure (VPC, subnets, SQS queue, Lambda function, EFS filesystem) was provisioned by a Udacity-managed CloudFormation stack and is referenced from Terraform via hardcoded IDs (`data` sources or literal resource IDs) rather than managed as Terraform resources. Only the pieces explicitly built out in this repo (EC2 + its security group, the network ACL, and in-progress IAM/VPN work) are actual `resource` blocks.

`assets/info.txt` contains the lab's step-by-step task list (IAM users/groups/policies, SQS resource policy, VPN setup) — check it for the intended end state when working on `iam.tf` or `vpn.tf`.

## Commands

Standard Terraform workflow, run from the repo root:

```
terraform init      # required after pulling changes to main.tf's backend/provider block
terraform plan
terraform apply
terraform validate
terraform fmt
```

There is no test suite, linter config, or CI pipeline in this repo — validate changes with `terraform plan`/`validate` against the real AWS account (`us-east-1`, account `368783956026`).

State is remote: S3 backend, bucket `cc-local-area-time-terraform-state`, key `terraform.tfstate`, region `us-east-1` (see `main.tf`). Do not switch this to local state.

## Architecture notes

- **One `.tf` file per concern**: `main.tf` (provider + backend only), `ec2.tf` (web server instance + its security group), `network_acl.tf` (NACL + subnet association), `iam.tf` / `vpn.tf` (IAM and Site-to-Site VPN resources — currently empty placeholders, being filled in per the `assets/info.txt` steps). Keep new resources in the file matching their concern rather than growing `main.tf`.
- **Imported, not created**: `aws_instance.web` in `ec2.tf` was imported from a pre-existing CloudFormation-created instance (`import` block at the top of the file). Its `tags["aws:cloudformation:*"]` and `user_data` are in `lifecycle.ignore_changes` because CloudFormation still manages those out-of-band — don't remove that ignore list.
- **VPC/subnet are referenced, not owned**: `data.aws_vpc.main` and the hardcoded subnet ID (`subnet-07adb9e52f9959007`) point at CloudFormation-created network resources. Don't try to bring these under Terraform management as resources; keep referencing them by ID/data source.
- **EFS security group workaround** (`ec2.tf`, `aws_vpc_security_group_ingress_rule.efs_nfs_from_web`): the CloudFormation-managed EFS mount target's security group (`sg-017e6376dcdcfc7ca`) only allows NFS (port 2049) from the *original* instance SG (`sg-0d8b64e0b5195332c`). When the EC2 instance was moved to the new `web-sg-main` SG, EFS access silently broke — the mount succeeds at boot but file access hangs (NFS client stuck in D state), so httpd accepts connections but never responds. This rule explicitly grants the new SG access. If the Udacity lab is ever regenerated/reset, re-check whether this workaround is still needed (see `README.md`).
- **Security group swap pattern**: `aws_security_group.allow_http` (`web-sg-main`) uses `create_before_destroy` so the replacement SG exists before the old CloudFormation-provided SG is detached — preserves connectivity during apply.
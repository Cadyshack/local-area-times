# Local Area Times

> **Status:** Complete. All hardening steps below were implemented and verified against the live AWS lab environment. The lab has since been torn down (it ran in a time-boxed Udacity sandbox account), so the infrastructure is no longer live — this repo is kept as a portfolio reference for the Terraform implementation.

## Introduction

The Local Area Times, your area's finest newspaper, has recently launched a new Community News feature of its website. Local residents of your area can now upload photos of local events, along with a headline description. The image and headline will become part of the Community News page of the Local Area Times web site, running on an Amazon EC2-based web server. A simplified architecture diagram is provided below.

The current implementation is merely a proof-of-concept. This prototype system is functional, but was created as a demonstration only, without considering security best practices. Current security permissions are overbroad, exposing the Local Area Times to security threats.

You are the Security Engineer at The Local Area Times. You have been tasked with bringing this AWS-based solution into compliance with appropriate security controls. We are counting on you to defend this system from threats, both known and unknown. Good luck.

## Summary

In this project, you will apply the necessary security controls to this AWS solution. Follow the steps on the Instructions page to accomplish the following key goals:

1. Apply appropriate firewall controls to the Amazon VPC that includes the Local Area Times webserver to permit inbound web traffic only, and outbound responses to that traffic only.

2. Create an Identity and Access Management implementation that provides appropriate levels of control for the staff at Local Area Times, including the IT team, and Managers.

3. Configure policy settings on the serverless components of the Community News solution, including SQS and Lambda resources, granting the minimum necessary permissions to allow the solution to function.

4. Verify that the solution continues to function after hardening security settings.

5. Enable Virtual Private Network connectivity to the headquarters router from the AWS solution, to allow private administration of web servers in the future.

## Project Architecture

![Project Architecture](assets/aws-2025-horizontal-framework.jpeg)

## What this implements

Each goal from the Summary above maps to concrete Terraform resources in this repo:

| Goal | Implementation |
| --- | --- |
| 1. Firewall controls (inbound web traffic only) | [network_acl.tf](network_acl.tf) — NACL allowing inbound/outbound HTTP(S) only, associated to the public subnet; [ec2.tf](ec2.tf) — `web-sg-main` security group scoped to ports 80/443 inbound |
| 2. IAM for IT team and Managers | [iam.tf](iam.tf) — `Cloud-Technician-1/2` (full S3/EC2/SQS/Lambda access via `Cloud-Technician-Policy`, grouped under `Local-Area-Times-Tech-Team`) and `Editor-1`/`Manager-1` (read-only access via `Management-Policy`) |
| 3. Least-privilege SQS/Lambda policies | [iam.tf](iam.tf) — `LocalAreaTimesNewsUpdaterFunctionPolicy`, scoped to only the specific SQS queue, S3 bucket, and EFS filesystem the Lambda needs |
| 4. Solution continues to function post-hardening | Verified manually against the live lab (see [Known issues](#known-issues) for the one gap found and fixed along the way) |
| 5. VPN connectivity to HQ router | [vpn.tf](vpn.tf) — Virtual Private Gateway, Customer Gateway, and static-routed Site-to-Site VPN connection |

## Repository structure

| File | Purpose |
| --- | --- |
| [main.tf](main.tf) | Terraform/provider configuration and S3 remote state backend |
| [ec2.tf](ec2.tf) | Web server EC2 instance (imported from the CloudFormation-created instance) and its security group |
| [network_acl.tf](network_acl.tf) | Network ACL restricting the public subnet to HTTP/HTTPS traffic |
| [iam.tf](iam.tf) | IAM users, groups, and least-privilege policies for staff and the Lambda execution role |
| [vpn.tf](vpn.tf) | Site-to-Site VPN gateway, customer gateway, and connection |
| [docs/Local_Area_Times.docx](docs/Local_Area_Times.docx) | Project write-up with screenshots of the various security implementations from AWS Console |

Note: the VPC, subnet, SQS queue, Lambda function, and EFS filesystem were provisioned by a Udacity-managed CloudFormation stack and are referenced from Terraform by hardcoded ID rather than owned as `resource` blocks — only the pieces above are actual Terraform-managed resources.

## Usage

```bash
terraform init      # configures the S3 backend and providers
terraform plan       # preview changes
terraform apply      # apply changes
terraform validate   # validate configuration
terraform fmt         # format .tf files
```

Requires the AWS provider (`~> 6.0`, see [main.tf](main.tf)) and credentials for the target AWS account. As noted above, the account this was built against has since been decommissioned, so `plan`/`apply` will not succeed against it without pointing at an equivalent environment.

## Known issues

### EFS mount target security group is scoped to the original instance SG

The Udacity-provided CloudFormation stack creates the EFS mount target's security
group with an inbound NFS (port 2049) rule that only allows traffic from the
original EC2 instance's security group (`sg-0d8b64e0b5195332c`), rather than a
broader CIDR or a rule that's easy to extend. When the EC2 instance is imported
into Terraform and assigned a new security group (`web-sg-main` in `ec2.tf`), EFS
access breaks: the mount appears to succeed at boot, but any real file access
hangs indefinitely (NFS client stuck in D state), causing httpd to accept
connections but never respond.

This is worked around in `ec2.tf` via `aws_vpc_security_group_ingress_rule.efs_nfs_from_web`,
which explicitly grants the new SG access to the EFS mount target. This is a gap in
the course-provided infrastructure, not something that should have been necessary —
if you regenerate or reset the Udacity lab, check whether this is still needed.

### IAM Users created in none secure manner

The industry best practice for creating IAM users would be to use identity federation with temporary, auto-expiring credentials via an AWS role.
Furthermore, the approach I took reveals the security credentials of the users in plaintext in the state file. One approach to mitigate this issue
would have been to encrypt the output using a PGP key so that even though it round-trips through state, it's encrypted at rest where only the intended recipient can decrypt it.
Both these techniques were skipped because it was outside the scope of this course, and the whole infrastructure is running in a sandbox environment with limited budget associated to it.
The risk are not high in this case, but in a production environment, this would be an unacceptable security breach.

## License

This project is licensed under the [MIT License](LICENSE).

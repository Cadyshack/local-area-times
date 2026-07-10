# Local Area Times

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

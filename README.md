# Local Area Times

AWS infrastructure using Terraform as IaC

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

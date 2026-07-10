import {
  to = aws_instance.web
  identity = {
    id = "i-0b99fcbc07c9195fd"
  }
}

data "aws_vpc" "main" {
	id = "vpc-044a1d1452d37383a"
}

resource "aws_instance" "web" {
	ami                    = "ami-0f3caa1cf4417e51b"
	instance_type          = "t3.micro"
	subnet_id              = "subnet-07adb9e52f9959007"
	vpc_security_group_ids = [aws_security_group.allow_http.id]

	tags = {
		cloudlab = "c171281a4443295l13922766t1w368783956026"
		Name     = "LocalAreaTimes-WebServer"
	}

	lifecycle {
		ignore_changes = [
			tags["aws:cloudformation:logical-id"],
			tags["aws:cloudformation:stack-name"],
			tags["aws:cloudformation:stack-id"],
			user_data
		]
	}
}

resource "aws_security_group" "allow_http" {
	name        = "web-sg-main"
	description = "Allow HTTP/HTTPs inbound, all outbound"
	vpc_id      = data.aws_vpc.main.id

	tags = {
		Name = "HTTP-HTTPS-SecurityGroup"
	}

	lifecycle {
		create_before_destroy = true
	}
}

resource "aws_vpc_security_group_ingress_rule" "port_80" {
	security_group_id = aws_security_group.allow_http.id
	ip_protocol = "tcp"
	from_port = 80
	to_port = 80
	cidr_ipv4 = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "port_443" {
	security_group_id = aws_security_group.allow_http.id
	ip_protocol = "tcp"
	from_port = 443
	to_port = 443
	cidr_ipv4 = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_outbound" {
	security_group_id = aws_security_group.allow_http.id
	ip_protocol = "-1"
	cidr_ipv4 = "0.0.0.0/0"
}

// The Udacity-managed EFS mount target's security group only allowed NFS (port 2049)
// from the original CloudFormation-created instance SG (sg-0d8b64e0b5195332c), not from
// any replacement SG. Swapping the instance to our own web-sg-main here broke the EFS
// mount (NFS client hung in D state, httpd never responded) since that SG was never
// granted access. This rule grants it explicitly. This is a gap in the course-provided
// CloudFormation stack, not something we should have needed to add ourselves.
resource "aws_vpc_security_group_ingress_rule" "efs_nfs_from_web" {
	security_group_id            = "sg-017e6376dcdcfc7ca"
	ip_protocol                  = "tcp"
	from_port                    = 2049
	to_port                      = 2049
	referenced_security_group_id = aws_security_group.allow_http.id
}


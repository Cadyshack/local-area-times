resource "aws_network_acl" "web-nacl" {
	vpc_id = data.aws_vpc.main.id

	tags = {
		Name = "web-nacl"
	}
}


resource "aws_network_acl_rule" "inbound_http" {
	network_acl_id = aws_network_acl.web-nacl.id
	rule_number    = 100
	egress         = false
	protocol       = "tcp"
	rule_action    = "allow"
	cidr_block     = "0.0.0.0/0"
	from_port      = 80
	to_port        = 80
}

resource "aws_network_acl_rule" "inbound_https" {
	network_acl_id = aws_network_acl.web-nacl.id
	rule_number    = 110
	egress         = false
	protocol       = "tcp"
	rule_action    = "allow"
	cidr_block     = "0.0.0.0/0"
	from_port      = 443
	to_port        = 443
}

resource "aws_network_acl_rule" "outbound_http" {
	network_acl_id = aws_network_acl.web-nacl.id
	rule_number    = 100
	egress         = true
	protocol       = "tcp"
	rule_action    = "allow"
	cidr_block     = "0.0.0.0/0"
	from_port      = 80
	to_port        = 80
}

resource "aws_network_acl_rule" "outbound_https" {
	network_acl_id = aws_network_acl.web-nacl.id
	rule_number    = 110
	egress         = true
	protocol       = "tcp"
	rule_action    = "allow"
	cidr_block     = "0.0.0.0/0"
	from_port      = 443
	to_port        = 443
}

resource "aws_network_acl_rule" "outbound_custom_tcp" {
	network_acl_id = aws_network_acl.web-nacl.id
	rule_number    = 120
	egress         = true
	protocol       = "tcp"
	rule_action    = "allow"
	cidr_block     = "0.0.0.0/0"
	from_port      = 1024
	to_port        = 65535
}

# subnet-07adb9e52f9959007 is the provided public subnet id created for us already
resource "aws_network_acl_association" "web_public_subnet" {
	network_acl_id = aws_network_acl.web-nacl.id
	subnet_id      = "subnet-07adb9e52f9959007"
}
import {
  to = aws_instance.web
  identity = {
    id = "i-0b99fcbc07c9195fd"
  }
}

resource "aws_instance" "web" {
	ami                    = "ami-0f3caa1cf4417e51b"
	instance_type          = "t3.micro"
	subnet_id              = "subnet-07adb9e52f9959007"
	vpc_security_group_ids = ["sg-0d8b64e0b5195332c"]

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
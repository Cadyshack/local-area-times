# -----------------------------------------------------------------------------
# Virtual Private Gateway, attached to the Local Area Times VPC.
# -----------------------------------------------------------------------------

resource "aws_vpn_gateway" "main" {
  vpc_id = data.aws_vpc.main.id

  tags = {
    Name = "Local Area Times VGW"
  }
}

# -----------------------------------------------------------------------------
# Customer Gateway. This is a logical object representing the
# on-premises device (its public IP + routing type), not a resource inside the
# VPC. Static routing, so BGP is unused — but the API still requires an ASN.
# -----------------------------------------------------------------------------
resource "aws_customer_gateway" "main" {
  type       = "ipsec.1"
  ip_address = "99.99.99.99"
  bgp_asn    = 65000 # required by the API; ignored with static routing

  tags = {
    Name = "Local Area Times VPN Router"
  }
}

# -----------------------------------------------------------------------------
# Site-to-Site VPN connection between the VGW and the CGW, static
# routing. Target Gateway Type = Virtual Private Gateway.
# -----------------------------------------------------------------------------
resource "aws_vpn_connection" "main" {
  vpn_gateway_id      = aws_vpn_gateway.main.id
  customer_gateway_id = aws_customer_gateway.main.id
  type                = "ipsec.1"
  static_routes_only  = true

  tags = {
    Name = "Local Area Times VPN Connection"
  }
}

# Declare a static on-premises prefix on the connection.
resource "aws_vpn_connection_route" "onprem" {
  vpn_connection_id      = aws_vpn_connection.main.id
  destination_cidr_block = "192.168.0.0/16"
}
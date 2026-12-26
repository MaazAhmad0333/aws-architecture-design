# Task N8: The cost of IPv4 + Outbound-only IPv6 (Advanced, $0.00)
# PDF Reference: Pages 14-15 -> N8

# 1. Dual-Stack VPC (IPv4 + AWS-assigned /56 IPv6 block)
resource "aws_vpc" "main" {
  cidr_block                       = "10.0.0.0/16"
  assign_generated_ipv6_cidr_block = true
  tags                             = { Name = "rahbar-n8-vpc" }
}

# 2. Egress-Only Internet Gateway (Allows outbound IPv6, blocks ALL inbound IPv6!)
# Meets: Page 14 -> N8 ("app tier reaches IPv6 services, nothing on internet may open a connection to it")
resource "aws_egress_only_internet_gateway" "eigw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "rahbar-n8-eigw" }
}

# 3. Dual-Stack App Subnet (gets a /64 IPv6 CIDR slice from the VPC's /56)
resource "aws_subnet" "app_a" {
  vpc_id                          = aws_vpc.main.id
  cidr_block                      = "10.0.8.0/21"
  ipv6_cidr_block                 = cidrsubnet(aws_vpc.main.ipv6_cidr_block, 8, 1)
  assign_ipv6_address_on_creation = true
  availability_zone               = "${var.aws_region}a"
  tags                            = { Name = "rahbar-n8-app-a" }
}

# 4. App Route Table: IPv6 ::/0 -> Egress-Only Internet Gateway
resource "aws_route_table" "app" {
  vpc_id = aws_vpc.main.id
  route {
    ipv6_cidr_block        = "::/0"
    egress_only_gateway_id = aws_egress_only_internet_gateway.eigw.id
  }
  tags = { Name = "rahbar-n8-rt-app" }
}

resource "aws_route_table_association" "app_a" {
  subnet_id      = aws_subnet.app_a.id
  route_table_id = aws_route_table.app.id
}

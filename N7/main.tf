# Task N7: Connecting the partner and shared-services VPC (Advanced, COSTS MONEY)
# PDF Reference: Page 14 -> N7
# IMPORTANT: Transit Gateway attachments bill $0.05/hr each (~$0.20/hr total).
# Run ./teardown.sh the same sitting!

# -----------------------------------------------------------------------------
# 1. Four VPCs (dev, prod, shared-services, partner) + 1 Subnet Each
# -----------------------------------------------------------------------------
resource "aws_vpc" "dev" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "rahbar-n7-dev" }
}
resource "aws_subnet" "dev" {
  vpc_id            = aws_vpc.dev.id
  cidr_block        = "10.0.8.0/24"
  availability_zone = "${var.aws_region}a"
}

resource "aws_vpc" "prod" {
  cidr_block           = "10.2.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "rahbar-n7-prod" }
}
resource "aws_subnet" "prod" {
  vpc_id            = aws_vpc.prod.id
  cidr_block        = "10.2.8.0/24"
  availability_zone = "${var.aws_region}a"
}

resource "aws_vpc" "shared" {
  cidr_block           = "10.3.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "rahbar-n7-shared" }
}
resource "aws_subnet" "shared" {
  vpc_id            = aws_vpc.shared.id
  cidr_block        = "10.3.8.0/24"
  availability_zone = "${var.aws_region}a"
}

resource "aws_vpc" "partner" {
  cidr_block = "10.100.0.0/16"
  tags       = { Name = "rahbar-n7-partner" }
}
resource "aws_subnet" "partner" {
  vpc_id            = aws_vpc.partner.id
  cidr_block        = "10.100.1.0/24"
  availability_zone = "${var.aws_region}a"
}

# -----------------------------------------------------------------------------
# 2. Transit Gateway (Hub-and-Spoke Isolation)
# Meets: Page 14 -> N7 ("Dev and prod reach shared, NEVER each other; partner reaches tasks-api only")
# -----------------------------------------------------------------------------
resource "aws_ec2_transit_gateway" "hub" {
  description                     = "Rahbar Hub TGW"
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"
  tags                            = { Name = "rahbar-n7-tgw" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "dev" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  vpc_id             = aws_vpc.dev.id
  subnet_ids         = [aws_subnet.dev.id]
  tags               = { Name = "att-dev" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "prod" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  vpc_id             = aws_vpc.prod.id
  subnet_ids         = [aws_subnet.prod.id]
  tags               = { Name = "att-prod" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "shared" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  vpc_id             = aws_vpc.shared.id
  subnet_ids         = [aws_subnet.shared.id]
  tags               = { Name = "att-shared" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "partner" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  vpc_id             = aws_vpc.partner.id
  subnet_ids         = [aws_subnet.partner.id]
  tags               = { Name = "att-partner" }
}

# TGW Route Tables (Isolate dev vs prod)
resource "aws_ec2_transit_gateway_route_table" "dev" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  tags               = { Name = "tgw-rt-dev" }
}
resource "aws_ec2_transit_gateway_route_table_association" "dev" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.dev.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.dev.id
}
resource "aws_ec2_transit_gateway_route" "dev_to_shared" {
  destination_cidr_block         = "10.3.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.shared.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.dev.id
}

resource "aws_ec2_transit_gateway_route_table" "prod" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  tags               = { Name = "tgw-rt-prod" }
}
resource "aws_ec2_transit_gateway_route_table_association" "prod" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.prod.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.prod.id
}
resource "aws_ec2_transit_gateway_route" "prod_to_shared" {
  destination_cidr_block         = "10.3.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.shared.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.prod.id
}
resource "aws_ec2_transit_gateway_route" "prod_to_partner" {
  destination_cidr_block         = "10.100.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.partner.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.prod.id
}

resource "aws_ec2_transit_gateway_route_table" "shared" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  tags               = { Name = "tgw-rt-shared" }
}
resource "aws_ec2_transit_gateway_route_table_association" "shared" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.shared.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.shared.id
}
resource "aws_ec2_transit_gateway_route" "shared_to_dev" {
  destination_cidr_block         = "10.0.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.dev.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.shared.id
}
resource "aws_ec2_transit_gateway_route" "shared_to_prod" {
  destination_cidr_block         = "10.2.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.prod.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.shared.id
}

resource "aws_ec2_transit_gateway_route_table" "partner" {
  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  tags               = { Name = "tgw-rt-partner" }
}
resource "aws_ec2_transit_gateway_route_table_association" "partner" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.partner.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.partner.id
}
resource "aws_ec2_transit_gateway_route" "partner_to_tasks_api" {
  destination_cidr_block         = "10.2.8.0/24" # Only tasks-api subnet in prod
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.prod.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.partner.id
}

# -----------------------------------------------------------------------------
# 3. Private DNS (Services found by internal names, never IP)
# Meets: Page 14 -> N7 -> Checkbox 4
# -----------------------------------------------------------------------------
resource "aws_route53_zone" "internal" {
  name = "rahbar.internal"
  vpc { vpc_id = aws_vpc.shared.id }
  vpc { vpc_id = aws_vpc.dev.id }
  vpc { vpc_id = aws_vpc.prod.id }
}

resource "aws_route53_record" "monitoring" {
  zone_id = aws_route53_zone.internal.zone_id
  name    = "monitoring.rahbar.internal"
  type    = "A"
  ttl     = 60
  records = ["10.3.8.10"]
}

resource "aws_route53_record" "tasks_api" {
  zone_id = aws_route53_zone.internal.zone_id
  name    = "tasks-api.rahbar.internal"
  type    = "A"
  ttl     = 60
  records = ["10.2.8.10"]
}

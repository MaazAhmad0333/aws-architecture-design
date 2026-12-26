# Task N3: Internet egress for private servers (Advanced, COSTS MONEY)
# PDF Reference: Pages 11-12 -> N3
# IMPORTANT: Run ./teardown.sh right after ./verify.sh!

# -----------------------------------------------------------------------------
# 1. VPC & IGW (2 AZs used here to prove AZ failover while saving NAT credits)
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "rahbar-n3-vpc" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "rahbar-n3-igw" }
}

# Public Subnets (host the NAT Gateways)
resource "aws_subnet" "public_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.0.0/24"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n3-public-a" }
}

resource "aws_subnet" "public_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "${var.aws_region}b"
  tags              = { Name = "rahbar-n3-public-b" }
}

# App Subnets (private, need outbound internet via per-AZ NAT)
resource "aws_subnet" "app_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.8.0/21"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n3-app-a" }
}

resource "aws_subnet" "app_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.16.0/21"
  availability_zone = "${var.aws_region}b"
  tags              = { Name = "rahbar-n3-app-b" }
}

# DB Subnet (isolated, NO internet route!)
resource "aws_subnet" "db_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.32.0/24"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n3-db-a" }
}

# -----------------------------------------------------------------------------
# 2. Fixed Elastic IPs & Per-AZ NAT Gateways
# Meets: Page 11-12 -> N3 ("register fixed IPs with SMS provider; survive AZ failure")
# -----------------------------------------------------------------------------
resource "aws_eip" "nat_a" {
  domain = "vpc"
  tags   = { Name = "rahbar-n3-eip-a" }
}

resource "aws_eip" "nat_b" {
  domain = "vpc"
  tags   = { Name = "rahbar-n3-eip-b" }
}

resource "aws_nat_gateway" "nat_a" {
  allocation_id = aws_eip.nat_a.id
  subnet_id     = aws_subnet.public_a.id
  depends_on    = [aws_internet_gateway.igw]
  tags          = { Name = "rahbar-n3-nat-a" }
}

resource "aws_nat_gateway" "nat_b" {
  allocation_id = aws_eip.nat_b.id
  subnet_id     = aws_subnet.public_b.id
  depends_on    = [aws_internet_gateway.igw]
  tags          = { Name = "rahbar-n3-nat-b" }
}

# -----------------------------------------------------------------------------
# 3. Route Tables (Each App AZ routes to its OWN AZ's NAT Gateway; DB has local only)
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "rahbar-n3-rt-public" }
}
resource "aws_route_table_association" "pub_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "pub_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "app_a" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_a.id
  }
  tags = { Name = "rahbar-n3-rt-app-a" }
}
resource "aws_route_table_association" "app_a" {
  subnet_id      = aws_subnet.app_a.id
  route_table_id = aws_route_table.app_a.id
}

resource "aws_route_table" "app_b" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_b.id
  }
  tags = { Name = "rahbar-n3-rt-app-b" }
}
resource "aws_route_table_association" "app_b" {
  subnet_id      = aws_subnet.app_b.id
  route_table_id = aws_route_table.app_b.id
}

resource "aws_route_table" "db" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "rahbar-n3-rt-db" }
}
resource "aws_route_table_association" "db_a" {
  subnet_id      = aws_subnet.db_a.id
  route_table_id = aws_route_table.db.id
}

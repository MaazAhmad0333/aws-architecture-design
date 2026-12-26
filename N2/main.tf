# Task N2: The VPC layout (Core, $0.00)
# PDF Reference: Pages 10-11 -> N2

# -----------------------------------------------------------------------------
# 1. VPC & Internet Gateway (Mumbai dev: 10.0.0.0/16 from N1)
# Meets: Page 10 -> N2 -> Situation
# -----------------------------------------------------------------------------
resource "aws_vpc" "dev" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "rahbar-dev-vpc" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.dev.id
  tags   = { Name = "rahbar-dev-igw" }
}

# -----------------------------------------------------------------------------
# 2. Public Subnets (3 AZs for Load Balancers)
# Meets: Page 11 -> N2 -> Constraints 1 & 2 (Survives 1 AZ failure; only LB faces internet)
# -----------------------------------------------------------------------------
resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.0.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-public-a", Tier = "public" }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-public-b", Tier = "public" }
}

resource "aws_subnet" "public_c" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "${var.aws_region}c"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-public-c", Tier = "public" }
}

# -----------------------------------------------------------------------------
# 3. App Subnets (3 AZs, /21 = 2,043 usable IPs/AZ)
# Meets: Page 11 -> N2 -> Constraint 4 (No public IP by default)
# -----------------------------------------------------------------------------
resource "aws_subnet" "app_a" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.8.0/21"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-app-a", Tier = "app" }
}

resource "aws_subnet" "app_b" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.16.0/21"
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-app-b", Tier = "app" }
}

resource "aws_subnet" "app_c" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.24.0/21"
  availability_zone       = "${var.aws_region}c"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-app-c", Tier = "app" }
}

# -----------------------------------------------------------------------------
# 4. Database Subnets (3 AZs, isolated - NO route leaves the VPC!)
# Meets: Page 11 -> N2 -> Constraints 3 & 4
# -----------------------------------------------------------------------------
resource "aws_subnet" "db_a" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.32.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-db-a", Tier = "db" }
}

resource "aws_subnet" "db_b" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.33.0/24"
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-db-b", Tier = "db" }
}

resource "aws_subnet" "db_c" {
  vpc_id                  = aws_vpc.dev.id
  cidr_block              = "10.0.34.0/24"
  availability_zone       = "${var.aws_region}c"
  map_public_ip_on_launch = false
  tags                    = { Name = "rahbar-dev-db-c", Tier = "db" }
}

# -----------------------------------------------------------------------------
# 5. Route Tables (1 per tier)
# Meets: Page 11 -> N2 -> Acceptance Criteria Checkboxes 1 & 2
# -----------------------------------------------------------------------------

# Public Route Table: 0.0.0.0/0 -> Internet Gateway (for Load Balancers)
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.dev.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "rahbar-dev-rt-public" }
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "public_c" {
  subnet_id      = aws_subnet.public_c.id
  route_table_id = aws_route_table.public.id
}

# App Route Table: local VPC only (NAT Gateway added in N3)
resource "aws_route_table" "app" {
  vpc_id = aws_vpc.dev.id
  tags   = { Name = "rahbar-dev-rt-app" }
}

resource "aws_route_table_association" "app_a" {
  subnet_id      = aws_subnet.app_a.id
  route_table_id = aws_route_table.app.id
}
resource "aws_route_table_association" "app_b" {
  subnet_id      = aws_subnet.app_b.id
  route_table_id = aws_route_table.app.id
}
resource "aws_route_table_association" "app_c" {
  subnet_id      = aws_subnet.app_c.id
  route_table_id = aws_route_table.app.id
}

# DB Route Table: STRICTLY local VPC only (no route leaves the VPC)
resource "aws_route_table" "db" {
  vpc_id = aws_vpc.dev.id
  tags   = { Name = "rahbar-dev-rt-db" }
}

resource "aws_route_table_association" "db_a" {
  subnet_id      = aws_subnet.db_a.id
  route_table_id = aws_route_table.db.id
}
resource "aws_route_table_association" "db_b" {
  subnet_id      = aws_subnet.db_b.id
  route_table_id = aws_route_table.db.id
}
resource "aws_route_table_association" "db_c" {
  subnet_id      = aws_subnet.db_c.id
  route_table_id = aws_route_table.db.id
}

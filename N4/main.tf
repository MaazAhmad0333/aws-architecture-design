# Task N4: Filtering traffic between tiers (Core, $0.00)
# PDF Reference: Page 12 -> N4

# -----------------------------------------------------------------------------
# 1. VPC & 3 Tier Subnets (Self-contained so N4 runs standalone)
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags       = { Name = "rahbar-n4-vpc" }
}

resource "aws_subnet" "public_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.0.0/24"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n4-public-a" }
}

resource "aws_subnet" "app_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.8.0/21"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n4-app-a" }
}

resource "aws_subnet" "db_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.32.0/24"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n4-db-a" }
}

# -----------------------------------------------------------------------------
# 2. Security Groups (Stateful, SG-to-SG references — NO instance IPs!)
# Meets: Page 12 -> N4 -> Flows table & Constraint 1
# -----------------------------------------------------------------------------
resource "aws_security_group" "lb" {
  name        = "rahbar-n4-lb-sg"
  description = "Allow HTTP 80 and HTTPS 443 from internet"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "rahbar-n4-lb-sg" }
}

resource "aws_security_group" "app" {
  name        = "rahbar-n4-app-sg"
  description = "Allow 8080 from LB SG only (no IP addresses)"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.lb.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "rahbar-n4-app-sg" }
}

resource "aws_security_group" "db" {
  name        = "rahbar-n4-db-sg"
  description = "Allow PostgreSQL 5432 from App SG only"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }
  tags = { Name = "rahbar-n4-db-sg" }
}

# -----------------------------------------------------------------------------
# 3. Network ACL (Stateless) to Block Attacking Range 203.0.113.0/24
# Meets: Page 12 -> N4 ("203.0.113.0/24 must reach nothing in the VPC")
# Why NACL? Security Groups cannot create explicit DENY rules!
# -----------------------------------------------------------------------------
resource "aws_network_acl" "public_block" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [aws_subnet.public_a.id]

  # Rule 50: Explicit DENY for attacking CIDR (evaluated before Allow rules)
  ingress {
    protocol   = "-1"
    rule_no    = 50
    action     = "deny"
    cidr_block = var.blocked_cidr
    from_port  = 0
    to_port    = 0
  }

  # Rule 100: Allow remaining traffic (Security Groups enforce ports)
  ingress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  # Outbound allow (including ephemeral return ports 1024-65535 because NACLs are stateless)
  egress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  tags = { Name = "rahbar-n4-nacl-public" }
}

# -----------------------------------------------------------------------------
# 4. VPC Flow Logs (Captures REJECT / ACCEPT traffic for Checkbox 3)
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "flow_logs" {
  name              = "/rahbar/n4/vpc-flow-logs"
  retention_in_days = 1
}

resource "aws_iam_role" "flow_logs" {
  name = "rahbar-n4-flow-logs-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "flow_logs" {
  name = "rahbar-n4-flow-logs-policy"
  role = aws_iam_role.flow_logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
      Resource = "*"
    }]
  })
}

resource "aws_flow_log" "vpc" {
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn
  traffic_type    = "ALL"
  vpc_id          = aws_vpc.main.id
}

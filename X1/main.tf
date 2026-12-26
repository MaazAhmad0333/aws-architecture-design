# Capstone X1: Go-live design review (Challenge, COSTS MONEY)
# PDF Reference: Pages 21-22 -> X1
# Combines Track 1 (IAM Role + S3), Track 2 (Multi-AZ 3-Tier VPC + NAT + SGs), and Track 3 (ASG + ALB).
# IMPORTANT: Run ./teardown.sh right after verifying!

data "aws_caller_identity" "current" {}
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 1. Network (10.0.0.0/16, 2 AZs, 3 Tiers + IGW + 2 NAT GWs)
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "rahbar-x1-vpc" }
}
resource "aws_internet_gateway" "igw" { vpc_id = aws_vpc.main.id }

resource "aws_subnet" "pub_a" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.0.0/24"
  availability_zone = "${var.aws_region}a"
}
resource "aws_subnet" "pub_b" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.1.0/24"
  availability_zone = "${var.aws_region}b"
}
resource "aws_subnet" "app_a" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.8.0/21"
  availability_zone = "${var.aws_region}a"
}
resource "aws_subnet" "app_b" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.16.0/21"
  availability_zone = "${var.aws_region}b"
}
resource "aws_subnet" "db_a" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.32.0/24"
  availability_zone = "${var.aws_region}a"
}
resource "aws_subnet" "db_b" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.33.0/24"
  availability_zone = "${var.aws_region}b"
}

resource "aws_eip" "nat_a" { domain = "vpc" }
resource "aws_nat_gateway" "nat_a" {
  allocation_id = aws_eip.nat_a.id
  subnet_id     = aws_subnet.pub_a.id
  depends_on    = [aws_internet_gateway.igw]
}

resource "aws_route_table" "pub" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}
resource "aws_route_table_association" "pub_a" {
  subnet_id = aws_subnet.pub_a.id
  route_table_id = aws_route_table.pub.id
}
resource "aws_route_table_association" "pub_b" {
  subnet_id = aws_subnet.pub_b.id
  route_table_id = aws_route_table.pub.id
}

resource "aws_route_table" "app" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_a.id
  }
}
resource "aws_route_table_association" "app_a" {
  subnet_id = aws_subnet.app_a.id
  route_table_id = aws_route_table.app.id
}
resource "aws_route_table_association" "app_b" {
  subnet_id = aws_subnet.app_b.id
  route_table_id = aws_route_table.app.id
}

resource "aws_route_table" "db" { vpc_id = aws_vpc.main.id }
resource "aws_route_table_association" "db_a" {
  subnet_id = aws_subnet.db_a.id
  route_table_id = aws_route_table.db.id
}
resource "aws_route_table_association" "db_b" {
  subnet_id = aws_subnet.db_b.id
  route_table_id = aws_route_table.db.id
}

# 2. Security Groups (LB -> App -> DB)
resource "aws_security_group" "lb" {
  name = "rahbar-x1-lb-sg"
  vpc_id = aws_vpc.main.id
  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress  {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_security_group" "app" {
  name = "rahbar-x1-app-sg"
  vpc_id = aws_vpc.main.id
  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    security_groups = [aws_security_group.lb.id]
  }
  egress  {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_security_group" "db" {
  name = "rahbar-x1-db-sg"
  vpc_id = aws_vpc.main.id
  ingress {
    from_port = 5432
    to_port = 5432
    protocol = "tcp"
    security_groups = [aws_security_group.app.id]
  }
}

# 3. Storage & IAM (S3 Bucket + Least-Privilege EC2 Role + IMDSv2)
resource "aws_s3_bucket" "data" {
  bucket        = "rahbar-x1-data-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}
resource "aws_iam_role" "app" {
  name = "rahbar-x1-app-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
resource "aws_iam_instance_profile" "app" {
  name = "rahbar-x1-app-profile"
  role = aws_iam_role.app.name
}

# 4. Compute & Load Balancing (ALB + ASG across 2 AZs)
resource "aws_lb" "alb" {
  name               = "rahbar-x1-alb"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.lb.id]
  subnets            = [aws_subnet.pub_a.id, aws_subnet.pub_b.id]
}
resource "aws_lb_target_group" "app" {
  name     = "rahbar-x1-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
}
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
resource "aws_launch_template" "app" {
  name_prefix            = "rahbar-x1-app-"
  image_id               = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.app.id]
  iam_instance_profile { name = aws_iam_instance_profile.app.name }
  metadata_options { http_tokens = "required" }
}
resource "aws_autoscaling_group" "app" {
  name                = "rahbar-x1-asg"
  vpc_zone_identifier = [aws_subnet.app_a.id, aws_subnet.app_b.id]
  min_size            = 2
  max_size            = 4
  desired_capacity    = 2
  target_group_arns   = [aws_lb_target_group.app.arn]
  launch_template {
    id = aws_launch_template.app.id
    version = "$Latest"
  }
}

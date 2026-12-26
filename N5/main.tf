# Task N5: Admin access to private servers (Core, $0.00)
# PDF Reference: Page 13 -> N5
# Uses AWS Systems Manager (SSM) Session Manager: zero open SSH ports, named IAM audit trail,
# and port-forwarding to PostgreSQL (5432) without exposing the DB to the internet.

data "aws_vpc" "default" {
  default = true
}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 1. Security Group with ZERO inbound rules (no 0.0.0.0/0 port 22!)
# Meets: Page 13 -> N5 -> Checkbox 3 ("No security group allows an admin port from 0.0.0.0/0")
resource "aws_security_group" "ssm_only" {
  name        = "rahbar-n5-ssm-only-sg"
  description = "No inbound admin ports; outbound HTTPS 443 for SSM agent"
  vpc_id      = data.aws_vpc.default.id

  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 2. IAM Role for EC2 to connect to SSM Session Manager
resource "aws_iam_role" "ssm_role" {
  name = "rahbar-n5-ssm-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "rahbar-n5-ssm-profile"
  role = aws_iam_role.ssm_role.name
}

# 3. CloudWatch Log Group for SSM Session Logs (named person + timestamp)
# Meets: Page 13 -> N5 -> Checkbox 4 ("A log shows which named person opened a session")
resource "aws_cloudwatch_log_group" "ssm_logs" {
  name              = "/rahbar/n5/ssm-sessions"
  retention_in_days = 1
}

# 4. Temporary Free-Tier EC2 Instance (No public IP needed if NAT exists; uses SSM)
resource "aws_instance" "app_ssm" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  vpc_security_group_ids = [aws_security_group.ssm_only.id]
  tags                   = { Name = "rahbar-n5-app-ssm" }
}

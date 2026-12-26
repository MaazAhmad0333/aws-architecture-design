# Task N6: A guarantee against public exposure (Advanced, $0.00)
# PDF Reference: Pages 13-14 -> N6

# 1. VPC with 1 Public LB Subnet (excluded from Block Public Access) and 1 App Subnet (blocked)
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags       = { Name = "rahbar-n6-vpc" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "rahbar-n6-igw" }
}

resource "aws_subnet" "public_lb" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.0.0/24"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n6-public-lb" }
}

resource "aws_subnet" "private_test" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.8.0/21"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "rahbar-n6-private-test" }
}

# 2. IAM Guardrail: Developers cannot switch VPC Block Public Access off (Checkbox 5)
resource "aws_iam_policy" "deny_bpa_disable" {
  name        = "rahbar-n6-deny-disable-vpc-bpa"
  description = "Prevents developers from disabling or modifying VPC Block Public Access"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "DenyChangingVpcBlockPublicAccess"
      Effect = "Deny"
      Action = [
        "ec2:DisableVpcBlockPublicAccess",
        "ec2:ModifyVpcBlockPublicAccessOptions",
        "ec2:CreateVpcBlockPublicAccessExclusion",
        "ec2:DeleteVpcBlockPublicAccessExclusion",
        "ec2:ModifyVpcBlockPublicAccessExclusion"
      ]
      Resource = "*"
    }]
  })
}

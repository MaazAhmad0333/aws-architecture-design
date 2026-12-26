# Task I3: Identities for the workloads (Core)
# PDF Reference: Page 6 -> I3 ("Identities for the workloads")

data "aws_caller_identity" "current" {}

# -----------------------------------------------------------------------------
# 1. Shared S3 Bucket & Sample Objects for the 3 Prefix Tiers
# Meets: Page 6 -> I3 -> Situation ("All three workloads run on EC2 and share one S3 bucket")
# Account ID suffix guarantees global uniqueness for both you and your friend.
# force_destroy = true ensures ./teardown.sh deletes test objects cleanly.
# -----------------------------------------------------------------------------
resource "aws_s3_bucket" "workloads" {
  bucket        = "rahbar-workloads-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "workloads" {
  bucket                  = aws_s3_bucket.workloads.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "sample_files" {
  for_each = toset(["photos/test.txt", "pod/test.txt", "reports/test.txt"])
  bucket   = aws_s3_bucket.workloads.id
  key      = each.value
  content  = "sample data for ${each.value}"
}

# -----------------------------------------------------------------------------
# 2. Least-Privilege IAM Policies (1 per workload)
# Meets: Page 6 -> I3 -> Situation Table & Acceptance Criteria Checkboxes 2, 3, 4
# -----------------------------------------------------------------------------

# notes-api: reads & writes photos/ only
resource "aws_iam_policy" "notes_api" {
  name        = "rahbar-notes-api-s3"
  description = "Least-privilege S3 access for notes-api (photos/ only)"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListPhotosPrefix"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.workloads.arn
        Condition = {
          StringLike = {
            "s3:prefix" = ["photos", "photos/*"]
          }
        }
      },
      {
        Sid      = "ReadWritePhotos"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.workloads.arn}/photos/*"
      }
    ]
  })
}

# tasks-api: reads & writes pod/ only
resource "aws_iam_policy" "tasks_api" {
  name        = "rahbar-tasks-api-s3"
  description = "Least-privilege S3 access for tasks-api (pod/ only)"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListPodPrefix"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.workloads.arn
        Condition = {
          StringLike = {
            "s3:prefix" = ["pod", "pod/*"]
          }
        }
      },
      {
        Sid      = "ReadWritePod"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.workloads.arn}/pod/*"
      }
    ]
  })
}

# Nightly reconciliation job: reads photos/ and pod/; writes reports/
resource "aws_iam_policy" "reconcile_job" {
  name        = "rahbar-reconcile-job-s3"
  description = "Least-privilege S3 access for nightly reconciliation job"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListAllowedPrefixes"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.workloads.arn
        Condition = {
          StringLike = {
            "s3:prefix" = ["photos", "photos/*", "pod", "pod/*", "reports", "reports/*"]
          }
        }
      },
      {
        Sid    = "ReadPhotosAndPod"
        Effect = "Allow"
        Action = "s3:GetObject"
        Resource = [
          "${aws_s3_bucket.workloads.arn}/photos/*",
          "${aws_s3_bucket.workloads.arn}/pod/*"
        ]
      },
      {
        Sid      = "WriteReports"
        Effect   = "Allow"
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.workloads.arn}/reports/*"
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# 3. EC2 IAM Roles & Instance Profiles (No static access keys on instances)
# Meets: Page 6 -> I3 -> Constraint 1 ("No long-lived credentials exist on any server")
# Meets: Page 6 -> I3 -> Acceptance Criteria Checkbox 1 (IMDS temporary credentials)
# -----------------------------------------------------------------------------
locals {
  workloads = {
    "notes-api"     = aws_iam_policy.notes_api.arn
    "tasks-api"     = aws_iam_policy.tasks_api.arn
    "reconcile-job" = aws_iam_policy.reconcile_job.arn
  }
}

resource "aws_iam_role" "workload" {
  for_each = local.workloads
  name     = "rahbar-role-${each.key}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "workload" {
  for_each   = local.workloads
  role       = aws_iam_role.workload[each.key].name
  policy_arn = each.value
}

resource "aws_iam_instance_profile" "workload" {
  for_each = local.workloads
  name     = "rahbar-profile-${each.key}"
  role     = aws_iam_role.workload[each.key].name
}

# -----------------------------------------------------------------------------
# 4. Temporary Test EC2 Instance (Default VPC) for IMDSv2 & S3 Proof
# Cost: $0.00 (Free Tier t3.micro, destroyed immediately after verify.sh)
# -----------------------------------------------------------------------------
data "aws_ami" "al2023" {
  count       = var.create_test_ec2 ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

data "aws_vpc" "default" {
  count   = var.create_test_ec2 ? 1 : 0
  default = true
}

resource "aws_security_group" "eic" {
  count       = var.create_test_ec2 ? 1 : 0
  name        = "rahbar-i3-test-sg"
  description = "Allow SSH from EC2 Instance Connect in ap-south-1 only"
  vpc_id      = data.aws_vpc.default[0].id

  # EC2 Instance Connect IP range for ap-south-1 (avoids 0.0.0.0/0)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["13.233.177.0/29"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "test_node" {
  count                  = var.create_test_ec2 ? 1 : 0
  ami                    = data.aws_ami.al2023[0].id
  instance_type          = "t3.micro"
  iam_instance_profile   = aws_iam_instance_profile.workload["notes-api"].name
  vpc_security_group_ids = [aws_security_group.eic[0].id]

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 enforced
  }

  tags = {
    Name = "rahbar-i3-test-ec2"
  }
}

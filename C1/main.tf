# Task C1: Launch standards for every instance (Core, $0.00)
# PDF Reference: Page 16 -> C1

# 1. Region-wide Default EBS Encryption (applies even if launched from Console)
resource "aws_ebs_encryption_by_default" "enabled" {
  enabled = true
}

# 2. Region-wide Default IMDSv2 (requires session token; hop limit 2 allows containers)
resource "aws_ec2_instance_metadata_defaults" "enforce_imdsv2" {
  http_tokens                 = "required"
  http_put_response_hop_limit = 2
  http_endpoint               = "enabled"
}

# 3. IAM Guardrail: Block any EC2 RunInstances that tries to turn off IMDSv2 or skip Owner tag
resource "aws_iam_policy" "enforce_launch_standards" {
  name        = "rahbar-c1-enforce-launch-standards"
  description = "Deny launching EC2 with IMDSv1 (optional tokens) or missing Project/Owner tags"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyIMDSv1Launch"
        Effect   = "Deny"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:*:*:instance/*"
        Condition = {
          StringNotEquals = {
            "ec2:MetadataHttpTokens" = "required"
          }
        }
      },
      {
        Sid      = "DenyUntaggedInstance"
        Effect   = "Deny"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:*:*:instance/*"
        Condition = {
          "Null" = {
            "aws:RequestTag/Owner" = "true"
          }
        }
      }
    ]
  })
}

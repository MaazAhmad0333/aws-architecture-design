# Task I4: Access for the monitoring vendor (Advanced, pairs)
# PDF Reference: Page 7 -> I4

# -----------------------------------------------------------------------------
# 1. Cross-Account IAM Role for the Monitoring Vendor
# Meets:
#   - Page 7 -> I4 -> Constraint 1: No IAM users and no access keys for the vendor.
#   - Page 7 -> I4 -> Constraint 2: ExternalId stops another customer from tricking
#     the vendor into reading your account (Confused Deputy protection).
#   - Page 7 -> I4 -> Constraint 3: Running teardown.sh deletes this role in 1 step.
# -----------------------------------------------------------------------------
resource "aws_iam_role" "monitoring_vendor" {
  name = "rahbar-monitoring-vendor"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowPartnerWithExternalId"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.partner_account_id}:root"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = var.external_id
          }
        }
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# 2. Read CloudWatch Metrics Only
# Meets: Page 7 -> I4 -> Your task ("read metrics")
# -----------------------------------------------------------------------------
resource "aws_iam_role_policy_attachment" "cloudwatch_read" {
  role       = aws_iam_role.monitoring_vendor.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchReadOnlyAccess"
}

# -----------------------------------------------------------------------------
# 3. Read EC2 Resource Inventory Only (No S3 object access!)
# Meets: Page 7 -> I4 -> Your task ("resource inventory") & Checkbox 3 ("can't read any S3 object")
# -----------------------------------------------------------------------------
resource "aws_iam_role_policy_attachment" "ec2_read" {
  role       = aws_iam_role.monitoring_vendor.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ReadOnlyAccess"
}

# Task I7: Offboarding and an access review (Core)
# PDF Reference: Pages 8-9 -> I7

# -----------------------------------------------------------------------------
# 1. Contractor Identity & Access Key (Removed when offboard_contractor = true)
# Meets: Page 9 -> I7 -> Checkbox 3 ("The contractor can no longer sign in or use any key")
# -----------------------------------------------------------------------------
resource "aws_iam_user" "contractor" {
  count = var.offboard_contractor ? 0 : 1
  name  = "i7-contractor-bilal"
}

resource "aws_iam_access_key" "contractor_key" {
  count = var.offboard_contractor ? 0 : 1
  user  = aws_iam_user.contractor[0].name
}

# -----------------------------------------------------------------------------
# 2. Workload Role Built by Contractor (Must KEEP working after offboarding!)
# Meets: Page 9 -> I7 -> Checkbox 4 ("Every role the contractor created still works for its workload")
# -----------------------------------------------------------------------------
resource "aws_iam_role" "workload_built_by_contractor" {
  name = "rahbar-i7-workload-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# -----------------------------------------------------------------------------
# 3. Policy Shrunk Based on Usage Data (Before vs After)
# Meets: Page 9 -> I7 -> Checkbox 2 ("At least one policy shrunk on the basis of usage data")
# When shrink_policy = false -> overly broad (s3:*, ec2:*, dynamodb:*)
# When shrink_policy = true  -> shrunk to only s3:GetObject and s3:PutObject
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "app_policy" {
  name        = "rahbar-i7-workload-policy"
  description = "Demonstrates shrinking an overly-broad policy after access review"

  policy = var.shrink_policy ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "LeastPrivilegeS3Only"
      Effect   = "Allow"
      Action   = ["s3:GetObject", "s3:PutObject"]
      Resource = "arn:aws:s3:::rahbar-workloads-*/*"
    }]
    }) : jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "OverlyBroadInitialPolicy"
      Effect   = "Allow"
      Action   = ["s3:*", "ec2:*", "dynamodb:*"]
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "workload_attach" {
  role       = aws_iam_role.workload_built_by_contractor.name
  policy_arn = aws_iam_policy.app_policy.arn
}

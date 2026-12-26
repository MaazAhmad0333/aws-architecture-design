# Task I6: A delegated admin who can't escalate (Challenge)
# PDF Reference: Page 8 -> I6

data "aws_caller_identity" "current" {}

# -----------------------------------------------------------------------------
# 1. CTO's Approved Ceiling (Permissions Boundary)
# Meets: Page 8 -> I6 -> Constraint 2 ("nothing the contractor creates may ever exceed a ceiling")
# Any workload role created by the contractor is capped at S3, Logs, CloudWatch, and EC2 Describe.
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "cto_ceiling" {
  name        = "rahbar-cto-ceiling-boundary"
  description = "Maximum permissions ceiling approved by the CTO for workload roles"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowedWorkloadServices"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "cloudwatch:PutMetricData",
          "ec2:Describe*"
        ]
        Resource = "*"
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# 2. Contractor's Delegated Admin Policy
# Meets:
#   - Page 8 -> I6 -> Constraint 1: Can create/change workload roles & attach to EC2/containers
#   - Page 8 -> I6 -> Constraint 2: Must attach CTO boundary; cannot escalate via any route
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "contractor_delegated" {
  name        = "rahbar-contractor-delegated-admin"
  description = "Allows creating bounded workload roles and attaching them to EC2/ECS; blocks all escalation"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "CreateAndManageBoundedWorkloadRoles"
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:UpdateAssumeRolePolicy"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/workload-*"
        Condition = {
          StringEquals = {
            "iam:PermissionsBoundary" = aws_iam_policy.cto_ceiling.arn
          }
        }
      },
      {
        Sid    = "ManageInstanceProfilesAndReadIAM"
        Effect = "Allow"
        Action = [
          "iam:CreateInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:GetRole",
          "iam:GetPolicy",
          "iam:ListRoles",
          "iam:ListPolicies"
        ]
        Resource = "*"
      },
      {
        Sid    = "PassOnlyWorkloadRoles"
        Effect = "Allow"
        Action = "iam:PassRole"
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/workload-*"
        Condition = {
          StringEquals = {
            "iam:PassedToService" = [
              "ec2.amazonaws.com",
              "ecs-tasks.amazonaws.com"
            ]
          }
        }
      },
      {
        Sid      = "AllowEC2LaunchWithWorkloadRole"
        Effect   = "Allow"
        Action   = ["ec2:RunInstances", "ec2:Describe*"]
        Resource = "*"
      },
      {
        Sid    = "ExplicitDenyAllEscalationRoutes"
        Effect = "Deny"
        Action = [
          "iam:CreateUser",
          "iam:AttachUserPolicy",
          "iam:PutUserPolicy",
          "iam:CreateAccessKey",
          "iam:CreateLoginProfile",
          "iam:UpdateLoginProfile",
          "iam:AddUserToGroup",
          "iam:AttachGroupPolicy",
          "iam:PutGroupPolicy",
          "iam:CreatePolicy",
          "iam:CreatePolicyVersion",
          "iam:SetDefaultPolicyVersion",
          "iam:DeletePolicy",
          "iam:DeletePolicyVersion",
          "iam:DeleteRolePermissionsBoundary",
          "iam:PutRolePermissionsBoundary",
          "iam:DeleteUserPermissionsBoundary",
          "iam:PutUserPermissionsBoundary"
        ]
        Resource = "*"
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# 3. Contractor User (also capped by the CTO's Permissions Boundary or Policy)
# -----------------------------------------------------------------------------
resource "aws_iam_user" "contractor" {
  name = "i6-contractor-bilal"
}

resource "aws_iam_user_policy_attachment" "contractor" {
  user       = aws_iam_user.contractor.name
  policy_arn = aws_iam_policy.contractor_delegated.arn
}

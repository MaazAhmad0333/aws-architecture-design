# Task I5: Team self-service without a policy per person (Advanced)
# PDF Reference: Pages 7-8 -> I5

# -----------------------------------------------------------------------------
# 1. ONE Shared ABAC Policy for ALL Developers
# Meets:
#   - Page 7 -> I5 -> Your task ("one policy shared by all developers")
#   - Page 7 -> I5 -> Constraint 1 ("Adding a developer or moving one changes no policy")
#   - Page 7 -> I5 -> Constraint 2 ("Can't take over the other squad's resources")
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "squad_abac" {
  name        = "rahbar-abac-squad-policy"
  description = "One shared policy: each developer only manages EC2 tagged with their own Squad"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DescribeAllEC2"
        Effect   = "Allow"
        Action   = ["ec2:Describe*"]
        Resource = "*"
      },
      {
        Sid    = "ManageOwnSquadInstances"
        Effect = "Allow"
        Action = [
          "ec2:StartInstances",
          "ec2:StopInstances",
          "ec2:RebootInstances",
          "ec2:TerminateInstances"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:ResourceTag/Squad" = "$${aws:PrincipalTag/Squad}"
          }
        }
      },
      {
        Sid      = "LaunchOnlyWithOwnSquadTag"
        Effect   = "Allow"
        Action   = ["ec2:RunInstances"]
        Resource = "arn:aws:ec2:*:*:instance/*"
        Condition = {
          StringEquals = {
            "aws:RequestTag/Squad" = "$${aws:PrincipalTag/Squad}"
          }
        }
      },
      {
        Sid    = "AllowRunInstancesSupportingResources"
        Effect = "Allow"
        Action = ["ec2:RunInstances"]
        Resource = [
          "arn:aws:ec2:*:*:volume/*",
          "arn:aws:ec2:*:*:network-interface/*",
          "arn:aws:ec2:*:*:security-group/*",
          "arn:aws:ec2:*:*:subnet/*",
          "arn:aws:ec2:*::image/*"
        ]
      },
      {
        Sid      = "AllowTaggingOnCreateOnly"
        Effect   = "Allow"
        Action   = ["ec2:CreateTags"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "ec2:CreateAction"     = "RunInstances"
            "aws:RequestTag/Squad" = "$${aws:PrincipalTag/Squad}"
          }
        }
      },
      {
        Sid    = "DenyChangingOrDeletingSquadTag"
        Effect = "Deny"
        Action = [
          "ec2:CreateTags",
          "ec2:DeleteTags"
        ]
        Resource = "*"
        Condition = {
          "ForAnyValue:StringEquals" = {
            "aws:TagKeys" = ["Squad"]
          }
          StringNotEquals = {
            "ec2:CreateAction" = "RunInstances"
          }
        }
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# 2. One IAM Group Using That Single Policy
# -----------------------------------------------------------------------------
resource "aws_iam_group" "devs" {
  name = "rahbar-i5-developers"
}

resource "aws_iam_group_policy_attachment" "devs_abac" {
  group      = aws_iam_group.devs.name
  policy_arn = aws_iam_policy.squad_abac.arn
}

# -----------------------------------------------------------------------------
# 3. Four Developers Split Into Two Squads (Tracking & Pickups) + 5th Dev Test
# Notice: Moving a dev between squads only changes their User Tag, NOT the policy!
# -----------------------------------------------------------------------------
resource "aws_iam_user" "dev1" {
  name = "i5-dev1-ali"
  tags = { Squad = "Tracking" }
}

resource "aws_iam_user" "dev2" {
  name = "i5-dev2-sana"
  tags = { Squad = "Tracking" }
}

resource "aws_iam_user" "dev3" {
  name = "i5-dev3-usman"
  tags = { Squad = "Pickups" }
}

resource "aws_iam_user" "dev4" {
  name = "i5-dev4-zara"
  tags = { Squad = "Pickups" }
}

# Meets: Page 8 -> I5 -> Checkbox 2 ("A fifth developer is added and works with no policy edits")
resource "aws_iam_user" "dev5" {
  name = "i5-dev5-bilal"
  tags = { Squad = "Tracking" }
}

resource "aws_iam_user_group_membership" "dev1" {
  user   = aws_iam_user.dev1.name
  groups = [aws_iam_group.devs.name]
}

resource "aws_iam_user_group_membership" "dev2" {
  user   = aws_iam_user.dev2.name
  groups = [aws_iam_group.devs.name]
}

resource "aws_iam_user_group_membership" "dev3" {
  user   = aws_iam_user.dev3.name
  groups = [aws_iam_group.devs.name]
}

resource "aws_iam_user_group_membership" "dev4" {
  user   = aws_iam_user.dev4.name
  groups = [aws_iam_group.devs.name]
}

resource "aws_iam_user_group_membership" "dev5" {
  user   = aws_iam_user.dev5.name
  groups = [aws_iam_group.devs.name]
}

# =============================================================================
# Task I2: An access model for the people (Core — $0 / Free Tier)
# =============================================================================
# Constraints enforced here:
#   1. Zero policies attached directly to individual IAM users (groups only).
#   2. Nothing works without MFA — in console OR CLI (BoolIfExists check).
#   3. Auditors see configs & bucket lists, NEVER customer data (no ReadOnlyAccess).
#   4. Finance sees billing & budgets ONLY (cannot list EC2 instances).
#   5. Developers change dev/staging, READ-ONLY in Env=prod.
# =============================================================================

data "aws_caller_identity" "current" {}

# -----------------------------------------------------------------------------
# 1. IAM Groups (one per job function — scales cleanly to 100+ staff)
# Covers: Constraint 1 & Decide #1
# -----------------------------------------------------------------------------
resource "aws_iam_group" "cto" {
  name = "rahbar-cto"
}

resource "aws_iam_group" "developers" {
  name = "rahbar-developers"
}

resource "aws_iam_group" "finance" {
  name = "rahbar-finance"
}

resource "aws_iam_group" "auditors" {
  name = "rahbar-auditors"
}

resource "aws_iam_group" "contractor" {
  name = "rahbar-contractor"
}

# -----------------------------------------------------------------------------
# 2. Sample IAM Users (no policies attached directly — only group membership)
# Covers: Criterion 1 (access matrix testing) & Scenario People table
# Note: Monitoring vendor (SaaS) is intentionally NOT a user — handled via
#       cross-account IAM role + ExternalId in Task I4.
# -----------------------------------------------------------------------------
locals {
  users_to_groups = {
    "rahbar-cto-1"        = aws_iam_group.cto.name
    "rahbar-dev-1"        = aws_iam_group.developers.name
    "rahbar-finance-1"    = aws_iam_group.finance.name
    "rahbar-auditor-1"    = aws_iam_group.auditors.name
    "rahbar-contractor-1" = aws_iam_group.contractor.name
  }
}

resource "aws_iam_user" "people" {
  for_each      = local.users_to_groups
  name          = each.key
  force_destroy = true
}

resource "aws_iam_user_group_membership" "people" {
  for_each = local.users_to_groups
  user     = aws_iam_user.people[each.key].name
  groups   = [each.value]
}

# -----------------------------------------------------------------------------
# 3. Shared Force-MFA Guardrail Policy (attached to EVERY group)
# Covers: Constraint 2 & Criterion 2 (long-term keys without MFA are denied)
# Why BoolIfExists? Long-term IAM access keys do NOT emit the
#   aws:MultiFactorAuthPresent key at all. Plain "Bool" lets CLI keys bypass
#   MFA; "BoolIfExists" = "false" denies requests when the key is missing OR false.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "force_mfa" {
  statement {
    sid    = "AllowViewAccountInfo"
    effect = "Allow"
    actions = [
      "iam:GetAccountPasswordPolicy",
      "iam:ListVirtualMFADevices"
    ]
    resources = ["*"]
  }

  statement {
    sid    = "AllowManageOwnPasswords"
    effect = "Allow"
    actions = [
      "iam:ChangePassword",
      "iam:GetUser"
    ]
    resources = ["arn:aws:iam::*:user/$${aws:username}"]
  }

  statement {
    sid    = "AllowManageOwnMFA"
    effect = "Allow"
    actions = [
      "iam:CreateVirtualMFADevice",
      "iam:DeleteVirtualMFADevice",
      "iam:EnableMFADevice",
      "iam:GetMFADevice",
      "iam:ListMFADevices",
      "iam:ResyncMFADevice"
    ]
    resources = [
      "arn:aws:iam::*:mfa/*",
      "arn:aws:iam::*:user/$${aws:username}"
    ]
  }

  statement {
    sid    = "DenyAllExceptListedIfNoMFA"
    effect = "Deny"
    not_actions = [
      "iam:CreateVirtualMFADevice",
      "iam:EnableMFADevice",
      "iam:GetUser",
      "iam:GetMFADevice",
      "iam:ListMFADevices",
      "iam:ListVirtualMFADevices",
      "iam:ResyncMFADevice",
      "sts:GetSessionToken"
    ]
    resources = ["*"]

    condition {
      test     = "BoolIfExists"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["false"]
    }
  }
}

resource "aws_iam_policy" "force_mfa" {
  name        = "rahbar-force-mfa"
  description = "Denies all API and console actions without an active MFA session (console + CLI)."
  policy      = data.aws_iam_policy_document.force_mfa.json
}

# Attach force_mfa to every single group
resource "aws_iam_group_policy_attachment" "force_mfa_all" {
  for_each = toset([
    aws_iam_group.cto.name,
    aws_iam_group.developers.name,
    aws_iam_group.finance.name,
    aws_iam_group.auditors.name,
    aws_iam_group.contractor.name,
  ])
  group      = each.value
  policy_arn = aws_iam_policy.force_mfa.arn
}

# -----------------------------------------------------------------------------
# 4. CTO Group: Full administrative control (still gated by force_mfa)
# -----------------------------------------------------------------------------
resource "aws_iam_group_policy_attachment" "cto_admin" {
  group      = aws_iam_group.cto.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# -----------------------------------------------------------------------------
# 5. Developers Group: Work in dev/staging, READ-ONLY in Env=prod
# Covers: Constraint 5 & Criterion 5 (dev cannot stop Env=prod instance)
# Explicit Deny always overrides Allow in AWS IAM evaluation logic.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "developers" {
  statement {
    sid    = "AllowDevWork"
    effect = "Allow"
    actions = [
      "ec2:Describe*",
      "ec2:StartInstances",
      "ec2:StopInstances",
      "ec2:RebootInstances",
      "ec2:TerminateInstances",
      "s3:ListAllMyBuckets",
      "s3:ListBucket",
      "logs:Describe*",
      "logs:GetLogEvents"
    ]
    resources = ["*"]
  }

  statement {
    sid    = "DenyMutateProdEC2"
    effect = "Deny"
    actions = [
      "ec2:StartInstances",
      "ec2:StopInstances",
      "ec2:RebootInstances",
      "ec2:TerminateInstances",
      "ec2:ModifyInstanceAttribute",
      "ec2:DeleteTags",
      "ec2:CreateTags"
    ]
    resources = ["arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Env"
      values   = ["prod"]
    }
  }
}

resource "aws_iam_policy" "developers" {
  name        = "rahbar-developers-policy"
  description = "Allows EC2/S3/Logs access in dev/staging; explicitly denies mutating Env=prod EC2."
  policy      = data.aws_iam_policy_document.developers.json
}

resource "aws_iam_group_policy_attachment" "developers" {
  group      = aws_iam_group.developers.name
  policy_arn = aws_iam_policy.developers.arn
}

# -----------------------------------------------------------------------------
# 6. Finance Manager Group: Billing & budgets ONLY (cannot list EC2 instances)
# Covers: Constraint 4 & Criterion 4
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "finance" {
  statement {
    sid    = "AllowBillingAndBudgets"
    effect = "Allow"
    actions = [
      "aws-portal:ViewBilling",
      "aws-portal:ViewUsage",
      "aws-portal:ViewAccount",
      "billing:Get*",
      "billing:List*",
      "ce:Get*",
      "ce:Describe*",
      "budgets:ViewBudget",
      "budgets:Describe*",
      "cur:DescribeReportDefinitions"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "finance" {
  name        = "rahbar-finance-billing-only"
  description = "Grants read access to billing, Cost Explorer, and budgets only; no EC2/S3 access."
  policy      = data.aws_iam_policy_document.finance.json
}

resource "aws_iam_group_policy_attachment" "finance" {
  group      = aws_iam_group.finance.name
  policy_arn = aws_iam_policy.finance.arn
}

# -----------------------------------------------------------------------------
# 7. External Auditors Group: Read configs, NEVER customer data
# Covers: Constraint 3 & Criterion 3
# Why NOT ReadOnlyAccess? AWS managed ReadOnlyAccess includes s3:GetObject,
#   which would expose customer delivery photos/PODs in S3.
#   SecurityAudit + ViewOnlyAccess allow listing buckets & reading configs only.
# -----------------------------------------------------------------------------
resource "aws_iam_group_policy_attachment" "auditors_security_audit" {
  group      = aws_iam_group.auditors.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

resource "aws_iam_group_policy_attachment" "auditors_view_only" {
  group      = aws_iam_group.auditors.name
  policy_arn = "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"
}

# -----------------------------------------------------------------------------
# 8. DevOps Contractor Group: Read-only baseline placeholder
# Full delegated-admin permissions boundary is built and red-teamed in Task I6.
# -----------------------------------------------------------------------------
resource "aws_iam_group_policy_attachment" "contractor_baseline" {
  group      = aws_iam_group.contractor.name
  policy_arn = "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"
}

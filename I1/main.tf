data "aws_caller_identity" "current" {}

# 1. Account password policy ($0)
# Note for design.md: NIST SP 800-63B recommends long passwords + MFA
# instead of forced periodic rotation (max_password_age = 0 unless compromised).
resource "aws_iam_account_password_policy" "strict" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = true
  allow_users_to_change_password = true
  password_reuse_prevention      = 24
  max_password_age               = var.password_max_age_days > 0 ? var.password_max_age_days : null
  hard_expiry                    = false
}

# 2. IAM Access Analyzer — External Access type ($0)
# Do NOT set type = "UNUSED_ACCESS" (that bills per role/user per month).
resource "aws_accessanalyzer_analyzer" "external_access" {
  analyzer_name = "rahbar-external-access"
  type          = "ACCOUNT"
}

# 3. Monthly Budget Alert ($0 — first 2 budgets are free)
resource "aws_budgets_budget" "monthly_lab" {
  name         = "rahbar-monthly-lab-budget"
  budget_type  = "COST"
  limit_amount = tostring(var.budget_limit_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}

# 4. Root Console Sign-In Alert in us-east-1 ($0 within free tier)
# Remember: click "Confirm subscription" in your email after terraform apply!
resource "aws_sns_topic" "root_login_alerts" {
  provider = aws.us_east_1
  name     = "rahbar-root-login-alerts"
}

resource "aws_sns_topic_subscription" "root_login_email" {
  provider  = aws.us_east_1
  topic_arn = aws_sns_topic.root_login_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_event_rule" "root_console_login" {
  provider    = aws.us_east_1
  name        = "rahbar-detect-root-login"
  description = "Notify immediately when the AWS account root user signs in to the console."

  event_pattern = jsonencode({
    source      = ["aws.signin"]
    detail-type = ["AWS Console Sign In via CloudTrail"]
    detail = {
      userIdentity = {
        type = ["Root"]
      }
      eventName = ["ConsoleLogin"]
    }
  })
}

resource "aws_cloudwatch_event_target" "root_login_sns" {
  provider  = aws.us_east_1
  rule      = aws_cloudwatch_event_rule.root_console_login.name
  target_id = "send-to-sns"
  arn       = aws_sns_topic.root_login_alerts.arn
}

data "aws_iam_policy_document" "allow_eventbridge_sns" {
  provider = aws.us_east_1

  statement {
    sid     = "AllowEventBridgePublish"
    effect  = "Allow"
    actions = ["sns:Publish"]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }

    resources = [aws_sns_topic.root_login_alerts.arn]

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_cloudwatch_event_rule.root_console_login.arn]
    }
  }
}

resource "aws_sns_topic_policy" "root_login_policy" {
  provider = aws.us_east_1
  arn      = aws_sns_topic.root_login_alerts.arn
  policy   = data.aws_iam_policy_document.allow_eventbridge_sns.json
}

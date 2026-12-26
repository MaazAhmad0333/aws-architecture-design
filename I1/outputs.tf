output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "access_analyzer_arn" {
  value = aws_accessanalyzer_analyzer.external_access.arn
}

output "root_login_sns_topic_arn" {
  value = aws_sns_topic.root_login_alerts.arn
}

output "root_login_rule_arn" {
  value = aws_cloudwatch_event_rule.root_console_login.arn
}

output "budget_name" {
  value = aws_budgets_budget.monthly_lab.name
}

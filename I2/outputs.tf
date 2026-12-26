output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "user_arns" {
  value = { for k, u in aws_iam_user.people : k => u.arn }
}

output "group_names" {
  value = [
    aws_iam_group.cto.name,
    aws_iam_group.developers.name,
    aws_iam_group.finance.name,
    aws_iam_group.auditors.name,
    aws_iam_group.contractor.name,
  ]
}

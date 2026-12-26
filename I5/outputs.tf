output "abac_policy_arn" {
  value = aws_iam_policy.squad_abac.arn
}

output "developer_users" {
  value = [
    aws_iam_user.dev1.name,
    aws_iam_user.dev2.name,
    aws_iam_user.dev3.name,
    aws_iam_user.dev4.name,
    aws_iam_user.dev5.name
  ]
}

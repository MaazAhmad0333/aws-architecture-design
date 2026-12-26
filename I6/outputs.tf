output "contractor_user" {
  value = aws_iam_user.contractor.name
}

output "cto_ceiling_arn" {
  value = aws_iam_policy.cto_ceiling.arn
}

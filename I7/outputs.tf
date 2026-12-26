output "workload_role_arn" {
  value = aws_iam_role.workload_built_by_contractor.arn
}

output "policy_arn" {
  value = aws_iam_policy.app_policy.arn
}

output "contractor_status" {
  value = var.offboard_contractor ? "OFFBOARDED (deleted)" : "ACTIVE"
}

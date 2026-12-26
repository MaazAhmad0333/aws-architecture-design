output "bucket_name" {
  value = aws_s3_bucket.workloads.bucket
}

output "role_arns" {
  value = { for k, r in aws_iam_role.workload : k => r.arn }
}

output "policy_arns" {
  value = {
    notes_api     = aws_iam_policy.notes_api.arn
    tasks_api     = aws_iam_policy.tasks_api.arn
    reconcile_job = aws_iam_policy.reconcile_job.arn
  }
}

output "test_instance_id" {
  value = var.create_test_ec2 ? aws_instance.test_node[0].id : "disabled"
}

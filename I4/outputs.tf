output "vendor_role_arn" {
  description = "Send this ARN to your partner"
  value       = aws_iam_role.monitoring_vendor.arn
}

output "external_id" {
  description = "Send this ExternalId to your partner"
  value       = var.external_id
}

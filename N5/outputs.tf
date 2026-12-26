output "instance_id" {
  value = aws_instance.app_ssm.id
}

output "security_group_id" {
  value = aws_security_group.ssm_only.id
}

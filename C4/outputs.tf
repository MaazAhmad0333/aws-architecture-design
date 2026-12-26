output "volume_id" { value = aws_ebs_volume.db_vol.id }
output "backup_plan_id" { value = aws_backup_plan.db_plan.id }
output "rbin_rule_id" { value = aws_rbin_rule.undo_delete.id }

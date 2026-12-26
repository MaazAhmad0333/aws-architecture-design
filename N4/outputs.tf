output "vpc_id" {
  value = aws_vpc.main.id
}

output "security_group_ids" {
  value = {
    lb  = aws_security_group.lb.id
    app = aws_security_group.app.id
    db  = aws_security_group.db.id
  }
}

output "nacl_id" {
  value = aws_network_acl.public_block.id
}

output "flow_log_group" {
  value = aws_cloudwatch_log_group.flow_logs.name
}

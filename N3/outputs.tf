output "sms_provider_allowlist_ips" {
  description = "Fixed Elastic IPs Rahbar registers with the SMS provider"
  value       = [aws_eip.nat_a.public_ip, aws_eip.nat_b.public_ip]
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "enterprise_allowlist_ips" {
  value = [aws_eip.nlb_a.public_ip, aws_eip.nlb_b.public_ip]
}
output "nlb_dns_name" { value = aws_lb.nlb.dns_name }

output "vpc_ipv6_cidr" {
  value = aws_vpc.main.ipv6_cidr_block
}
output "eigw_id" {
  value = aws_egress_only_internet_gateway.eigw.id
}

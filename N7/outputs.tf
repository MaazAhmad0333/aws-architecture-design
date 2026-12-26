output "transit_gateway_id" {
  value = aws_ec2_transit_gateway.hub.id
}
output "private_dns_zone" {
  value = aws_route53_zone.internal.name
}

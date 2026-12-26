output "alb_dns" { value = aws_lb.alb.dns_name }
output "nat_eip" { value = aws_eip.nat_a.public_ip }
output "bucket" { value = aws_s3_bucket.data.bucket }

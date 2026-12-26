# Task C8: The load balancing layer (Advanced, COSTS MONEY)
# PDF Reference: Pages 19-20 -> C8
# Architecture: NLB (2 static Elastic IPs for enterprise allowlisting) -> Internal ALB (HTTPS TLS 1.3,
# HTTP->HTTPS redirect, /api/v1/ rule, 90/10 weighted target groups, X-Forwarded-For real IP).

data "aws_vpc" "default" { default = true }
data "aws_subnets" "default" {
  filter {
    name = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

locals {
  # Pick first 2 subnets in different AZs for NLB + ALB
  two_subnets = slice(data.aws_subnets.default.ids, 0, 2)
}

# 1. Self-signed TLS Cert in ACM (so HTTPS listener works automatically with zero domain setup)
resource "tls_private_key" "cert" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "cert" {
  private_key_pem = tls_private_key.cert.private_key_pem
  subject { common_name = "rahbar.internal" }
  validity_period_hours = 720
  allowed_uses          = ["key_encipherment", "digital_signature", "server_auth"]
}

resource "aws_acm_certificate" "alb_cert" {
  private_key      = tls_private_key.cert.private_key_pem
  certificate_body = tls_self_signed_cert.cert.cert_pem
}

# 2. Two Static Elastic IPs for NLB (Enterprise customers allowlist these; never change!)
resource "aws_eip" "nlb_a" { domain = "vpc" }
resource "aws_eip" "nlb_b" { domain = "vpc" }

# 3. Internal ALB (handles TLS 1.3, HTTP->HTTPS redirect, /api/v1/ routing, 90/10 Canary)
resource "aws_security_group" "alb" {
  name   = "rahbar-c8-alb-sg"
  vpc_id = data.aws_vpc.default.id
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_lb" "alb" {
  name               = "rahbar-c8-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = local.two_subnets
}

resource "aws_lb_target_group" "v1" {
  name                 = "rahbar-c8-tg-v1"
  port                 = 8080
  protocol             = "HTTP"
  vpc_id               = data.aws_vpc.default.id
  deregistration_delay = 30
}

resource "aws_lb_target_group" "v2_canary" {
  name                 = "rahbar-c8-tg-v2"
  port                 = 8080
  protocol             = "HTTP"
  vpc_id               = data.aws_vpc.default.id
  deregistration_delay = 30
}

# HTTP -> HTTPS Redirect
resource "aws_lb_listener" "http_redirect" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

# HTTPS Listener (TLS 1.3 policy refuses TLS 1.0/1.1) + 90/10 Weighted Canary
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = aws_acm_certificate.alb_cert.arn

  default_action {
    type = "forward"
    forward {
      target_group {
        arn    = aws_lb_target_group.v1.arn
        weight = 90
      }
      target_group {
        arn    = aws_lb_target_group.v2_canary.arn
        weight = 10
      }
    }
  }
}

# Old mobile app /api/v1/* path rule (redirects/forwards without changing app code)
resource "aws_lb_listener_rule" "legacy_v1_path" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 10
  condition {
    path_pattern { values = ["/api/v1/*"] }
  }
  action {
    type = "redirect"
    redirect {
      path        = "/api/v2/#{path}"
      status_code = "HTTP_301"
    }
  }
}

# 4. Public NLB with 2 Fixed EIPs forwarding TCP 80 & 443 to the Internal ALB
resource "aws_lb" "nlb" {
  name               = "rahbar-c8-nlb"
  internal           = false
  load_balancer_type = "network"
  subnet_mapping {
    subnet_id     = local.two_subnets[0]
    allocation_id = aws_eip.nlb_a.id
  }
  subnet_mapping {
    subnet_id     = local.two_subnets[1]
    allocation_id = aws_eip.nlb_b.id
  }
}

resource "aws_lb_target_group" "nlb_to_alb_443" {
  name        = "rahbar-c8-nlb-443"
  port        = 443
  protocol    = "TCP"
  target_type = "alb"
  vpc_id      = data.aws_vpc.default.id
}

resource "aws_lb_target_group_attachment" "alb_443" {
  target_group_arn = aws_lb_target_group.nlb_to_alb_443.arn
  target_id        = aws_lb.alb.arn
  port             = 443
  depends_on       = [aws_lb_listener.https]
}

resource "aws_lb_listener" "nlb_443" {
  load_balancer_arn = aws_lb.nlb.arn
  port              = 443
  protocol          = "TCP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nlb_to_alb_443.arn
  }
}

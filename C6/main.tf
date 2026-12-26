# Task C6: Graceful launch and termination (Advanced)
# PDF Reference: Pages 18-19 -> C6

data "aws_caller_identity" "current" {}
data "aws_vpc" "default" { default = true }
data "aws_subnets" "default" {
  filter {
    name = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 1. S3 Bucket to receive logs before an instance terminates
resource "aws_s3_bucket" "logs" {
  bucket        = "rahbar-c6-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}

# 2. Target Group with Health Check + 30s Deregistration Delay (allows 20s in-flight requests to finish)
resource "aws_lb_target_group" "app" {
  name                 = "rahbar-c6-tg"
  port                 = 80
  protocol             = "HTTP"
  vpc_id               = data.aws_vpc.default.id
  deregistration_delay = 30 # > 20s so in-flight requests finish cleanly

  health_check {
    path                = "/health"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 10
  }
}

resource "aws_launch_template" "app" {
  name_prefix   = "rahbar-c6-app-"
  image_id      = data.aws_ami.al2023.id
  instance_type = "t3.micro"
}

# 3. ASG with ELB Health Checks, Warm Pool (Stopped), and Termination Lifecycle Hook
resource "aws_autoscaling_group" "app" {
  name                      = "rahbar-c6-app-asg"
  vpc_zone_identifier       = data.aws_subnets.default.ids
  min_size                  = 1
  max_size                  = 4
  desired_capacity          = 1
  health_check_type         = "ELB"
  health_check_grace_period = 120
  target_group_arns         = [aws_lb_target_group.app.arn]

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  # Warm Pool keeps 1 pre-initialized Stopped instance for <30s scale-out (only EBS cost ~$0.80/mo)
  warm_pool {
    pool_state                  = "Stopped"
    min_size                    = 1
    max_group_prepared_capacity = 2
  }
}

# Lifecycle Hook pauses termination up to 120s so logs upload to S3 & requests drain
resource "aws_autoscaling_lifecycle_hook" "flush_logs" {
  name                   = "flush-logs-to-s3"
  autoscaling_group_name = aws_autoscaling_group.app.name
  default_result         = "CONTINUE"
  heartbeat_timeout      = 120
  lifecycle_transition   = "autoscaling:EC2_INSTANCE_TERMINATING"
}

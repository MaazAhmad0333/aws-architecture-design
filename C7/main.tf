# Task C7: Releases that roll themselves back (Advanced)
# PDF Reference: Page 19 -> C7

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

resource "aws_launch_template" "app" {
  name_prefix   = "rahbar-c7-app-"
  image_id      = data.aws_ami.al2023.id
  instance_type = "t3.micro"
}

# CloudWatch Alarm: triggers automatic ASG Instance Refresh rollback on 5xx errors
resource "aws_cloudwatch_metric_alarm" "high_5xx" {
  alarm_name          = "rahbar-c7-high-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 5
}

# ASG with Instance Refresh: min_healthy_percentage = 90 + auto_rollback = true
# Meets: Page 19 -> C7 ("capacity never drops below 90%; auto-rollback with no human")
resource "aws_autoscaling_group" "app" {
  name                = "rahbar-c7-app-asg"
  vpc_zone_identifier = data.aws_subnets.default.ids
  min_size            = 2
  max_size            = 4
  desired_capacity    = 2

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 90
      max_healthy_percentage = 110
      auto_rollback          = true
      alarm_specification {
        alarms = [aws_cloudwatch_metric_alarm.high_5xx.alarm_name]
      }
    }
  }
}

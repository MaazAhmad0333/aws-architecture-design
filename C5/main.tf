# Task C5: A scaling strategy for Rahbar's traffic (Advanced)
# PDF Reference: Page 18 -> C5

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

resource "aws_launch_template" "web" {
  name_prefix   = "rahbar-c5-web-"
  image_id      = data.aws_ami.al2023.id
  instance_type = "t3.micro"
}

# 1. Web Tier ASG: Target Tracking + Scheduled Scaling (for evening rush & campaigns)
resource "aws_autoscaling_group" "web" {
  name                = "rahbar-c5-web-asg"
  vpc_zone_identifier = data.aws_subnets.default.ids
  min_size            = 1
  max_size            = 6
  desired_capacity    = 1

  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }
}

# Dynamic Target Tracking (keeps CPU ~50% for p95 < 500ms)
resource "aws_autoscaling_policy" "cpu_target" {
  name                   = "rahbar-c5-cpu-50"
  autoscaling_group_name = aws_autoscaling_group.web.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50.0
  }
}

# Scheduled Scaling for Evening Rush (17:00-21:00 PKT = 12:00-16:00 UTC)
resource "aws_autoscaling_schedule" "evening_rush_up" {
  scheduled_action_name  = "evening-rush-scale-up"
  min_size               = 3
  max_size               = 6
  desired_capacity       = 3
  recurrence             = "0 12 * * *"
  autoscaling_group_name = aws_autoscaling_group.web.name
}

resource "aws_autoscaling_schedule" "night_scale_down" {
  scheduled_action_name  = "night-scale-down"
  min_size               = 1
  max_size               = 6
  desired_capacity       = 1
  recurrence             = "0 16 * * *"
  autoscaling_group_name = aws_autoscaling_group.web.name
}

# 2. Nightly Reconciliation Job ASG: 100% Spot Instances (checkpoint-restartable, ~70% cheaper)
resource "aws_autoscaling_group" "nightly_spot" {
  name                = "rahbar-c5-nightly-spot-asg"
  vpc_zone_identifier = data.aws_subnets.default.ids
  min_size            = 0
  max_size            = 1
  desired_capacity    = 0

  mixed_instances_policy {
    instances_distribution {
      on_demand_base_capacity                  = 0
      on_demand_percentage_above_base_capacity = 0 # 100% Spot
      spot_allocation_strategy                 = "price-capacity-optimized"
    }
    launch_template {
      launch_template_specification {
        launch_template_id = aws_launch_template.web.id
        version            = "$Latest"
      }
      override { instance_type = "t3.micro" }
      override { instance_type = "t3a.micro" }
    }
  }
}

# Task C2: How software reaches an instance (Core, $0.00)
# PDF Reference: Pages 16-17 -> C2
# Uses Golden AMI + Launch Template versions + Release tag so instances boot in ~30s
# with zero package downloads at boot, 1-change releases, and 3-release rollback.

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# Launch Template (single place for releases: change var.release_version or AMI ID)
resource "aws_launch_template" "web" {
  name_prefix   = "rahbar-c2-web-"
  image_id      = data.aws_ami.al2023.id
  instance_type = "t3.micro"

  metadata_options {
    http_tokens = "required"
  }

  # Every running instance is tagged with its exact release version
  tag_specifications {
    resource_type = "instance"
    tags = {
      Name    = "rahbar-web-${var.release_version}"
      Release = var.release_version
      Project = "bootcamp"
      Owner   = var.owner_name
      Env     = "lab"
    }
  }
}

# Task C3: Storage for a self-managed database (Advanced, COSTS MONEY)
# PDF Reference: Page 17 -> C3
# IMPORTANT: Run ./teardown.sh right after running fio benchmark!

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 1. Nitro EC2 Instance (m6i.large supports high EBS bandwidth; ebs_optimized = true)
resource "aws_instance" "db_host" {
  ami           = data.aws_ami.al2023.id
  instance_type = "m6i.large"
  ebs_optimized = true
  tags          = { Name = "rahbar-c3-db-bench" }
}

# 2. gp3 Volume (200 GiB, 12,000 IOPS, 400 MiB/s) — can be modified live with 0 downtime!
resource "aws_ebs_volume" "pg_data" {
  availability_zone = aws_instance.db_host.availability_zone
  size              = var.db_size_gb
  type              = "gp3"
  iops              = var.db_iops
  throughput        = var.db_throughput
  encrypted         = true
  tags              = { Name = "rahbar-c3-pgdata" }
}

resource "aws_volume_attachment" "pg_attach" {
  device_name = "/dev/xvdf"
  volume_id   = aws_ebs_volume.pg_data.id
  instance_id = aws_instance.db_host.id
}

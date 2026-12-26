# Task C4: Backups and recovery for volumes (Core)
# PDF Reference: Pages 17-18 -> C4

# 1. Sample Database Volume to Back Up (1 GiB gp3 -> <$0.01/day)
resource "aws_ebs_volume" "db_vol" {
  availability_zone = "${var.aws_region}a"
  size              = 1
  type              = "gp3"
  encrypted         = true
  tags              = { Name = "rahbar-c4-db-vol", Backup = "daily" }
}

# 2. Backup Vaults (Mumbai primary + Singapore DR copy)
resource "aws_backup_vault" "mumbai" {
  name = "rahbar-c4-vault-mumbai"
}

resource "aws_backup_vault" "singapore" {
  provider = aws.singapore
  name     = "rahbar-c4-vault-singapore"
}

# 3. IAM Role for AWS Backup
resource "aws_iam_role" "backup" {
  name = "rahbar-c4-backup-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "backup.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "backup_policy" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_role_policy_attachment" "restore_policy" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores"
}

# 4. Backup Plan: 7 Daily + 4 Weekly + Copy to Singapore (ap-southeast-1)
resource "aws_backup_plan" "db_plan" {
  name = "rahbar-c4-db-backup-plan"

  rule {
    rule_name         = "daily-7d-copy-singapore"
    target_vault_name = aws_backup_vault.mumbai.name
    schedule          = "cron(0 2 * * ? *)" # Daily 02:00 UTC (RPO <= 24h)
    lifecycle {
      delete_after = 7
    }
    copy_action {
      destination_vault_arn = aws_backup_vault.singapore.arn
      lifecycle {
        delete_after = 7
      }
    }
  }

  rule {
    rule_name         = "weekly-4w"
    target_vault_name = aws_backup_vault.mumbai.name
    schedule          = "cron(0 3 ? * SUN *)"
    lifecycle {
      delete_after = 28
    }
  }
}

resource "aws_backup_selection" "db_volumes" {
  name         = "rahbar-c4-db-selection"
  iam_role_arn = aws_iam_role.backup.arn
  plan_id      = aws_backup_plan.db_plan.id

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "Backup"
    value = "daily"
  }
}

# 5. Recycle Bin Rule: Undo accidental snapshot/AMI deletion for 1 day (Checkbox 4)
resource "aws_rbin_rule" "undo_delete" {
  description   = "Protect EBS snapshots from accidental deletion for 1 day"
  resource_type = "EBS_SNAPSHOT"
  retention_period {
    retention_period_value = 1
    retention_period_unit  = "DAYS"
  }
}

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
terraform init && terraform apply -auto-approve
aws ec2 get-ebs-encryption-by-default --region ap-south-1
aws ec2 get-instance-metadata-defaults --region ap-south-1

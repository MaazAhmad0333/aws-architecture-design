#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""
terraform init && terraform apply -auto-approve

PUB_SUBNET=$(terraform output -raw public_lb_subnet_id)
REGION=$(aws configure get region || echo "ap-south-1")

echo "=== Enabling VPC Block Public Access (bidirectional) + Public LB Subnet Exclusion ==="
aws ec2 modify-vpc-block-public-access-options --region "$REGION" --internet-gateway-block-mode block-bidirectional
aws ec2 create-vpc-block-public-access-exclusion --region "$REGION" --subnet-id "$PUB_SUBNET" --internet-gateway-exclusion-mode allow-bidirectional
aws ec2 describe-vpc-block-public-access-options --region "$REGION"

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""
REGION=$(aws configure get region || echo "ap-south-1")

echo "=== Restoring VPC Block Public Access to OFF ==="
for excl in $(aws ec2 describe-vpc-block-public-access-exclusions --region "$REGION" --query "VpcBlockPublicAccessExclusions[].ExclusionId" --output text 2>/dev/null || true); do
  aws ec2 delete-vpc-block-public-access-exclusion --region "$REGION" --exclusion-id "$excl" || true
done
aws ec2 modify-vpc-block-public-access-options --region "$REGION" --internet-gateway-block-mode off || true
aws ec2 describe-vpc-block-public-access-options --region "$REGION"

terraform destroy -auto-approve

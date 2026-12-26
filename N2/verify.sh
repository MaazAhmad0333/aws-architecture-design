#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""

VPC_ID=$(terraform output -raw vpc_id)
REGION="ap-south-1"

echo "=== [1/2] Subnets & MapPublicIpOnLaunch (Checkboxes 1 & 3) ==="
aws ec2 describe-subnets --region "$REGION" --filters "Name=vpc-id,Values=$VPC_ID" \
  --query "Subnets[*].[Tags[?Key=='Name']|[0].Value,CidrBlock,AvailabilityZone,MapPublicIpOnLaunch]" \
  --output text

echo ""
echo "=== [2/2] Route Tables & Routes (Checkboxes 1, 2, 4) ==="
aws ec2 describe-route-tables --region "$REGION" --filters "Name=vpc-id,Values=$VPC_ID" \
  --query "RouteTables[*].{Name:Tags[?Key=='Name']|[0].Value,Routes:Routes[*].{Dest:DestinationCidrBlock,Target:GatewayId}}" \
  --output json

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""

VPC_ID=$(terraform output -raw vpc_id)
REGION="ap-south-1"

echo "=== [1/2] Fixed Egress Elastic IPs (for SMS Provider Allowlist) ==="
terraform output sms_provider_allowlist_ips

echo ""
echo "=== [2/2] Route Tables: App AZs -> Separate NAT GWs; DB -> Local Only ==="
aws ec2 describe-route-tables --region "$REGION" --filters "Name=vpc-id,Values=$VPC_ID" \
  --query "RouteTables[*].{Name:Tags[?Key=='Name']|[0].Value,Routes:Routes[*].{Dest:DestinationCidrBlock,IGW:GatewayId,NAT:NatGatewayId}}" \
  --output json

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""

VPC_ID=$(terraform output -raw vpc_id)
REGION="ap-south-1"

echo "=== [1/2] Security Groups (SG-to-SG chaining, zero instance IPs) ==="
aws ec2 describe-security-groups --region "$REGION" --filters "Name=vpc-id,Values=$VPC_ID" \
  --query "SecurityGroups[*].{Name:GroupName,Ingress:IpPermissions[*].{From:FromPort,To:ToPort,SGs:UserIdGroupPairs[*].GroupId,CIDRs:IpRanges[*].CidrIp}}" \
  --output json

echo ""
echo "=== [2/2] NACL Explicit Deny Rule (203.0.113.0/24) ==="
aws ec2 describe-network-acls --region "$REGION" --filters "Name=vpc-id,Values=$VPC_ID" \
  --query "NetworkAcls[*].Entries[?Egress==\`false\`].[RuleNumber,RuleAction,CidrBlock]" \
  --output text

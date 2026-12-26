#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""
terraform init && terraform apply -auto-approve

echo "=== Auditing ALL Public IPv4 Addresses in Account ==="
aws ec2 describe-addresses --region ap-south-1 --query "Addresses[*].{IP:PublicIp,AllocId:AllocationId,Assoc:AssociationId}" --output table
aws ec2 describe-network-interfaces --region ap-south-1 --query "NetworkInterfaces[?Association.PublicIp!=null].{ENI:NetworkInterfaceId,PublicIP:Association.PublicIp,Desc:Description}" --output table

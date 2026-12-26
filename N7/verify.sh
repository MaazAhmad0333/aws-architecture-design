#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export AWS_PAGER=""

TGW_ID=$(terraform output -raw transit_gateway_id)
echo "=== [1/2] Transit Gateway Route Tables (Dev & Prod Isolated; Both Reach Shared; Partner -> Tasks-API Only) ==="
for rt in $(aws ec2 describe-transit-gateway-route-tables --region ap-south-1 --filters "Name=transit-gateway-id,Values=$TGW_ID" --query "TransitGatewayRouteTables[].TransitGatewayRouteTableId" --output text); do
  NAME=$(aws ec2 describe-transit-gateway-route-tables --region ap-south-1 --transit-gateway-route-table-ids "$rt" --query "TransitGatewayRouteTables[0].Tags[?Key=='Name']|[0].Value" --output text)
  echo "--- Route Table: $NAME ($rt) ---"
  aws ec2 search-transit-gateway-routes --region ap-south-1 --transit-gateway-route-table-id "$rt" --filters "Name=state,Values=active" --query "Routes[*].[DestinationCidrBlock,TransitGatewayAttachments[0].ResourceId]" --output text
done

echo ""
echo "=== [2/2] Route 53 Private Hosted Zone (rahbar.internal) ==="
aws route53 list-hosted-zones-by-name --dns-name rahbar.internal --query "HostedZones[0].{Name:Name,Id:Id,PrivateZone:Config.PrivateZone}" --output json

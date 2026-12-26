#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
USER_ARN="arn:aws:iam::$ACCOUNT_ID:user/i6-contractor-bilal"
BOUNDARY_ARN=$(terraform output -raw cto_ceiling_arn)

echo "=== [1/2] Contractor Legit Action: Create workload role WITH CTO boundary (must be allowed) ==="
aws iam simulate-principal-policy \
  --policy-source-arn "$USER_ARN" \
  --action-names iam:CreateRole \
  --resource-arns "arn:aws:iam::$ACCOUNT_ID:role/workload-demo" \
  --context-entries "ContextKeyName=iam:PermissionsBoundary,ContextKeyValues=$BOUNDARY_ARN,ContextKeyType=string" \
  --query "EvaluationResults[0].{Action:EvalActionName,Decision:EvalDecision}" --output table

echo ""
echo "=== [2/2] Red-Team: 8 Privilege Escalation Paths (ALL must be denied) ==="

echo "1. CreateRole WITHOUT CTO boundary:"
aws iam simulate-principal-policy --policy-source-arn "$USER_ARN" \
  --action-names iam:CreateRole --resource-arns "arn:aws:iam::$ACCOUNT_ID:role/workload-evil" \
  --query "EvaluationResults[0].{Action:EvalActionName,Decision:EvalDecision}" --output text

for act in \
  iam:CreatePolicyVersion \
  iam:SetDefaultPolicyVersion \
  iam:AttachUserPolicy \
  iam:PutUserPolicy \
  iam:CreateAccessKey \
  iam:DeleteRolePermissionsBoundary \
  iam:AddUserToGroup; do
  DEC=$(aws iam simulate-principal-policy --policy-source-arn "$USER_ARN" \
    --action-names "$act" --resource-arns "*" \
    --query "EvaluationResults[0].EvalDecision" --output text)
  echo "$act -> $DEC"
done

echo "9. PassRole on non-workload admin role:"
aws iam simulate-principal-policy --policy-source-arn "$USER_ARN" \
  --action-names iam:PassRole --resource-arns "arn:aws:iam::$ACCOUNT_ID:role/admin-role" \
  --query "EvaluationResults[0].{Action:EvalActionName,Decision:EvalDecision}" --output text

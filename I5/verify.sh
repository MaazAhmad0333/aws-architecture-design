#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "=== [1/3] Test Matrix: Each Squad Member x Start/Stop/Terminate x Own vs Other Squad ==="
for user in i5-dev1-ali i5-dev2-sana i5-dev3-usman i5-dev4-zara i5-dev5-bilal; do
  if [[ "$user" == *"dev3"* || "$user" == *"dev4"* ]]; then
    USER_SQUAD="Pickups"
  else
    USER_SQUAD="Tracking"
  fi
  echo "--- User: $user (PrincipalTag Squad=$USER_SQUAD) ---"
  for target_squad in Tracking Pickups; do
    for act in ec2:StartInstances ec2:StopInstances ec2:TerminateInstances; do
      DEC=$(aws iam simulate-principal-policy \
        --policy-source-arn "arn:aws:iam::$ACCOUNT_ID:user/$user" \
        --action-names "$act" \
        --resource-arns "arn:aws:ec2:ap-south-1:$ACCOUNT_ID:instance/i-0123456789abcdef0" \
        --context-entries \
          "ContextKeyName=aws:PrincipalTag/Squad,ContextKeyValues=$USER_SQUAD,ContextKeyType=string" \
          "ContextKeyName=aws:ResourceTag/Squad,ContextKeyValues=$target_squad,ContextKeyType=string" \
        --query "EvaluationResults[0].EvalDecision" --output text)
      echo "  $act on Squad=$target_squad -> $DEC"
    done
  done
done

echo ""
echo "=== [2/3] Takeover Attempts (CreateTags & DeleteTags on Squad tag -> must be explicitDeny) ==="
for act in ec2:CreateTags ec2:DeleteTags; do
  aws iam simulate-principal-policy \
    --policy-source-arn "arn:aws:iam::$ACCOUNT_ID:user/i5-dev1-ali" \
    --action-names "$act" \
    --resource-arns "arn:aws:ec2:ap-south-1:$ACCOUNT_ID:instance/i-0123456789abcdef0" \
    --context-entries \
      "ContextKeyName=aws:PrincipalTag/Squad,ContextKeyValues=Tracking,ContextKeyType=string" \
      "ContextKeyName=aws:ResourceTag/Squad,ContextKeyValues=Pickups,ContextKeyType=string" \
      "ContextKeyName=aws:TagKeys,ContextKeyValues=Squad,ContextKeyType=stringList" \
    --query "EvaluationResults[0].{Action:EvalActionName,Decision:EvalDecision,MatchedStatements:MatchedStatements}" --output json
done

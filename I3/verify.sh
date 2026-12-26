#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

BUCKET=$(terraform output -raw bucket_name)
REGION=$(aws configure get region || echo "ap-south-1")

echo "=== [1/2] Validating all 3 policies with IAM Access Analyzer (Checkbox 3) ==="
for name in notes_api tasks_api reconcile_job; do
  ARN=$(terraform output -json policy_arns | jq -r ".$name")
  VER=$(aws iam get-policy --policy-arn "$ARN" --query "Policy.DefaultVersionId" --output text)
  DOC=$(aws iam get-policy-version --policy-arn "$ARN" --version-id "$VER" --query "PolicyVersion.Document" --output json)
  FINDINGS=$(aws accessanalyzer validate-policy --policy-type IDENTITY_POLICY --policy-document "$DOC" --region "$REGION" --query "findings[?findingType=='ERROR' || findingType=='SECURITY_WARNING']" --output json)
  echo "Policy $name -> Errors/SecurityWarnings: $FINDINGS"
done

echo ""
echo "=== [2/2] Simulating 3x4 S3 Access Matrix (Checkboxes 2 & 4) ==="
for role in notes-api tasks-api reconcile-job; do
  R_ARN=$(terraform output -json role_arns | jq -r ".\"$role\"")
  echo "--- Role: $role ---"
  aws iam simulate-principal-policy --policy-source-arn "$R_ARN" \
    --action-names s3:ListBucket \
    --resource-arns "arn:aws:s3:::$BUCKET" \
    --context-entries ContextKeyName=s3:prefix,ContextKeyValues=photos/,ContextKeyType=string \
    --query "EvaluationResults[*].{Action:EvalActionName,Decision:EvalDecision}" --output table

  for prefix in photos pod reports; do
    for act in s3:GetObject s3:PutObject; do
      DEC=$(aws iam simulate-principal-policy --policy-source-arn "$R_ARN" \
        --action-names "$act" \
        --resource-arns "arn:aws:s3:::$BUCKET/$prefix/test.txt" \
        --query "EvaluationResults[0].EvalDecision" --output text)
      echo "  $act on $prefix/ -> $DEC"
    done
  done
done

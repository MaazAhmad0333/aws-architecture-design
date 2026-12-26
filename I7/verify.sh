#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

POLICY_ARN=$(terraform output -raw policy_arn)
ROLE_ARN=$(terraform output -raw workload_role_arn)

echo "=== [1/4] Access Review: IAM Credential Report (Last-Used Evidence) ==="
aws iam generate-credential-report >/dev/null && sleep 2
aws iam get-credential-report --query Content --output text | base64 -d | cut -d',' -f1,4,5,9,10,11

echo ""
echo "=== [2/4] Saving BEFORE policy, then offboarding contractor & shrinking policy ==="
BEFORE_VER=$(aws iam get-policy --policy-arn "$POLICY_ARN" --query "Policy.DefaultVersionId" --output text)
aws iam get-policy-version --policy-arn "$POLICY_ARN" --version-id "$BEFORE_VER" --query "PolicyVersion.Document" --output json > /tmp/i7_before.json

terraform apply -auto-approve -var="offboard_contractor=true" -var="shrink_policy=true" >/dev/null

AFTER_VER=$(aws iam get-policy --policy-arn "$POLICY_ARN" --query "Policy.DefaultVersionId" --output text)
aws iam get-policy-version --policy-arn "$POLICY_ARN" --version-id "$AFTER_VER" --query "PolicyVersion.Document" --output json > /tmp/i7_after.json

echo "--- Policy Before-and-After Diff (Checkbox 2) ---"
diff -u /tmp/i7_before.json /tmp/i7_after.json || true
rm -f /tmp/i7_before.json /tmp/i7_after.json

echo ""
echo "=== [3/4] Confirm Contractor Cannot Sign In or Use Keys (Checkbox 3) ==="
aws iam get-user --user-name i7-contractor-bilal 2>&1 || true

echo ""
echo "=== [4/4] Confirm Workload Role Still Works After Offboarding (Checkbox 4) ==="
aws iam simulate-principal-policy --policy-source-arn "$ROLE_ARN" \
  --action-names s3:GetObject ec2:RunInstances \
  --resource-arns "arn:aws:s3:::rahbar-workloads-demo/photos/test.txt" \
  --query "EvaluationResults[*].{Action:EvalActionName,Decision:EvalDecision}" --output table

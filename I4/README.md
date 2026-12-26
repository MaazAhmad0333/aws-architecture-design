# I4 · Quick Run & Partner Test Guide

## 1. Your Side (Account Owner)
1. Copy `terraform.tfvars.example` to `terraform.tfvars` and put your friend's **12-digit AWS Account ID** in `partner_account_id`.
2. Build (**\$0.00** cost):
   ```bash
   ./build.sh
   ```
3. Send your friend the `vendor_role_arn` and `external_id` printed by Terraform.

## 2. Your Friend's Side (Monitoring Vendor)
Your friend runs these commands from **his own AWS account** (CloudShell or CLI):

1. **Test WITHOUT ExternalId (must FAIL — Checkbox 2):**
   ```bash
   aws sts assume-role --role-arn <VENDOR_ROLE_ARN> --role-session-name vendor-test
   ```
2. **Test WITH ExternalId (must SUCCEED — Checkbox 1):**
   ```bash
   CREDS=$(aws sts assume-role --role-arn <VENDOR_ROLE_ARN> --role-session-name vendor-test --external-id rahbar-vendor-secret-2026 --query 'Credentials' --output json)
   export AWS_ACCESS_KEY_ID=$(echo "$CREDS" | python3 -c "import sys,json; print(json.load(sys.stdin)['AccessKeyId'])")
   export AWS_SECRET_ACCESS_KEY=$(echo "$CREDS" | python3 -c "import sys,json; print(json.load(sys.stdin)['SecretAccessKey'])")
   export AWS_SESSION_TOKEN=$(echo "$CREDS" | python3 -c "import sys,json; print(json.load(sys.stdin)['SessionToken'])")

   aws ec2 describe-instances --region ap-south-1
   aws cloudwatch list-metrics --region ap-south-1
   ```
3. **Test S3 read (must FAIL — Checkbox 3):**
   ```bash
   aws s3 ls
   ```

## 3. Your Side — Check CloudTrail & Revoke (Checkboxes 4 & 5)
1. Wait ~5 minutes, then check CloudTrail for your friend's Account ID:
   ```bash
   aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventName,AttributeValue=AssumeRole --region ap-south-1 --max-results 5
   ```
2. **Cut off the vendor in 1 step & clean up:**
   ```bash
   ./teardown.sh
   ```
3. Ask your friend to run `aws sts assume-role ... --external-id rahbar-vendor-secret-2026` again — it will now fail with **`AccessDenied`**!

# I3 · Quick Run, Verify & Teardown

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and set your `owner_name`.
2. Build:
   ```bash
   ./build.sh
   ```
3. Run automated policy validation + 3x4 access matrix:
   ```bash
   ./verify.sh
   ```
4. Prove IMDSv2 temporary credentials & live S3 prefix isolation on the `t3.micro`:
   - In AWS Console (`ap-south-1`) -> **EC2** -> select `rahbar-i3-test-ec2` -> **Connect** -> **EC2 Instance Connect**.
   - Run:
     ```bash
     ls -la ~/.aws/ 2>&1 || true
     TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
     curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/iam/security-credentials/rahbar-role-notes-api
     aws s3 cp s3://rahbar-workloads-$(aws sts get-caller-identity --query Account --output text)/photos/test.txt -
     aws s3 cp s3://rahbar-workloads-$(aws sts get-caller-identity --query Account --output text)/pod/test.txt -
     ```
5. **Teardown immediately to save credits:**
   ```bash
   ./teardown.sh
   ```

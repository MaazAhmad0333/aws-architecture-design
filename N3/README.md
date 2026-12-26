# N3 · Quick Run, Verify & Teardown (COSTS MONEY — Tear Down Right Away!)

1. Build:
   ```bash
   ./build.sh
   ```
2. Verify fixed EIPs & per-AZ route tables:
   ```bash
   ./verify.sh
   ```
3. **Teardown IMMEDIATELY** (and check `aws ec2 describe-addresses --region ap-south-1` has 0 unattached EIPs):
   ```bash
   ./teardown.sh
   ```

# I5 · Quick Run, Verify & Teardown

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and set `owner_name`.
2. Build (**\$0.00** cost):
   ```bash
   ./build.sh
   ```
3. Run the automated test matrix + tag-takeover denial checks:
   ```bash
   ./verify.sh
   ```
4. Tear down immediately after saving your output:
   ```bash
   ./teardown.sh
   ```

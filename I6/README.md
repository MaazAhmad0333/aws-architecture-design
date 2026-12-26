# I6 · Quick Run, Red-Team Verify & Teardown

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and set `owner_name`.
2. Build (**\$0.00** cost):
   ```bash
   ./build.sh
   ```
3. Run the red-team simulation (1 legit action + 9 escalation paths):
   ```bash
   ./verify.sh
   ```
4. Tear down immediately after saving your output:
   ```bash
   ./teardown.sh
   ```

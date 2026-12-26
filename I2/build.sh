#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if [[ ! -f terraform.tfvars ]]; then
  echo "Missing terraform.tfvars — copy terraform.tfvars.example and fill in your values."
  exit 1
fi

terraform init
terraform apply -auto-approve

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [ -d "$HOME/.terraform.d/plugin-cache" ]; then
  terraform init -plugin-dir="$HOME/.terraform.d/plugin-cache"
else
  terraform init
fi
terraform apply -auto-approve "$@"

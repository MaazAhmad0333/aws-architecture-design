#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
terraform init -upgrade
terraform apply -auto-approve

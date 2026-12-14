#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 || ! "$1" =~ ^(plan|apply)$ || ! "$2" =~ ^(staging|production)$ ]]; then
  echo "usage: $0 plan|apply staging|production [terraform args]"
  exit 1
fi

cmd=$1
env=$2
shift 2

cd "$(dirname "$0")"
export AWS_PROFILE=$env

account_id=$(aws sts get-caller-identity --query Account --output text)
kms_key_arn=$(aws kms describe-key --key-id "alias/$env-terraform-state" --query KeyMetadata.Arn --output text)

terraform init -reconfigure -input=false \
  -backend-config="bucket=$env-terraform-state-$account_id" \
  -backend-config="kms_key_id=$kms_key_arn"

terraform "$cmd" -var="environment=$env" "$@"

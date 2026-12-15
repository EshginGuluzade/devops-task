#!/usr/bin/env bash
set -euo pipefail

# PR labels that will be added by Terraform plan workflow and read by the apply workflow.
gh label create staging --description "Terraform plan has changes in the staging account" --color 1d76db --force
gh label create production --description "Terraform plan has changes in the production account" --color d93f0b --force


#!/usr/bin/env bash
set -euo pipefail

SUFFIX="burns24"
RG="${1:-rg-data789-hw4-${SUFFIX}}"   # override: ./teardown_azure.sh <resource-group>

echo "▶ deleting resource group: $RG"
echo "  (removes the app, environment, registry, and workspace)"
az group delete -n "$RG" --yes --no-wait
echo
echo "✅ delete started. Confirm it's gone in a few minutes:"
echo "      az group exists -n $RG      # should print: false"

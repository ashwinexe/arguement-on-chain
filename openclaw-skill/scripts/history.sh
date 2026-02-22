#!/bin/bash
# Usage: history.sh [count]
set -euo pipefail

COUNT="${1:-10}"

cast call "$CONTRACT_ADDRESS" \
  "getRecentHistory(uint256)" \
  "$COUNT" \
  --rpc-url "$BASE_RPC_URL"

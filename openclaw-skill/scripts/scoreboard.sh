#!/bin/bash
# Usage: scoreboard.sh
set -euo pipefail

cast call "$CONTRACT_ADDRESS" \
  "getScoreboard()(address,uint256,uint256,address,uint256,uint256)" \
  --rpc-url "$BASE_RPC_URL"

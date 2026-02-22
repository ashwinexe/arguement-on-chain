#!/bin/bash
# Usage: query.sh <settlement_id>
set -euo pipefail

ID="$1"

cast call "$CONTRACT_ADDRESS" \
  "getSettlement(uint256)(uint256,string,string,address,address,address,uint8,uint256,uint256,bytes32)" \
  "$ID" \
  --rpc-url "$BASE_RPC_URL"

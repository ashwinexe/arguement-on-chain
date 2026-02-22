#!/bin/bash
# Usage: confirm.sh <settlement_id> <sender_private_key>
set -euo pipefail

ID="$1"
SENDER_KEY="$2"

cast send "$CONTRACT_ADDRESS" \
  "confirmSettlement(uint256)" \
  "$ID" \
  --rpc-url "$BASE_RPC_URL" \
  --private-key "$SENDER_KEY" \
  --json

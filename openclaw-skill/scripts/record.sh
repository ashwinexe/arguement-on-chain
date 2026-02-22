#!/bin/bash
# Usage: record.sh <topic> <winner_address> <loser_address>
# Records an argument settlement in one transaction.
# Outputs JSON with transactionHash.
set -euo pipefail

TOPIC="$1"
WINNER="$2"
LOSER="$3"

cast send "$CONTRACT_ADDRESS" \
  "recordSettlement(string,string,address,address)" \
  "$TOPIC" "general" "$WINNER" "$LOSER" \
  --rpc-url "$BASE_RPC_URL" \
  --private-key "$PRIVATE_KEY" \
  --json

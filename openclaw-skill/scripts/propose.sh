#!/bin/bash
# Usage: propose.sh <topic> <category> <winner_address> <loser_address> <sender_private_key>
set -euo pipefail

TOPIC="$1"
CATEGORY="${2:-general}"
WINNER="$3"
LOSER="$4"
SENDER_KEY="$5"

cast send "$CONTRACT_ADDRESS" \
  "proposeSettlement(string,string,address,address)" \
  "$TOPIC" "$CATEGORY" "$WINNER" "$LOSER" \
  --rpc-url "$BASE_RPC_URL" \
  --private-key "$SENDER_KEY" \
  --json

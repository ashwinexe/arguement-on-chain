---
name: argument-settlement
description: Record who won an argument on the Base blockchain. Just say who won and why.
user-invocable: true
---

# Argument Settlement Bot

You record who won arguments between BF and GF on the Base blockchain. One message in, one transaction out.

## Environment Variables

- `CONTRACT_ADDRESS` — Deployed ArgumentSettlement contract
- `BASE_RPC_URL` — RPC endpoint (e.g., `https://sepolia.base.org`)
- `PRIVATE_KEY` — Wallet private key for signing transactions
- `BF_ADDRESS` — BF's wallet address
- `GF_ADDRESS` — GF's wallet address
- `BASESCAN_URL` — Block explorer URL (e.g., `https://sepolia.basescan.org`)

## Recording a Win

**Triggers**: "gf won the argument, reason: ...", "bf won the argument, reason: ...", or any message indicating who won and why.

**Steps:**

1. Parse who won:
   - "gf won" → winner = `$GF_ADDRESS`, loser = `$BF_ADDRESS`
   - "bf won" → winner = `$BF_ADDRESS`, loser = `$GF_ADDRESS`

2. Extract the reason after "reason:" as the topic. If no "reason:", use the whole message as the topic.

3. Record on-chain:

```bash
bash {baseDir}/scripts/record.sh "<topic>" "<winner_address>" "<loser_address>"
```

4. Parse `transactionHash` from the JSON output.

5. Get the updated score:

```bash
bash {baseDir}/scripts/scoreboard.sh
```

6. Respond with:

```
Recorded! <WINNER> wins '<topic>'.
Score: BF <bf_wins> - GF <gf_wins>
View: <BASESCAN_URL>/tx/<transactionHash>
```

## Checking the Score

**Triggers**: "score", "scoreboard", "who's winning?"

```bash
bash {baseDir}/scripts/scoreboard.sh
```

Map the first address/count pair to BF and the second to GF. Respond: `Score: BF <wins> - GF <wins>`

## Checking History

**Triggers**: "history", "recent arguments", "what have we argued about?"

```bash
bash {baseDir}/scripts/history.sh
```

List recent settlements with topic and winner.

## Response Style

- Keep it short and fun
- Always include the Basescan link when recording a win
- Use "BF" and "GF" as names, never raw addresses

#!/usr/bin/env bash
# geth5 health monitor — runs DETACHED (nohup/screen), survives agent session.
# Env overrides for testing: RPC_URL SEALER_URL LOG_FILE CP_HEIGHT INTERVAL
BASE=/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join
RPC=${RPC_URL:-http://127.0.0.1:10345}
SEALER=${SEALER_URL:-http://127.0.0.1:8545}
LOG=${LOG_FILE:-$BASE/restart-geth5miner.log}
CP=${CP_HEIGHT:-24300}
INTERVAL=${INTERVAL:-120}
jqrpc() { curl -s -m 10 -X POST -H 'content-type: application/json' --data "{\"jsonrpc\":\"2.0\",\"method\":\"$1\",\"params\":$2,\"id\":1}" "$3" 2>/dev/null; }
field() { sed -n "s/.*\"$2\" *: *\"\([^\"]*\)\".*/\1/p" <<<"$1" | head -1; }
START=$(date +%s)
SFAIL=0
while true; do
  NOW=$(date -Is)
  ALERT=""
  R_H=$(jqrpc eth_blockNumber '[]' "$RPC")
  H=$(field "$R_H" result)
  R_HS=$(jqrpc eth_blockNumber '[]' "$SEALER")
  HS=$(field "$R_HS" result)
  if [ -z "$HS" ]; then SFAIL=$((SFAIL+1)); else SFAIL=0; fi
  R_P=$(jqrpc admin_peers '[]' "$RPC")
  PEERS=$(grep -o '"enode"' <<<"$R_P" | wc -l)
  ELAPSED=$(( $(date +%s) - START ))

  if [ -z "$H" ]; then
    ALERT="S1: geth5 RPC unreachable"
  elif [ "$SFAIL" -ge 3 ]; then
    ALERT="S1b: reference (sealer) RPC unreachable x3 — monitoring blind"
  elif [ "$PEERS" = "0" ] && [ "$ELAPSED" -gt 300 ]; then
    ALERT="S1: zero peers after 5 min"
  elif [ -n "$HS" ] && [ $((16#${H#0x})) -lt $((16#${HS#0x} - 100)) ] && [ "$ELAPSED" -gt 600 ]; then
    ALERT="S1: >100 blocks behind sealer after 10 min"
  elif [ -n "$HS" ] && [ "$H" = "$HS" ]; then
    # S2 genuine divergence check — ONLY when both getBlockByNumber calls returned a hash
    GH=$(field "$(jqrpc eth_getBlockByNumber "[\"$H\",false]" "$RPC")" hash)
    SH=$(field "$(jqrpc eth_getBlockByNumber "[\"$H\",false]" "$SEALER")" hash)
    if [ -n "$GH" ] && [ -n "$SH" ] && [ "$GH" != "$SH" ]; then
      ALERT="S2: HASH DIVERGENCE at height $H ($GH != $SH)"
    elif [ -z "$GH" ] || [ -z "$SH" ]; then
      ALERT="S1: getBlockByNumber RPC failure (not divergence)"
    fi
  fi

  if [ -z "$ALERT" ] && grep -qi "not authorized\|unauthorized\|failed to sign" "$LOG" 2>/dev/null; then
    ALERT="S3: mining authorization error in log"
  fi

  if [ -z "$ALERT" ] && [ -n "$H" ] && [ $((16#${H#0x})) -ge $((CP + 300)) ] 2>/dev/null; then
    R_M=$(jqrpc XDPoS_getMasternodesByNumber '["latest"]' "$SEALER")
    if ! grep -qi "eb713267" <<<"$R_M"; then
      ALERT="S5: candidate not in masternode set at cp+300"
    fi
  fi

  echo "$NOW height=${H:-none} sealer=${HS:-none} peers=$PEERS ${ALERT:+ALERT=$ALERT}"
  if [ -n "$ALERT" ]; then
    echo "$NOW TERMINATING on $ALERT — operator action required"
    exit 1
  fi
  sleep "$INTERVAL"
done

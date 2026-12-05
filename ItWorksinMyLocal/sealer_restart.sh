#!/usr/bin/env bash
# Rolling restart of one oldxdc sealer with its EXACT original launch args.
# Usage: sealer_restart.sh <N> <pid> <datadir> <p2p> <rpc> <ws> <coinbase> <sealname>
set -u
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal

N="$1"; OLD_PID="$2"; DATADIR="$3"; P2P="$4"; RPC="$5"; WS="$6"; CB="$7"; SEAL="$8"
BIN=./bin/oldxdc/Linux-x86_64/XDC
BOOT="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"
IDENT="Victus-MasterNode-0${N}"

echo "[restart] sealer-$N: killing pid $OLD_PID"
kill "$OLD_PID" 2>/dev/null
for i in $(seq 1 20); do kill -0 "$OLD_PID" 2>/dev/null || break; sleep 1; done
kill -9 "$OLD_PID" 2>/dev/null || true

nohup "$BIN" \
  --bootnodes "$BOOT" \
  --syncmode full \
  --datadir "$DATADIR" \
  --networkid 20118 \
  --port "$P2P" \
  --nat extip:172.25.222.172 \
  --identity "$IDENT" \
  --rpc --rpccorsdomain '*' \
  --ws --wsaddr=0.0.0.0 --wsorigins '*' \
  --wsport "$WS" \
  --rpcaddr 0.0.0.0 --rpcport "$RPC" --rpcvhosts '*' \
  --unlock "$CB" --etherbase "$CB" --password ./.pwd \
  --mine --gasprice 1 --targetgaslimit 420000000 --verbosity 3 \
  --rpcapi admin,db,eth,debug,miner,net,shh,txpool,personal,web3,XDPoS \
  --ethstats "Victus-oldxdc-v2.7.1-stable-0648a96a-seal0${N}-172-25-222-172:xdc_openscan_stats_2026@stats.xdcindia.com:443" \
  > "sealer-${N}.log" 2>&1 &

NEW_PID=$!
echo "[restart] sealer-$N: new pid $NEW_PID (log: sealer-${N}.log)"

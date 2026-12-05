#!/usr/bin/env bash
# Relaunch the three v2 producers (oldxdc-2/3/4 datadirs) on the patched
# binary bin/xdc-v2fix2 (branch fix-qc-zero-seed, commit f184516).
# Recreated 2026-10-27 after /tmp wipe destroyed /tmp/geth-v2fix2.
# See BLOCK_2701_ROOT_CAUSE.md §7a: all three must run the patched binary;
# vote/timeout messages need the pairwise sealer mesh (discovery alone
# interconnects sealers only via followers, which do not relay XDPoS msgs).
set -u
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
BIN=./bin/xdc-v2fix2
BOOTBIN=./bin/oldxdc/Linux-x86_64/bootnode
BOOT="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"
APIS="admin,db,eth,debug,miner,net,shh,txpool,personal,web3,XDPoS"

echo "== stop any leftover producers/bootnode =="
pkill -f "bin/xdc-v2fix2" 2>/dev/null; pkill -f "bootnode -nodekey" 2>/dev/null
sleep 3

echo "== start bootnode =="
nohup "$BOOTBIN" -nodekey bootnode.key -addr 0.0.0.0:30551 > bootnode.log 2>&1 &
echo "  bootnode pid $!"

launch() { # N datadir p2p http ws authrpc coinbase identity
  local N="$1" DATADIR="$2" P2P="$3" HTTP="$4" WS="$5" AUTH="$6" CB="$7" IDENT="$8"
  nohup "$BIN" \
    --bootnodes "$BOOT" \
    --syncmode full \
    --datadir "$DATADIR" \
    --networkid 20118 \
    --port "$P2P" \
    --nat extip:172.25.222.172 \
    --identity "$IDENT" \
    --http --http.addr 0.0.0.0 --http.port "$HTTP" --http.vhosts '*' --http.corsdomain '*' --http.api "$APIS" \
    --ws --ws.addr 0.0.0.0 --ws.port "$WS" --ws.origins '*' --ws.api "$APIS" \
    --authrpc.port "$AUTH" \
    --mine --miner.etherbase "$CB" --unlock "$CB" --password ./.pwd --allow-insecure-unlock \
    --verbosity 3 \
    > "sealer-${N}.log" 2>&1 &
  echo "  sealer-$N pid $! (http=$HTTP p2p=$P2P)"
}

echo "== launch three patched producers (coordinated) =="
launch 2 ./nodes/2 30304 8546 8556 8571 0x9714cc851452fee3e4874a9a6fa13b1a4a5ca160 Victus-MasterNode-02
launch 3 ./nodes/3 30305 8547 8557 8572 0xddf3c6de672613ba37f5ad80a5f8028b8fa7e190 Victus-MasterNode-03
launch 4 ./nodes/4 30306 8548 8558 8573 0x7d13a9d47a751acb06f24479378f4c5f8074240a Victus-MasterNode-04

echo "== wait for RPC =="
for port in 8546 8547 8548; do
  ok=""
  for i in $(seq 1 90); do
    resp=$(curl -s -m 2 -X POST -H 'Content-Type: application/json' \
      --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
      "http://localhost:$port" 2>/dev/null)
    case "$resp" in *'"result"'*) ok=1; break;; esac
    sleep 2
  done
  [ -n "$ok" ] && echo "  rpc $port up" || { echo "  rpc $port FAILED — see sealer log"; exit 1; }
done

echo "== pairwise admin_addPeer among the three sealers =="
enode() { curl -s -X POST -H 'Content-Type: application/json' \
  --data '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' "http://localhost:$1" \
  | python3 -c 'import json,sys; d=json.load(sys.stdin)["result"]; print(d["enode"].split("?")[0])'; }
E2=$(enode 8546); E3=$(enode 8547); E4=$(enode 8548)
addpeer() { curl -s -X POST -H 'Content-Type: application/json' \
  --data "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$2\"],\"id\":1}" "http://localhost:$1" >/dev/null; }
addpeer 8546 "$E3"; addpeer 8546 "$E4"
addpeer 8547 "$E2"; addpeer 8547 "$E4"
addpeer 8548 "$E2"; addpeer 8548 "$E3"
echo "  mesh: 2<->3<->4 done"
echo "== heights =="
for port in 8546 8547 8548; do
  h=$(curl -s -X POST -H 'Content-Type: application/json' \
    --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' "http://localhost:$port" \
    | python3 -c 'import json,sys;print(int(json.load(sys.stdin)["result"],16))')
  echo "  sealer http=$port height=$h"
done

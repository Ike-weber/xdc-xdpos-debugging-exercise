#!/usr/bin/env bash
# geth-5 relaunch on bin/xdc-v2fix2 (2026-10-28): the older bin/geth build
# computes a different state root at the v2 switch block 2700 and re-orgs out
# of the canonical chain whenever the syncer re-validates that region. The
# patched producer binary validates the healed chain by construction, so node 5
# runs it as a pure follower (NO --mine/--unlock — follower only).
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
BOOT="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"
APIS="admin,db,eth,debug,miner,net,shh,txpool,personal,web3,XDPoS"
nohup ./bin/xdc-v2fix2 \
  --bootnodes "$BOOT" \
  --syncmode full \
  --datadir ./nodes/5 \
  --networkid 20118 \
  --port 30307 \
  --nat extip:172.25.222.172 \
  --identity Victus-ModernGeth-05 \
  --http --http.addr 0.0.0.0 --http.port 8549 --http.vhosts '*' --http.corsdomain '*' --http.api "$APIS" \
  --ws --ws.addr 0.0.0.0 --ws.port 8559 --ws.origins '*' --ws.api "$APIS" \
  --authrpc.port 8609 \
  --verbosity 3 \
  >> 5-geth.log 2>&1 &
echo "geth-5 (xdc-v2fix2 follower) pid $!"

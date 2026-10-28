#!/usr/bin/env bash
# Start the full 9-client topology on chain 20118:
#   producers : oldxdc-1 (2.7.1, NOT in v2 set — seals its own fork), sealers 2/3/4
#               MUST stay on bin/xdc-v2fix2 (patched) — unpatched 2.7.1 producers
#               re-wedge at QCNumber=0. This script does NOT touch 2/3/4; run
#               restart_v2fix_producers.sh first if they are down.
#   follower  : node 5 (geth-family follower, ./nodes/5) — runs bin/xdc-v2fix2
#               (NOT bin/geth): the older bin/geth build diverges at the v2
#               switch block 2700 (state-root mismatch) and re-orgs out of the
#               canonical chain; xdc-v2fix2 validates the healed chain. No
#               --mine/--unlock — follower only. See relaunch_geth5_v2fix.sh.
#   joins     : besu (9945), nethermind (10047), reth (10145), xone (10245, mines
#               0x946a — not in v2 set, cannot seal v2)
# Known follower limits (BLOCK_2701_ROOT_CAUSE.md): besu parks ~1799 (checkpoint
# state-root divergence), reth cannot cross the v1->v2 switch (~2563), xone may
# reject the healed 2701' (doc §8 risk 2). These are client bugs, not topology.
set -u
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
OLDXDC=./bin/oldxdc/Linux-x86_64/XDC
GETH5=./bin/geth/Linux-x86_64/geth
BINV2FIX=./bin/xdc-v2fix2
BOOT="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

echo "== 1/6 oldxdc-1 (2.7.1 producer, own fork, not in v2 set) =="
pkill -f "bin/oldxdc.*nodes/1 " 2>/dev/null; sleep 2
nohup "$OLDXDC" \
  --bootnodes "$BOOT" --syncmode full --datadir ./nodes/1 --networkid 20118 \
  --port 30303 --nat extip:172.25.222.172 --identity Victus-MasterNode-01 \
  --rpc --rpccorsdomain '*' --ws --wsaddr=0.0.0.0 --wsorigins '*' \
  --wsport 8555 --rpcaddr 0.0.0.0 --rpcport 8545 --rpcvhosts '*' \
  --unlock 0x3b46ffc6532460fdf566ee67e1a852d58318e4a9 \
  --etherbase 0x3b46ffc6532460fdf566ee67e1a852d58318e4a9 --password ./.pwd \
  --mine --gasprice 1 --targetgaslimit 420000000 --verbosity 3 \
  --rpcapi admin,db,eth,debug,miner,net,shh,txpool,personal,web3,XDPoS \
  > sealer-1.log 2>&1 &
echo "  oldxdc-1 pid $! (rpc=8545 p2p=30303)"

echo "== 2/6 node 5 (geth-family follower on xdc-v2fix2, ./nodes/5) =="
pkill -f "bin/geth.*nodes/5 " 2>/dev/null; pkill -f "bin/xdc-v2fix2.*nodes/5 " 2>/dev/null; sleep 2
nohup "$BINV2FIX" \
  --bootnodes "$BOOT" --syncmode full --datadir ./nodes/5 --networkid 20118 \
  --port 30307 --nat extip:172.25.222.172 --identity Victus-ModernGeth-05 \
  --http --http.addr 0.0.0.0 --http.port 8549 --http.vhosts '*' --http.corsdomain '*' \
  --http.api admin,db,eth,debug,miner,net,shh,txpool,personal,web3,XDPoS \
  --ws --ws.addr 0.0.0.0 --ws.port 8559 --ws.origins '*' --ws.api admin,db,eth,debug,miner,net,shh,txpool,personal,web3,XDPoS \
  --authrpc.port 8609 \
  --verbosity 3 \
  > 5-geth.log 2>&1 &
echo "  geth-5 pid $! (rpc=8549 p2p=30307)"

echo "== 3/6 join-besu (rpc=9945) =="
screen -S join-besu -X quit 2>/dev/null; sleep 1
screen -dmS join-besu bash -c 'cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal && ./run_join_besu.sh > join_besu.log 2>&1'
echo "  screen join-besu"

echo "== 4/6 join-nethermind (rpc=10047) =="
screen -S join-nethermind -X quit 2>/dev/null; sleep 1
screen -dmS join-nethermind bash -c 'cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal && NETHERMIND_DIST=/home/parth/nethermind/output/linux-x64 ./run_join_nethermind.sh > join_nethermind.log 2>&1'
echo "  screen join-nethermind"

echo "== 5/6 join-reth (rpc=10145) =="
screen -S join-reth -X quit 2>/dev/null; sleep 1
screen -dmS join-reth bash -c 'cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal && ./run_join_reth.sh > join_reth.log 2>&1'
echo "  screen join-reth"

echo "== 6/6 join-xone (rpc=10245, mines non-set 0x946a) =="
screen -S join-xone -X quit 2>/dev/null; sleep 1
screen -dmS join-xone bash -c 'cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal && ./run_join_xone.sh > join_xone.log 2>&1'
echo "  screen join-xone"

echo "== done. Verify with:  ./status_9clients.sh =="

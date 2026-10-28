#!/usr/bin/env bash
# Coordinated restart of the 8 producer nodes to flush the network-wide
# phantom #1265 want. Followers (join-besu, join-reth, join-nethermind) and
# the bootnode are left alone. Exact original launch commands, plus per-node
# log redirection for future diagnosis.
set -u
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
XONE=./bin/xone/Linux-x86_64/xone
BOOT="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

echo "== step 1: stop the 4 xone screens =="
for s in xone-mine validator-besu validator-nethermind join-xone; do
  screen -S "$s" -X quit 2>/dev/null && echo "  quit screen $s"
done
sleep 5
# sweep orphan xone procs (pattern avoids matching this script's own cmdline)
pkill -f "nodes/xone-mine " 2>/dev/null; pkill -f "nodes/validator-besu " 2>/dev/null
pkill -f "nodes/validator-nethermind " 2>/dev/null; pkill -f "nodes/xone-sync " 2>/dev/null
sleep 3
echo "remaining xone procs: $(pgrep -cf 'xone -override' || true)"

echo "== step 2: relaunch xone miners (exact args + log redirect) =="
screen -dmS xone-mine bash -c "$XONE -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/xone-mine -port 32113 -discovery.port 32113 -authrpc.port 10646 -bootnodes \"$BOOT\" -http -http.addr 0.0.0.0 -http.port 10445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0x573c9e7d4ebb8776fb9f0850b9aeaad702443aec --unlock 0x573c9e7d4ebb8776fb9f0850b9aeaad702443aec --password .pwd > xone-mine.log 2>&1"
screen -dmS validator-besu bash -c "$XONE -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/validator-besu -port 33113 -discovery.port 33113 -authrpc.port 11646 -bootnodes \"$BOOT\" -http -http.addr 0.0.0.0 -http.port 11445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0xd625f046db17a7023883599053c6640ab4bb9bb3 --unlock 0xd625f046db17a7023883599053c6640ab4bb9bb3 --password .pwd > validator-besu.log 2>&1"
screen -dmS validator-nethermind bash -c "$XONE -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/validator-nethermind -port 34113 -discovery.port 34113 -authrpc.port 12646 -bootnodes \"$BOOT\" -http -http.addr 0.0.0.0 -http.port 12445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0xeb713267b758b8ce55e7853f891a66854cfea11f --unlock 0xeb713267b758b8ce55e7853f891a66854cfea11f --password .pwd > validator-nethermind.log 2>&1"
screen -dmS join-xone bash -c "exec ./join.sh --client xone --genesis ./genesis/genesis.json --bootnodes \"$BOOT\" --chainid 20118 --mine 0x946a61480a3c5417f401fda1e857fcdf199d12d9"
echo "  relaunched: xone-mine, validator-besu, validator-nethermind, join-xone"

echo "== step 3: rolling restart of 4 oldxdc sealers =="
bash sealer_restart.sh 2 119527 ./nodes/2 30304 8546 8556 xdc9714cc851452fee3e4874a9a6fa13b1a4a5ca160 seal02
bash sealer_restart.sh 3 76296 ./nodes/3 30305 8547 8557 xdcddf3c6de672613ba37f5ad80a5f8028b8fa7e190 seal03
bash sealer_restart.sh 4 76345 ./nodes/4 30306 8548 8558 xdc7d13a9d47a751acb06f24479378f4c5f8074240a seal04
bash sealer_restart.sh 1 76161 ./nodes/1 30303 8545 8555 xdc3b46ffc6532460fdf566ee67e1a852d58318e4a9 seal01
echo "== done; producer procs now: =="
pgrep -cf "XDC --bootnodes"; pgrep -cf "xone -override" || true

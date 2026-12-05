#!/usr/bin/env bash
# Relaunch only oldxdc-1 (2.7.1 producer, own fork, not in v2 set).
# Extracted verbatim from start_9clients.sh step 1/6.
set -u
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
OLDXDC=./bin/oldxdc/Linux-x86_64/XDC
BOOT="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

pkill -f "oldxdc/Linux-x86_64/XDC --bootnodes.*--datadir ./nodes/1 " 2>/dev/null
sleep 3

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
echo "oldxdc-1 pid $! (rpc=8545 p2p=30303)"

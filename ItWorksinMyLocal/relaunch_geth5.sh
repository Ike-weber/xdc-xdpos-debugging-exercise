#!/usr/bin/env bash
# geth-5 relaunch after datadir reseat from sealer-2 clone (fork at 2699, 2026-10-28).
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
nohup ./bin/geth/Linux-x86_64/geth --datadir ./nodes/5 --networkid 20118 --syncmode full \
  --bootnodes "enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551" \
  --port 30307 --nat extip:172.25.222.172 \
  --http --http.addr 0.0.0.0 --http.port 8549 --http.vhosts '*' --http.corsdomain '*' \
  --http.api eth,net,web3,txpool,debug,admin,XDPoS \
  --ws --ws.addr 0.0.0.0 --ws.origins '*' --ws.port 8559 --ws.api eth,net,web3,XDPoS \
  --authrpc.port 8609 --identity Victus-ModernGeth-05 \
  >> 5-geth.log 2>&1 &
echo "geth-5 pid $!"

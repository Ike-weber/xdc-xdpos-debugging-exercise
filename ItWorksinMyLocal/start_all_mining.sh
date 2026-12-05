#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

BOOTNODE_ENODE="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

# validator addresses
NODE5_MINER="0x1be31a94361a391bbafb2a4ccd704f57dc04d4bb"
BESU_MINER="0xf071b163b372a03219292a967462ad495b268721"
RETH_MINER="0xa66cf33fec2c465f44cb524e8f821029b34d33ab"
XONE_MINER="0x3B46FFc6532460Fdf566ee67e1A852D58318e4a9"
NETHERMIND_MINER="0x7D13A9D47a751ACb06F24479378F4c5F8074240a"

echo "=== 1️⃣  Legacy 4‑node validators (run.sh) ==="
screen -dmS localnet ./run.sh

echo "=== 2️⃣  Wait for bootnode & sealers ==="
sleep 10

echo "=== 3️⃣  Mining modern‑geth node‑5 (port 8549) ==="
screen -dmS node5-mine bash -c '
  ./bin/geth/Linux-x86_64/geth \
    --datadir ./nodes/5 \
    --networkid 20118 \
    --syncmode full \
    --bootnodes "'"$BOOTNODE_ENODE"'" \
    --port 30307 \
    --nat extip:172.25.222.172 \
    --http --http.addr 0.0.0.0 --http.port 8549 --http.vhosts "*" --http.corsdomain "*" \
    --http.api eth,net,web3,txpool,debug,admin,XDPoS \
    --ws --ws.addr 0.0.0.0 --ws.origins "*" --ws.port 8559 --ws.api eth,net,web3,XDPoS \
    --authrpc.port 8599 \
    --identity "Victus-ModernGeth-05" \
    --mine --miner.etherbase '"$NODE5_MINER"' --unlock '"$NODE5_MINER"' --password .pwd \
    > node5-mine.log 2>&1
'

echo "=== 4️⃣  Mining Besu (join‑besu, RPC 9945) ==="
screen -dmS join-besu bash -c '
  ./bin/besu/Linux-x86_64/besu \
    --genesis-file ./genesis/genesis.json \
    --data-path ./nodes/besu-mine \
    --network-id 20118 \
    --bootnodes "'"$BOOTNODE_ENODE"'" \
    --p2p-port 31713 \
    --rpc-http-enabled --rpc-http-port 9945 --rpc-http-api ETH,NET,WEB3,ADMIN,DEBUG,TXPOOL,XDPoS \
    --rpc-ws-enabled --rpc-ws-port 9946 --rpc-ws-api ETH,NET,WEB3,ADMIN,DEBUG,TXPOOL,XDPoS \
    --miner-enabled --miner-coinbase '"$BESU_MINER"' --miner-password-file .pwd \
    > besu-mine.log 2>&1
'

echo "=== 5️⃣  Mining Reth (join‑reth, RPC 10145) ==="
screen -dmS join-reth bash -c '
  ./bin/reth/Linux-x86_64/xdc-reth node \
    --chain ./genesis/genesis.json \
    --datadir ./nodes/reth-mine \
    --http --http.addr 0.0.0.0 --http.port 10145 --http.api eth,net,web3,txpool,debug,admin,XDPoS \
    --ws --ws.addr 0.0.0.0 --ws.port 10146 --ws.api eth,net,web3,txpool,debug,admin,XDPoS \
    --authrpc.addr 0.0.0.0 --authrpc.port 11145 \
    --port 31913 \
    --bootnodes "'"$BOOTNODE_ENODE"'" \
    --mine --miner.etherbase '"$RETH_MINER"' --unlock '"$RETH_MINER"' --password .pwd \
    > reth-mine.log 2>&1
'

echo "=== 6️⃣  Mining Xone (join‑xone, RPC 10245) ==="
screen -dmS join-xone bash -c '
  ./bin/xone/Linux-x86_64/xone \
    -override.genesis ./genesis/genesis.json \
    -networkid 20118 \
    -datadir ./nodes/xone-mine \
    -port 32013 -discovery.port 32013 -authrpc.port 11245 \
    -bootnodes "'"$BOOTNODE_ENODE"'" \
    -http -http.addr 0.0.0.0 -http.port 10245 \
    -http.api eth,net,web3,txpool,debug,admin,XDPoS \
    --mine --miner.etherbase '"$XONE_MINER"' --unlock '"$XONE_MINER"' --password .pwd \
    > xone-mine.log 2>&1
'

echo "=== 7️⃣  Mining Nethermind (join‑nethermind, RPC 10047) ==="
screen -dmS join-nethermind bash -c '
  ./bin/nethermind/Linux-x86_64/.dist-nethermind/nethermind \
    --config xdc-custom-20118 \
    --datadir ./nodes/nethermind-mine \
    --JsonRpc.Enabled true \
    --JsonRpc.Port 10047 \
    --JsonRpc.Host 0.0.0.0 \
    --JsonRpc.EnabledModules "Eth,Net,Web3,Admin,Debug,TxPool,XDPoS" \
    --Network.P2PPort 31813 \
    --Network.DiscoveryPort 31813 \
    --Init.IsMiner true \
    --Init.Coinbase '"$NETHERMIND_MINER"' \
    --Init.PasswordFile .pwd \
    --bootnodes "'"$BOOTNODE_ENODE"'" \
    > nethermind-mine.log 2>&1
'

echo "=== All 9 mining nodes launched ==="
screen -ls
echo "Check status with: ./status.sh"
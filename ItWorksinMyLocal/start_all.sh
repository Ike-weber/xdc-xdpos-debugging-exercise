#!/bin/bash
# Start the full XDC XDPoS local network with 8 validators (4 local + 4 join clients mining).
# Run from the ItWorksinMyLocal directory.

set -e
cd "$(dirname "$0")"

BOOTNODE_ENODE="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

echo "=== Starting local 5‑node network (4 validators + modern geth follower) ==="
screen -dmS localnet ./run.sh --mixed

echo "=== Waiting for bootnode and validators to come up ==="
sleep 10

echo "=== Starting join‑clients ==="
screen -dmS join-besu bash ./run_join_besu.sh
screen -dmS join-nethermind bash ./run_join_nethermind.sh
screen -dmS join-reth bash ./run_join_reth.sh
screen -dmS join-xone bash ./run_join_xone.sh

echo "=== Starting extra validator nodes (for besu/nethermind validator slots) ==="
screen -dmS validator-besu bash -c './bin/xone/Linux-x86_64/xone -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/validator-besu -port 33113 -discovery.port 33113 -authrpc.port 11646 -bootnodes "enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551" -http -http.addr 0.0.0.0 -http.port 11445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0xd625f046db17a7023883599053c6640ab4bb9bb3 --unlock 0xd625f046db17a7023883599053c6640ab4bb9bb3 --password .pwd > validator-besu.log 2>&1'
screen -dmS validator-nethermind bash -c './bin/xone/Linux-x86_64/xone -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/validator-nethermind -port 34113 -discovery.port 34113 -authrpc.port 12646 -bootnodes "enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551" -http -http.addr 0.0.0.0 -http.port 12445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0xeb713267b758b8ce55e7853f891a66854cfea11f --unlock 0xeb713267b758b8ce55e7853f891a66854cfea11f --password .pwd > validator-nethermind.log 2>&1'

echo "=== Starting mining Xone node (for reth validator slot) ==="
screen -dmS xone-mine bash -c './bin/xone/Linux-x86_64/xone -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/xone-mine -port 32113 -discovery.port 32113 -authrpc.port 10646 -bootnodes "enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551" -http -http.addr 0.0.0.0 -http.port 10445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0x573c9e7d4ebb8776fb9f0850b9aeaad702443aec --unlock 0x573c9e7d4ebb8776fb9f0850b9aeaad702443aec --password .pwd > xone-mine.log 2>&1'

echo "=== All nodes launched ==="
echo "Screen sessions:"
screen -ls
echo ""
echo "Check status with: ./status.sh"
echo "RPC endpoints:"
echo "  Local validators:    http://127.0.0.1:8545-8548"
echo "  Join clients:        http://127.0.0.1:9945 (besu), 10047 (nethermind), 10145 (reth), 10245 (xone)"
echo "  Extra validators:    http://127.0.0.1:11445 (besu validator), 12445 (nethermind validator)"
echo "  Mining Xone (reth):  http://127.0.0.1:10445"
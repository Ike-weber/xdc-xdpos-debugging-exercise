#!/bin/bash
BOOTNODE_ENODE="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

# Start xone for besu validator (validator 7: 0xd625f046db17a7023883599053c6640ab4bb9bb3)
screen -dmS validator-besu bash -c './bin/xone/Linux-x86_64/xone -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/validator-besu -port 33113 -discovery.port 33113 -authrpc.port 11646 -bootnodes "'"$BOOTNODE_ENODE"'" -http -http.addr 0.0.0.0 -http.port 11445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0xd625f046db17a7023883599053c6640ab4bb9bb3 --unlock 0xd625f046db17a7023883599053c6640ab4bb9bb3 --password .pwd > validator-besu.log 2>&1'

# Start xone for nethermind validator (validator 8: 0xeb713267b758b8ce55e7853f891a66854cfea11f)
screen -dmS validator-nethermind bash -c './bin/xone/Linux-x86_64/xone -override.genesis ./genesis/genesis.json -networkid 20118 -datadir ./nodes/validator-nethermind -port 34113 -discovery.port 34113 -authrpc.port 12646 -bootnodes "'"$BOOTNODE_ENODE"'" -http -http.addr 0.0.0.0 -http.port 12445 -http.api eth,net,web3,txpool,debug,admin,XDPoS --mine --miner.etherbase 0xeb713267b758b8ce55e7853f891a66854cfea11f --unlock 0xeb713267b758b8ce55e7853f891a66854cfea11f --password .pwd > validator-nethermind.log 2>&1'

echo "Started 2 extra validator nodes"
screen -ls

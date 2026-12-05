#!/bin/bash
BOOTNODE_ENODE="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"
exec ./join.sh --client nethermind --genesis ./genesis/genesis.json --bootnodes "$BOOTNODE_ENODE" --rpcport 10047 --chainid 20118

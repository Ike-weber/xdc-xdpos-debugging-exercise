#!/bin/bash
# One-shot fast-sync attempt for join-nethermind (2026-10-28): full sync stalls
# at 0 (documented nethermind download stall). FastSync downloads headers/bodies
# with header-validation-only, which may get past the full-sync validation gate.
BOOTNODE_ENODE="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"
exec ./join.sh --client nethermind --genesis ./genesis/genesis.json --bootnodes "$BOOTNODE_ENODE" --rpcport 10047 --chainid 20118 --syncmode fast

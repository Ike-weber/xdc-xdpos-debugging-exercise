#!/bin/bash
# join-reth MINING launcher — mines on every start.
# XDC_PRODUCE activates reth's XDPoS block producer; the signer key is the
# genesis reth-slot key (0x573C9E7D4ebb8776FB9f0850B9aEAAD702443AEc).
# Note: this address must be IN the on-chain validator set for its blocks to be
# accepted (currently it is not — kicked at cp #900; needs re-election or reset).
set -e
cd "$(dirname "$0")"

export XDC_PRODUCE=1
export XDC_SIGNER_KEY_FILE="$PWD/nodes/reth-mine/signer.key"
export XDC_SIGNER_ADDRESS="0x573C9E7D4ebb8776FB9f0850B9aEAAD702443AEc"

BOOTNODE="enode://ec569f5d52cefee5c5405a0c5db720dc7061f3085e0682dd8321413430ddda6a177b85db75b0daf83d2e68760ba3f5beb4ba9e333e7d52072fba4d39b05a0451@172.25.222.172:30551"

exec ./join.sh --client reth --genesis ./genesis/genesis.json --bootnodes "$BOOTNODE" --chainid 20118

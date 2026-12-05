# Network Recovery Report — 2026-10-21

## Executive summary

The entire network was down (no processes, no screen sessions). It has been fully
restarted and all 9 nodes are now verified on ONE canonical chain.

**The critical fix:** the live chain's genesis file had been overwritten on
Oct 8 09:42 and did not exist anywhere on disk under its original content. It was
reconstructed exactly:

    genesis-live.json = genesis/genesis.json.backup-20261004  (content)
                      + timestamp 0x6ac66164                  (= 2026-10-07 15:12:36 UTC)

Verified: `XDC init` from this file produces genesis hash
0x93b75c9eb9d346e3a6818c44e43003e6c7ed2a1a7bec6510683f093e64e3ca8d, which matches
the hash of block 0 on every live sealer.

Saved at: `genesis/genesis-live.json` — **use this file for ALL join clients and
any future datadir initializations for this network.**

## Live chain facts (verified 2026-10-21 ~06:45 UTC)

- chainId: 20118
- genesis hash: 0x93b75c9eb9d346e3a6818c44e43003e6c7ed2a1a7bec6510683f093e64e3ca8d
- genesis timestamp: 0x6ac66164 (2026-10-07 15:12:36 UTC)
- extraData: 177 bytes (matches backup-20261004 and all-clients/genesis.json)
- tip at verification: ~7,507 and climbing (~1.8 s/block)
- the "~100,867" figure from earlier summaries belongs to a DIFFERENT network
  (the sibling ItWorksinMyLocal exercise topology, ports 8611+, last ran Oct 8).
  Do not use it for this chain.

## Genesis hash registry (oldxdc `XDC init` oracle — verified)

| File | Genesis hash |
|---|---|
| **genesis-live.json (RECOVERED — matches live chain)** | **0x93b75c9e…e3ca8d** |
| genesis/genesis.json (= genesis-20118.json, overwritten Oct 8 09:42) | 0x2a50851e… |
| genesis/genesis-local.json (= ~/xdc-genesis.json = non-join genesis.json) | 0xfb15307c… |
| genesis/genesis-xone-fix.json (= ~/besu-test/data/genesis.json) | 0xe1773389… |
| genesis/genesis.json.backup-20261004 (as-is, ts 0x6ac1f46d) | 0x6370395d… |
| nodes/all-clients/genesis.json (ts 0x0) | 0xe7c9d165… |
| ../ItWorksinMyLocal/genesis/genesis-20118.json (= ~/reth-test) | 0xd62668c2… |
| git-committed template (178B extraData) | 0x4b750a17… |

WARNING: `genesis/genesis.json` (what run.sh feeds fresh datadirs) is chain
0x2a50851e, NOT the live chain. Any FUTURE sealer re-init from it will fork the
network. Either restore genesis-live.json over genesis.json (with approval) or
always pass --genesis genesis-live.json explicitly.

## Node status (verified via RPC)

| Node | Port | Height | Peers | Role |
|---|---|---|---|---|
| oldxdc-1 (0xfeefe597…) | 8545 | tip | 7-8 | sealer, mining |
| oldxdc-2 (0xa66cf33f…) | 8546 | tip | 7-8 | sealer, mining |
| oldxdc-3 (0xd8e02afd…) | 8547 | tip | 7-8 | sealer, mining |
| oldxdc-4 (0xf071b163…) | 8548 | tip | 7-8 | sealer, mining |
| node-5 modern geth | 8549 | tip | 5 | follower (no coinbase/mining) |
| join-besu (sync-live) | 9945 | tip | 4 | follower, synced |
| join-nethermind (sync-live) | 10045 | tip | 4 | follower, synced |
| join-reth (sync-live) | 10145 | tip | 2-4 | follower, synced |
| join-xone (sync-live) | 10245 | tip | 5 | follower, synced |

Cross-client check: block 7,491 has hash 0x12b4a9a3… on ALL 9 nodes.
Miner rotation over blocks 7,446-7,507: the four sealer coinbases produced
16/15/15/15 blocks — even XDPoS v2 rotation. Node-5 and all join clients
produced 0 blocks (followers).

## Process topology (screen sessions)

    screen -r xdc-core          # 4 oldxdc sealers + geth node-5 (run.sh --mixed)
    screen -r join-xone         # ./join.sh --client xone    --genesis genesis/genesis-live.json --datadir nodes/xone-sync-live
    screen -r join-besu         # ./join.sh --client besu    --genesis genesis/genesis-live.json --datadir nodes/besu-sync-live
    screen -r join-reth         # ./join.sh --client reth    --genesis genesis/genesis-live.json --datadir nodes/reth-sync-live
    screen -r join-nethermind   # ./join.sh --client nethermind --genesis genesis/genesis-live.json --datadir nodes/nethermind-sync-live

Bootnodes for join clients (4 sealer enodes, machine IP 172.25.222.172,
ports 30303-30306): saved at /tmp/local-bootnodes.env — regenerate from
peers.list if lost.

Datadirs used before this recovery are preserved untouched (xone-sync,
besu-sync-correct, reth-sync, nethermind-sync) — they hold other chains
(fb15307c / 2a50851e / 96f121e9) and are NOT compatible with the live chain.

## Fixes applied this session

1. join.sh line 1349: removed a spurious `fi` that orphaned an `else`,
   killing every nethermind/xone launch with a parse error.
   Backup: join.sh.backup-syntax-fix-20261021
2. Recovered genesis-live.json (see above).
3. All nodes moved into detached screen sessions for durability.

## Next: multi-client mining investigation (Priority 3)

Per the xdpos-mining-debug skill: isolated one-validator tests per client,
datadir nodes/<client>-mine-test, RPC ports outside 8544-8549/9945-10345
(e.g. 8621), never touching the live 4-sealer set. Verdicts so far (followers
only; consensus participation UNTESTED yet): all four join clients sync the
XDPoS chain, which proves header/block validation but NOT sealing capability.

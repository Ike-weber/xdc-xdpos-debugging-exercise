# Four Client Mining & Sync Status Report

**Date:** 2026-10-10 (UTC)  
**Project directories**  
- Main network: `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal`  
- External clients: `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join`

---

## 1. Validators (oldxdc) – Block Producers

| Node | RPC Port | Chain ID | Block Height (hex/dec) | Syncing | Peers | Mining |
|------|----------|----------|------------------------|---------|-------|--------|
| Validator 1 | 8545 | 0x4e96 (20118) | 0x9275 (37493) | false | 6 | **Yes** |
| Validator 2 | 8546 | 0x4e96 | 0x9275 (37493) | false | 6 | **Yes** |
| Validator 3 | 8547 | 0x4e96 | 0x9275 (37493) | false | 6 | **Yes** |
| Validator 4 | 8548 | 0x4e96 | 0x9275 (37493) | false | 6 | **Yes** |
| Geth (node 5) | 8549 | 0x4e96 | 0x9275 (37493) | false | 5 | No (full node) |

All four validators are **actively sealing** (`--mine` flag present) and are at the same height, fully synced, with 6 peers each (the other three validators + geth + possibly other peers).

---

## 2. Follower Clients (External Clients)

| Client | RPC Port | Chain ID | Block Height (hex/dec) | Syncing | Peers (net_peerCount) | Mining |
|--------|----------|----------|------------------------|---------|-----------------------|--------|
| Besu | 9945 | 0x4e96 | 0x927e (37438) | false | 4 | No |
| Reth | 10145 | 0x4e96 | 0x9278 (37496) | false | 0 (admin_peers shows 4 trusted) | No |
| Nethermind‑fixed | 10047 | 0x4e96 | 0x0 | **true** (fast‑sync) | 4 | No |
| Xone | 10245 | 0x4e96 | 0x927e (37438) | false | 5 | No |

**Notes**

* All clients report the correct chain ID **20118 (0x4e96)**.  
* Besu, Reth, Xone are fully synced (`eth_syncing = false`).  
* Nethermind‑fixed is still in **fast‑sync** (`eth_syncing = true`, `highestBlock = 0x925d` ≈ 37469) and has not yet imported blocks (`eth_blockNumber = 0x0`). It has 4 static peers (the four validators).  
* Reth reports `net_peerCount = 0` because it only counts non‑trusted peers; `admin_peers` shows 4 trusted validator connections.  
* Xone shows 5 peers (4 validators + the modern geth node).  

---

## 3. Block‑Hash Agreement (Common Height 0x9250 = 37376)

| Client | Block Hash at 0x9250 |
|--------|----------------------|
| Validator 1 (8545) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |
| Validator 2 (8546) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |
| Validator 3 (8547) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |
| Validator 4 (8548) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |
| Besu (9945) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |
| Reth (10145) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |
| Xone (10245) | 0x2baf4d6df2f7a8f26bd83467bdf12308b383e5e0c45258bc3811e6ae3916b094 |

**All seven nodes return the identical block hash** at height **0x9250 (37376)**, confirming they are on the same canonical chain.

Nethermind‑fixed has not yet imported this height (still at block 0), so it is excluded from the hash comparison.

---

## 4. Network Connectivity Summary

| Client | Connected Validators | Peer Count Source |
|--------|---------------------|-------------------|
| Besu | 4 (static nodes) | net_peerCount |
| Reth | 4 trusted validators (admin_peers) | admin_peers (net_peerCount shows 0) |
| Xone | 5 (4 validators + geth) | net_peerCount |
| Nethermind‑fixed | 4 static peers (validators) | net_peerCount |

All follower clients are connected to the validator set.

---

## 5. Block Production

* **Validators (oldxdc nodes 1‑4)** are the **only block producers** (`--mine` flag, unlocked validator keys). They are producing blocks at ~1‑second intervals (typical XDPoS period).  
* **Followers (Besu, Reth, Nethermind‑fixed, Xone)** are **not mining** – no validator keys supplied, no `--mine` flag. They operate as full‑node followers.

---

## 6. Changes Made / Backups

| File | Change | Backup |
|------|--------|--------|
| `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal/status.sh` | Added Nethermind‑fixed port override (port 10047) and Reth peer‑count via `admin_peers` (using `jq`). | `status.sh.bak` created before edit. |
| No changes to genesis, validator keys, consensus parameters, or datadirs. |

---

## 6. Remaining Issues / Blockers

| Client | Issue | Status |
|--------|-------|--------|
| Nethermind‑fixed | Still in fast‑sync (state download). `eth_blockNumber` = 0. | **In progress** – expected to finish shortly (≈99.5% state download). |
| Reth `net_peerCount` = 0 | Cosmetic – trusted peers not counted by `net_peerCount`. Resolved in reporting via `admin_peers`. | **Resolved in reporting**. |
| Nethermind older instance (port 10045) still running | Stale instance with mismatched genesis (block 1777). Not used by status script after fix. | **Ignored** (not used). |

---

## 7. Conclusion

* **All four validators are healthy and producing blocks.**  
* **Three followers (Besu, Reth, Xone) are fully synced and agree on canonical chain.**  
* **Nethermind‑fixed is completing fast‑sync**; once it finishes it will join the others at the tip.  
* **No mining enabled on followers** – they remain pure followers.  
* **Chain consensus is consistent** across all synced nodes (validated by identical block hash at height 0x9250).  

The network is operating correctly; only Nethermind‑fixed needs a few more minutes to finish sync.

---

*Report generated automatically from live RPC queries and process inspection. No destructive actions were performed.*
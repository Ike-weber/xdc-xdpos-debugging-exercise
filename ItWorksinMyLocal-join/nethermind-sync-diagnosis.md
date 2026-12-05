# Nethermind Fixed Instance – Sync Diagnosis

**Project:** `/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join`  
**Instance:** Nethermind “fixed” on RPC 10047 (P2P 31815) – datadir `nodes/nethermind-sync-fixed`  
**Reference genesis hash:** `0xfb15307c1cfcda664e11fd2cb2ae3cb3b461d7fd2ea95e100e249ae57402d622`  
**Date of analysis:** 2026‑10‑09 (UTC)

---

## 1. Current RPC State (sampled 2026‑10‑09 16:30 UTC)

| RPC method | Result |
|------------|--------|
| `eth_chainId` | `0x4e96` (20118) – correct |
| `eth_blockNumber` | `0x0` |
| `eth_syncing` | `{ "startingBlock":"0x0", "currentBlock":"0x0", "highestBlock":"0x7002" }` |
| `net_peerCount` | `0x4` |
| `admin_peers` | 4 static peers (the four reference validators) |

*`highestBlock` = `0x7002` = **28 674** decimal, which matches the tip of the reference validators (≈ 28 694).*

---

## 2. Log Evidence (tail of `nethermind_fixed.log`)

The log shows a continuous stream of **“Discovered new block N … sent by [Peer|eth100| …]”** from block **28 647** up to **28 694** and periodic lines:

```
Changing sync FastSync, StateNodes to StateNodes at pivot: 0
...
Downloaded 28,659 / 28,691 (99.89 %) ...
```

Key observations:

* The node has **4 static peers** (the four reference validators) – confirmed by `admin_peers`.
* It is **actively downloading headers** (FastSync) and then **state nodes** (StateNodes phase).
* The **`highestBlock`** reported by `eth_syncing` (`0x7002` = 28 674) matches the latest block numbers seen in the logs (≈ 28 694).  
* No error messages about genesis mismatch, peer rejection, or database corruption appear after the initial start‑up.

---

## 3. Why `eth_blockNumber` Returns `0x0`

During **FastSync** Nethermind first downloads the entire header chain (up to `highestBlock`) and then downloads the associated state trie.  
Only **after the state download finishes** does Nethermind start **importing the blocks into its canonical chain database**. Until the first block is imported, the canonical head remains at genesis, so `eth_blockNumber` correctly reports **0**.

The log shows the node is in the **StateNodes phase** (downloading state) and is at **99.89 %** of the required state entries. The “Downloaded … 99.89 %” lines confirm it is **almost finished** with the state download.

Therefore **`eth_blockNumber == 0` is expected** while FastSync/StateNodes is still in progress. It is **not an error**, nor does it indicate a stuck node.

---

## 3.1. Fast‑Sync Progress Summary (from logs)

| Metric | Value |
|--------|-------|
| Highest block known (`highestBlock`) | 0x7002 (28 674) |
| Blocks discovered in logs | up to **28 694** |
| FastSync download progress | **99.89 %** (state nodes) |
| Peer count | 4 static peers (the four validators) |
| Errors in log | **None** after start‑up |

The sync is **progressing normally** and is **near completion**.

---

## 4. Root Cause Assessment

**Root cause:** The RPC method `eth_blockNumber` returns `0` because the node is still in the **FastSync → StateNodes** phase and has not yet committed any block to the canonical chain. This is **normal Nethermind behaviour** during fast sync.

No configuration, genesis, peer, or database issue is present. The chainspec was regenerated from the canonical genesis, the node has four healthy static peers, and the sync pipeline is advancing.

---

## 5. Recommended Next Step (safe, non‑destructive)

**Wait for FastSync to finish.**  
Monitor the same RPC endpoints (`eth_syncing`, `eth_blockNumber`) at 15‑second intervals. When `eth_syncing` becomes `false` and `eth_blockNumber` advances past `0x0`, the node will be fully synchronized and will report block hashes that match the reference validators.

No restart, config change, or data‑directory manipulation is required.

---

## 5. Suggested Monitoring Command (run in a separate terminal)

```bash
watch -n 15 'curl -s -X POST -H "Content-Type: application/json" \
  -d '"'"'{"jsonrpc":"2.0","method":"eth_syncing","params":[],"id":1}'"'"' http://127.0.0.1:10047 | jq .result && \
curl -s -X POST -H "Content-Type: application/json" \
  -d '"'"'{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'"'"' http://127.0.0.1:10047 | jq .result'
```

When `eth_syncing` → `false` and `eth_blockNumber` > `0x0`, the node is fully synced.

---

## 6. Conclusion

* The fixed Nethermind instance **is not broken**; it is **actively fast‑syncing** and is **≈ 99.9 %** through the state‑download phase.  
* `eth_blockNumber == 0` is **expected** during this phase.  
* No further action is required other than **waiting for the sync to complete**.  

All safety constraints respected: no process stopped, no config altered, original Nethermind (port 10045) left untouched.
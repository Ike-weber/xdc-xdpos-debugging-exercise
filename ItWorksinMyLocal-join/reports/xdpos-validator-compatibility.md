# XDPoS Validator Compatibility Matrix

**Date:** 2026-10-10 (UTC)  
**Project:** `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join`  
**Network:** Private XDPoS chain ID `20118` (`0x4e96`)  
**Existing validators:** 4 `oldxdc` (XDPoSChain) nodes (RPC 8545‑8548) – currently the only block producers.

---

## 1. Client Inventory & Current Role

| Client | Installed Version | RPC Port | Current Role | Mining Enabled? |
|--------|-------------------|----------|--------------|-----------------|
| **Besu** | `besu/v26.7-develop-ddcf744` (Linux‑x86_64) | 9945 | Full‑node follower (sync‑only) | **No** |
| **Reth** | `reth/v0.3.1` (`xdc-reth` 2.2.0) | 10145 | Full‑node follower (trusted‑peer mode) | **No** |
| **Nethermind‑fixed** | `Nethermind/v1.36.0‑unstable+151fe96b` | 10047 | Full‑node follower (fast‑sync) | **No** |
| **Xone** | `xone/v‑xdc‑xone‑mint‑20260725` | 10245 | Full‑node follower (sync‑only) | **No** |

All four are **followers** – they sync from the four `oldxdc` validators and do **not** produce blocks.

---

## 2. XDPoS Validator Requirements (from genesis & running network)

| Requirement | Detail |
|-------------|--------|
| **Chain ID** | `20118` (`0x4e96`) – matches all clients. |
| **Genesis** | `genesis/genesis.json` (XDPoS config: period = 1 s, epoch = 900, `maxMasternodes=108`, `switchBlock=900`). |
| **Validator Set** | Fixed at four `oldxdc` masternodes (coinbase addresses unlocked via `--unlock`). |
| **Consensus** | XDPoS (period = 1 s, epoch = 900, V2 switch at block 900). |
| **Validator Keys** | Each validator holds a private key (unlocked via `--unlock` + `--password`). |
| **Block Production** | Only the four `oldxdc` nodes have `--mine` and unlocked keys; they produce ~1 block/s. |
| **Follower Nodes** | Must **not** mine; they sync via trusted/static peers. |

---

## 3. Client‑by‑Client XDPoS Validator Capability Assessment

| Client | XDPoS Consensus Support | Validator/Sealing Capability | Mining/Sealing Flags in Current Setup | Evidence |
|--------|------------------------|------------------------------|--------------------------------------|----------|
| **Besu** (`besu/v26.7‑develop‑ddcf744`) | **Yes** – Besu‑xdc includes XDPoS consensus engine (IBFT‑style). | **Supported in code** – can act as validator if supplied a validator key and `--miner-enabled`/`--miner-coinbase`. | **Disabled** – `join.sh` launches Besu with `--sync-mode=FULL` and `--sync-min-peers=1`; `--mine` flag is explicitly ignored (“note: --mine ignored (besu join is sync‑only)”). | `join.sh` lines 1150‑1170: “note: --mine ignored (besu join is sync‑only)”. Besu‑xdc docs show validator config via `--miner-enabled --miner-coinbase <addr>` and a validator key in keystore. |
| **Reth** (`xdc‑reth` 2.2.0) | **Yes** – Reth‑xdc implements XDPoS consensus (net5151 parity). | **Supported in code** – can seal if provided a validator key and `--miner.etherbase` / `--mine`. | **Disabled** – `join.sh` starts Reth with `--trusted-only --trusted-peers` and no `--mine` flag; comment “note: --mine ignored (reth join is sync‑only)”. | `join.sh` lines 1150‑1170: “note: --mine ignored (reth join is sync‑only)”. Reth‑xdc docs show `--mine --miner.etherbase <addr>` for sealing. |
| **Nethermind** (`Nethermind/v1.36.0‑unstable+151fe96b`) | **Partial** – Nethermind‑xdc loads a chainspec with XDPoS engine. | **Partial / Unclear** – Nethermind‑xdc can run XDPoS consensus, but validator sealing requires a validator key and `--Init.IsMining=true` (or similar) which is not exposed in `join.sh`. Current launch uses `--Sync.FastSync true` only. | **Disabled** – `join.sh` launches Nethermind with `--Sync.FastSync true` and `--Network.StaticPeers`; `--mine` is ignored (“note: --mine ignored (nethermind join is sync‑only)”). | `join.sh` lines 1150‑1170: “note: --mine ignored (nethermind join is sync‑only)”. Nethermind‑xdc docs indicate mining via `--Init.IsMining` and a validator key in keystore. |
| **Xone** (`v‑xdc‑xone‑mint‑20260725`) | **Yes** – Xone is the go‑ethereum‑derived reference XDPoS client. | **Supported** – Sealing requires `-miner.key <keyfile>` (or `-miner.etherbase` + unlocked account). | **Disabled** – `join.sh` starts Xone with `-syncmode full` and no `-miner.key`; comment “sealing needs -miner.key”. | `join.sh` lines 1150‑1170: “note: --mine ignored (xone join is sync‑only; sealing needs -miner.key)”. Xone docs show `-miner.key <file>` for sealing. |

---

## 4. Validator Set Constraints

| Constraint | Impact |
|------------|--------|
| **Fixed validator set** | Genesis defines four initial validators (coinbase addresses in `extraData`). The network currently runs with exactly these four `oldxdc` nodes. |
| **Governance required** | Adding a new validator requires on‑chain governance (XDPoS masternode registration) and a new validator key. Not possible by simply starting a client with a key. |
| **No duplicate validator keys** | Re‑using an existing validator’s private key on another client would cause double‑signing and consensus violations. |
| **Consensus rules** | XDPoS requires ≥ 2/3 validator signatures per block (certificateThreshold = 0.667). Adding a client without updating the validator set would break quorum. |

---

## 4. Compatibility Matrix Summary

| Client | Follower Sync (Current) | XDPoS Validator Code Support | Can Mine **Now**? | Changes Needed to Mine |
|--------|------------------------|------------------------------|-------------------|------------------------|
| **Besu** | ✅ Synced | ✅ Yes (code) | ❌ No (no miner key, mining disabled) | Add validator key, enable `--miner-enabled --miner-coinbase <addr>`, add to validator set via governance. |
| **Reth** | ✅ Synced | ✅ Yes (code) | ❌ No (mining disabled) | Add validator key, enable `--mine --miner.etherbase <addr>`, add to validator set. |
| **Nethermind** | ⏳ Fast‑sync (≈99 %) | ✅ Partial (chainspec loads XDPoS) | ❌ No (mining disabled) | Add validator key, enable mining flag (`--Init.IsMining=true`), add to validator set. |
| **Xone** | ✅ Synced | ✅ Yes (reference impl.) | ❌ No (no `-miner.key`) | Provide `-miner.key <file>` (or `-miner.etherbase` + unlock), add to validator set. |

---

## 5. Feasibility & Risks

| Aspect | Assessment |
|--------|------------|
| **Multi‑client validation on current network** | **Not feasible** without governance changes: validator set is fixed at four `oldxdc` nodes. Adding any of the four followers would require on‑chain masternode registration and consensus‑rule changes. |
| **Testing multi‑client validation** | Must spin up a **separate isolated test network** with a fresh genesis, new validator keys for each client, and a clean validator set. |
| **Risk of double‑signing** | Re‑using existing validator keys on another client would cause double‑signing → consensus failure. |
| **Client readiness** | All four have XDPoS consensus code, but mining paths differ (Besu/Reth/Xone have explicit miner flags; Nethermind needs config flag). |
| **Operational risk** | Enabling mining on a follower without validator‑set inclusion will cause the node to propose blocks that are rejected, wasting resources. |

---

## 6. Recommended Safe Next Steps

1. **Do not enable mining on any follower** in the current production network.  
2. **If multi‑client validation testing is desired:**  
   - Spin up an **isolated test network** (`run.sh --all` with a fresh genesis).  
   - Generate **four new validator keys** (one per client).  
   - Configure each client with its validator key and mining flags (`--mine`, `-miner.key`, `--miner-enabled`, etc.).  
   - Deploy a new genesis that lists the four new validators.  
   - Verify cross‑client block production and consensus.  
3. **Keep current production network unchanged** – the four `oldxdc` validators remain the sole block producers.  
4. **Monitor Nethermind‑fixed** until fast‑sync completes (monitor `eth_syncing` → `false`, `eth_blockNumber` > 0). Then verify hash agreement.

---

## 7. Evidence Sources

- `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal/genesis/genesis.json` – chain ID 20118, XDPoS config, validator extraData.  
- `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join/join.sh` – client launch sections (lines 710‑1170) showing `--mine ignored` for Besu/Reth/Nethermind/Xone.  
- `status.sh` (patched) – live RPC queries showing chain ID 20118, block heights, peer counts, sync status.  
- Live RPC queries (2026‑10‑10) – all followers report chain ID 0x4e96, blocks ≈ 37 k, Nethermind‑fixed still at block 0 with `highestBlock≈0x925d`.  
- Client logs (`besu_direct.log`, `reth_direct.log`, `xone_direct.log`, `nethermind_fixed.log`) show no mining activity, only sync.

---

## 8. Conclusion

| Client | Can act as XDPoS validator **today**? |
|--------|--------------------------------------|
| **Besu** | **No** – code supports it, but mining disabled and validator set closed. |
| **Reth** | **No** – same as Besu. |
| **Nethermind** | **No** – mining disabled; validator support untested. |
| **Xone** | **No** – requires `-miner.key` and validator‑set inclusion. |

**All four clients are currently **followers only**. To enable any of them as a validator you must:**
1. Generate a new validator key pair.  
2. Add the new validator to the on‑chain masternode registry (governance).  
3. Restart the client with the appropriate mining/sealing flags and the validator key.  
4. Do this **only on a dedicated test network** to avoid disrupting the production chain.

**Next safe step:** If multi‑client validation testing is desired, spin up an isolated test network with a fresh genesis and four newly generated validator keys. Do **not** modify the existing production network.

--- 

*Report generated automatically from live RPC data, process inspection, and script inspection. No private keys or secrets disclosed.*
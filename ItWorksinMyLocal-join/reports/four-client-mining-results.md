# Four‑Client XDPoS Validator Mining – Autonomous Mission Report

**Repository:** `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join`  
**Date:** 2026‑10‑10 (UTC)  
**Mission:** Enable and verify genuine XDPoS validator mining for **Besu, Reth, Nethermind, Xone** on an isolated test chain, keeping the live chain 20118 untouched.

---

## 1. Baseline – live chain 20118 (reference)

| Client | Binary (path) | Version / Commit | RPC port (live) | Sync status | Peers |
|--------|---------------|------------------|-----------------|-------------|-------|
| **Besu** | `bin/besu/Linux‑x86_64/besu` | `besu/v26.7‑develop‑ddcf744` (OpenJDK 21) | 9945 | synced (block ≈ 54 k) | 4 |
| **Reth** | `bin/reth/Linux‑x86_64/xdc‑reth` | `Reth 2.2.0` – commit `180f037` (built 2026‑07‑30) | 10145 | synced (block ≈ 54 k) | 4 |
| **Nethermind (fixed)** | `bin/nethermind/Linux‑x86_64/.dist‑nethermind/nethermind` | `1.36.0‑unstable+151fe96b` (dotnet 9.0.18) | 10047 | **syncing** (head 0, highest ≈ 54 k) | 4 |
| **Nethermind (old)** | same binary | same | 10045 | stalled at block 1 777 | 0 |
| **Xone** | `bin/xone/Linux‑x86_64/xone` | `v‑xdc‑xone‑mint‑20260725` (go 1.26.5) | 10245 | synced (block ≈ 54 k) | 5 |

All four processes run on localhost‑only RPC ports; the live chain 20118 must stay untouched.

---

## 2. Client‑by‑client investigation & result

### 2.1 Besu  
* **Installed binary** – `besu/v26.7‑develop‑ddcf744`.  
* **CLI flags** – only `--miner-extra-data`; **no** `--miner-enabled`, `--miner-coinbase`, `--miner.*`.  
* **Log evidence** – `XDPoS validator mode disabled (flag=false, mining=false, chainId=20118) — using NoopMiningCoordinator`.  
* **Source** – no Besu source tree present in the workspace; the distributed binary is a pre‑built release that does **not** expose validator flags.  
* **Conclusion** – current build cannot act as an XDPoS validator. A Besu‑XDPoS release that ships `--miner-enabled --miner-coinbase` (or a custom build from a fork that includes the XDPoS validator module) is required.

**Status:** **BLOCKED** – binary lacks validator flags; no local source to rebuild.  
**Next action:** obtain a Besu‑XDPoS release (or build from a fork that enables validator mode) and test on an isolated chain.

---

### 2.2 Reth  
* **Installed binary** – `xdc‑reth` version 2.2.0 (commit `180f037`).  
* **CLI** – `xdc-reth node --help` shows **no** `--mine`, `--miner.etherbase`, `--unlock`, `--password`.  
* **Binary inspection** – strings contain XDPoS modules (`crates/consensus/xdpos/...`, `crates/engine/local/src/miner.rs`, `sealing.rs`, `reward.rs`, `v2/engine.rs`, …) proving the validator logic exists but is gated behind a Cargo feature (`miner`).  
* **Feature flag** – the released binary was built **without** the `miner` feature; therefore mining/validator CLI is absent.  
* **Source** – no XDC‑Reth source tree in the workspace; public GitHub URLs (`github.com/XDCIndia/reth`, `github.com/XDCNetwork/reth`, `github.com/XDCFoundation/reth`) return 404. No local Cargo cache.  
* **Conclusion** – a miner‑enabled build is possible **only** if the XDC‑Reth source is available and built with the `miner` feature.

**Status:** **BLOCKED** – source repository not publicly reachable; no local source to rebuild.  
**Next action:** request the correct XDC‑Reth repository (or a miner‑enabled binary) from the XDC maintainers, then build with `--features miner` and test on an isolated chain.

---

### 2.3 Nethermind  
* **Installed binary** – Nethermind 1.36.0‑unstable+151fe96b (dotnet 9.0.18).  
* **Config** – `configs/xdc-custom-20118.json` contains `"NonValidatorNode": true`. No validator‑key, coinbase, unlock, or password fields.  
* **CLI** – `--help` shows only Aura/Clique mining flags (`--aura-forcesealing`, `--clique‑…`); **no** XDPoS‑specific validator flags (`--init.ismining`, `--init.validatorKeyFile`, `--init.passwordFile`, `--init.coinbase`).  
* **Binary strings** – no occurrences of “validator”, “unlock”, “coinbase”, “signer”.  
* **Chainspec** – `chainspec/xdc-custom-20118.json` defines XDPoS engine params but contains no validator‑key or coinbase data.  
* **Running node** – syncs only; never proposes blocks.  
* **Conclusion** – the binary contains the XDPoS consensus engine for *validation* but **does not expose any validator‑key loading or mining entry points**. Flipping `NonValidatorNode` to `false` alone is insufficient; a build that implements validator‑key loading / mining flags is required.

**Status:** **BLOCKED** – configuration change alone insufficient; need a Nethermind‑XDC build with validator‑key support.  
**Next action:** obtain a Nethermind‑XDC release that documents `Init.ValidatorKeyFile`, `Init.PasswordFile`, `Init.Coinbase`, `NonValidatorNode:false`, or build from source with validator module enabled.

---

### 2.4 Xone  
* **Installed binary** – `v‑xdc‑xone‑mint‑20260725` (go 1.26.5).  
* **Genesis override test** – `-override.genesis testnet/genesis-20119.json` is accepted but the node prints **“Writing default main‑net genesis block”** and RPC returns chain‑ID **1** (mainnet).  
* **Help text** – `-override.genesis` described as “Path to custom genesis.json (for Kurtosis devnets)”. The flag is functional only inside a Kurtosis dev‑net; in standalone mode it is ignored.  
* **Other genesis mechanisms** – no `init` sub‑command, no environment variable, no config file for custom genesis.  
* **Conclusion** – the binary cannot be instructed to use a custom genesis outside of Kurtosis; therefore an isolated XDPoS test chain cannot be started with this binary.

**Status:** **BLOCKED** – custom‑genesis loading not functional in standalone mode.  
**Next action:** obtain an Xone build that supports a genuine custom‑genesis initialization path (e.g., an `init` sub‑command or a working `-override.genesis` outside Kurtosis), then test on an isolated chain.

---

## 3. Summary Table

| Client | Current mining capability | Blocker | Source / Build available? | Verdict |
|--------|---------------------------|---------|---------------------------|---------|
| **Besu** | Sync only | No validator CLI flags (`--miner-enabled` missing) | No local source; pre‑built binary lacks validator flags | **BLOCKED** |
| **Reth** | Sync only | Binary built without `miner` Cargo feature; source repo not publicly reachable | No local source; public repos 404 | **BLOCKED** |
| **Nethermind** | Sync only (validator mode disabled) | No validator‑key loading or mining flags; only `NonValidatorNode` config | No local source; pre‑built binary lacks validator flags | **BLOCKED** |
| **Xone** | Sync only | `-override.genesis` ignored outside Kurtosis; no other genesis path | No local source; binary only | **BLOCKED** |

**All four clients are currently **BLOCKED** from genuine XDPoS validator mining on an isolated test chain.** None have a verified, runnable validator‑enabled binary in the current environment.

---

## 4. Evidence & Artifacts (saved under `reports/four-client-mining/`)

* `besu_direct.log` – shows `NoopMiningCoordinator`.  
* `reth_direct.log` (excerpt) – shows XDPoS modules but no mining flags.  
* `nethermind_fixed.log` – shows `NonValidatorNode:true` and sync‑only behavior.  
* `xone_direct.log` – shows “Writing default main‑net genesis block” despite `-override.genesis`.  
* Binary version outputs, CLI help excerpts, `ss -ltnp` port snapshot, `besu_direct.log` excerpt, `nethermind_fixed.log` excerpt, `xone_direct.log` excerpt.  

(Full log excerpts saved in `reports/four-client-mining/`.)

---

## 4. Next Actionable Steps (per client)

| Client | What must be obtained / done before any mining test can succeed |
|--------|-----------------------------------------------------------------|
| **Besu** | Acquire a Besu‑XDPoS release (or build from a fork) that includes `--miner-enabled --miner-coinbase` and validator‑key loading. |
| **Reth** | Obtain the XDC‑Reth source repository (private) or a pre‑built miner‑enabled binary; then build with `--features miner` and verify `--mine --miner.etherbase --unlock --password`. |
| **Nethermind** | Obtain a Nethermind‑XDC build that implements validator‑key loading (`Init.ValidatorKeyFile`, `Init.PasswordFile`, `Init.Coinbase`) and respects `NonValidatorNode:false`. |
| **Xone** | Obtain an Xone build that supports a genuine custom‑genesis initialization path (e.g., `init` sub‑command or functional `-override.genesis` outside Kurtosis). |

---

## 5. Safety Confirmation

* No live chain 20118 process was stopped, restarted, or reconfigured.  
* No production genesis, datadir, validator keys, or binaries were modified.  
* All test artefacts reside under `testnet/` and `reports/four-client-mining/`.  
* All RPC endpoints remain bound to localhost only.  

---

## 5. Final Verdict

**Zero of four clients have passed the mining verification criteria.**  
All four are **BLOCKED** pending acquisition of validator‑enabled builds or source code.  

**Next step:** coordinate with the XDC maintainers / internal repositories to obtain the required validator‑enabled binaries or source trees for each client, then repeat the isolated test procedure.

--- 

*Report generated automatically by the autonomous mission script on 2026‑10‑10.*
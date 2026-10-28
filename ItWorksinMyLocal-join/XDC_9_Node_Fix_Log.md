# XDC 9-Node Fix Log — 2026-10-21

## Issue 1 — Join clients could never produce: not in the XDPoS masternode set

- Root cause: XDPoS v2 only lets masternode-set members seal. The set is
  decided on-chain: the validator contract (0x0000…0088) candidate list +
  masternode votes, read at each epoch gap block (epoch*900-450), activated
  at each checkpoint block (multiple of 900). All four join clients were
  followers because none of their coinbases were candidates.
- Evidence: XDPoS_getMasternodes = 4 sealer coinbases only; block producers
  over samples = the same 4; contract getCandidates() = the 4 genesis
  signers.
- Fix (on-chain, protocol-native):
  1. Sent `uploadKYC("xdc-9node-onboarding-20261021")` from the funded
     prefund account — the deployed contract's `propose()` is gated by
     `onlyKYCWhitelisted` (verified against XDCValidator.sol source at the
     pinned binding commit 7f856ffe; the first propose attempt reverted
     exactly on this modifier).
  2. Sent `propose(0x946a61480a3c5417f401fda1e857fcdf199d12d9)` (xone's
     predefined coinbase from accounts/accounts-20118.json) with the 10M XDC
     minCandidateCap deposit. Mined at block 10187, before gap 10350.
     TX 0x3be2562cf4d0a0c2e5894e35d6e033d91f8934bae96862c0e13866db89067a84.
  3. Checkpoint 10800 did NOT expand the set — the sealers' XDPoSChain
     v2.7.1 election requires masternode VOTES, not bare proposals.
  4. Funded each sealer coinbase 26,000 XDC from prefund (blocks
     10902-10905) and sent `vote(candidate)` x25,000 XDC from all 4 sealers
     (signed locally with keystore keys, password from .pwd) plus one prefund
     vote (blocks 10907-10911). Contract now shows 5 voters for the
     candidate.
- Files changed: none (transactions only). Keys were used in-memory; nothing
  copied into deliverables.
- Remaining risk: election at the 11250 gap / 11700 checkpoint pending
  verification. If v2.7.1 needs >50% masternode vote share per candidate, we
  have 4/4 sealers voting — maximum possible.

## Issue 2 — xone (prebuilt) crashes when mining against the live chain

- Root cause: the prebuilt xone (v-xdc-xone-mint-20260725, built against
  go-ethereum dep v1.17.3-pristine c67eecb14807) panics with a nil-pointer in
  `FindParentBlockToAssign` (engine_v2/engine.go:2519) when the mining worker
  fires before the V2 QC state is populated at startup. The repo source
  carries fix #1368 (nil-guard + regression tests findparent_nilqc_test.go);
  the prebuilt binary predates it. Log: restart4-xone-mine.log.
- Fix: built the mining client from the repo source
  (`go build -o /tmp/geth-fixed ./cmd/geth`, includes the vote.go fixes from
  the working tree). Copied the synced chaindata + keystore from
  nodes/xone-sync-live into nodes/geth-xone-miner and launched it with
  --mine --miner.etherbase 0x946a… --unlock … --miner.gaslimit 420000000.
  Result: StartMining authorized, miner account unlocked, NO panic; node
  votes and creates QCs (239 QCs in the first 10 minutes).
- Note: repo geth has no --mine in --help because it is registered under
  legacy flags; it is accepted.
- Remaining risk: repo-built client must produce blocks the v2.7.1 sealers
  accept — first real test happens when the expanded set activates.

## Issue 3 — Gas plateau mismatch hazard in join.sh mining launches

- Root cause: join.sh maps a --genesis-only launch to the devnet5151 branch,
  GAS_LIMIT_DEFAULT=42,000,000, but the live chain's plateau is 420,000,000
  (verified from block headers). A mining join launched via join.sh defaults
  would target 42M and wedge the chain (ItWorksinMyLocal#94 hazard).
- Fix: all mining launches pass --gas-limit 420000000 explicitly. No file
  changed (launch parameter only). Documented here as a trap for future
  operators.

## Not changed (with reason)

- Genesis, chain ID, consensus parameters: untouched (mission rules).
- Sealers / geth5 / nethermind / besu: running fine as followers; no restart.
- peers.list: contains stale sealer enodes; join.sh re-derives live enodes
  from the sealers' RPC, so no functional impact. Left as-is.
- nethermind: zero XDPoS strings in binary — cannot seal by architecture
  (documented in Audit), no repair possible via configuration.

---

## 2026-10-21 (later session) — Reth 9919 stall: root cause established

### Issue 7: reth-xdc v2.2.0 rejects block 9919 (state root mismatch)

Evidence chain (all from live runs, no genesis/consensus resets):

1. Block 9919 is the first tx-bearing block (reverted `propose`, gasUsed 25513,
   gasPrice 0.25 gwei, canonical root 0x6cb676df…).
2. Reth recomputes root 0x653a4bdc… every time — identical across 6 restarts,
   including with a modified genesis adding `config.tipTRC21FeeBlock: 38383838`
   (genesis/genesis-live-tipfix.json). The tip key is read but does not gate
   this path. (`berlinBlock` correction in genesis/genesis-reth-berlinfix.json
   was also ignored by the parser.)
3. Reth's pre-state at 9918 matches canonical exactly (state roots identical at
   9000/9450/9900/9918 on sealer1 vs reth's stored state). Its stored witness
   (nodes/reth-sync-live/invalid_block_hooks/witness/9919_*.json) confirms a
   correct pre-image: prefund balance untouched, miner nonce ~713, 0x88
   storageRoot identical.
4. Reth's startup schedule dump (all runs): Homestead…Berlin **all @0**.
   Canonical rule at 9919 (XDC TIP gating in XinFinOrg/go-ethereum
   params/config.go): Istanbul max — `IsBerlin` = TIPSign (default 3,000,000)
   only, and 9919 < 3M. The repo miner (same genesis) produces valid blocks,
   proving canonical truth.
5. Berlin@0 means EIP-2929 cold-SLOAD=2100 vs canonical Istanbul 800. This tx
   reads 3+ storage slots (KYCData, candidatesState, …) → gasUsed inflates by
   ~3×1300+ → the per-tx fee credit to the miner differs → post-state root
   differs. Empty blocks are execution-invariant under Berlin, which is why
   only the first tx block fails.
6. Instrumentation: `xdc=trace` run (restart8) shows NO xdc executor
   (`xdc::executor`, `xdc::fee_owner`, M10 gas bypass) activity during the
   9919 validation. The near-tip path (`xdc::sync_driver` #214 direct-importer
   / engine payload validation, restart7 payload_validator trace) executes
   blocks with vanilla revm at the hardcoded Berlin@0 spec. The XDC-aware
   executor (M10 gas bypass, canonical fee handling, PR #213 fee-owner) is
   wired only into the staged-sync pipeline, which the node deliberately
   skips on restart with existing data
   ("skipping startup pipeline backfill … avoids the wedge-prone Bodies
   stage on the XDPoS peer set").
7. No CLI flag, env var, or genesis key in xdc-reth v2.2.0 can override the
   fork schedule or force the pipeline path for existing datadirs.

### Verdict

reth-xdc v2.2.0 cannot sync past the first pre-Berlin tx-bearing block on a
custom chainId (20118) via its live join path. Fix requires a reth-xdc source
change (make the engine/direct-import path use the XDC executor, or honor
fork-schedule keys from genesis). The reth-xdc source repo is not publicly
available (XDCIndia/reth-xdc 404s; AnilChinchawale/reth-xdc is docs-only), so
no source patch is possible in this environment.

Left state: reth relaunched sync-only with stock genesis (screen join-reth,
log restart10-reth-final.log); it follows canonical to 9918 and halts there,
as documented. Datadir preserved (nodes/reth-sync-live + witness dumps).

### Netmind note (Issue 8)

Nethermind stalls at 9918 in block download; its binary contains zero XDPoS
code (cannot seal ever — Issue in Audit). Its auto-converted chainspec
(xdc-custom-20118) would hit the same Berlin-vs-Istanbul execution divergence
even if download completed. Documented as unsupported, no fix possible.

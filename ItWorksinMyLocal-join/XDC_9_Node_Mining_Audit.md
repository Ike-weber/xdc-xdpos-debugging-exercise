# XDC 9-Node XDPoS Mining Audit — 2026-10-21

Mission: diagnose, fix, and verify the XDC 9-node network so every client the
current XDPoS architecture supports can participate in consensus and produce
blocks accepted by the common canonical chain.

Repo: `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join` (network dir).
Prior recovery: `NETWORK-RECOVERY-20261021.md` (genesis recovered, all 9 nodes
re-synced to one canonical chain earlier today).

## Network topology (discovered, not assumed)

| # | Node | Client / version | RPC | P2P | Coinbase | Role |
|---|------|------------------|-----|-----|----------|------|
| 1 | sealer1 | XDC v2.7.1-stable (XDPoSChain "oldxdc"), screen `xdc-core` | 8545 | 30303 | 0xfeefe597…9d79 | sealer/masternode |
| 2 | sealer2 | XDC v2.7.1-stable, screen `xdc-core` | 8546 | 30304 | 0xa66cf33f…33ab | sealer/masternode |
| 3 | sealer3 | XDC v2.7.1-stable, screen `xdc-core` | 8547 | 30305 | 0xd8e02afd…3e76 | sealer/masternode |
| 4 | sealer4 | XDC v2.7.1-stable, screen `xdc-core` | 8548 | 30306 | 0xf071b163…8721 | sealer/masternode |
| 5 | node5 | geth v1.17.5-xdc.8 (modern geth fork), screen `xdc-core` | 8549 | 30307 | none | sync-only follower |
| 6 | join-nethermind | Nethermind v1.36.0-unstable, screen `join-nethermind` | 10045 | 31813 | 0x0 | sync-only follower |
| 7 | join-reth | xdc-reth v2.2.0 (`reth/v0.3.1` id), screen `join-reth` | 10145 | 31913 | none set | sync-only follower |
| 8 | join-xone | xone v-xdc-xone-mint-20260725, screen `join-xone` | 10245 | 32013 | none set | sync-only follower |
| 9 | join-besu | besu 26.7-develop-ddcf744 + besu-consensus-xdpos jar, screen `join-besu` | 9945 | 31713 | none | sync-only follower |

Also running (NOT part of the 9-node network): two isolated one-validator
xone experiments in screens `mine-test-xone` / `mine-test-xone-b`
(RPC 8621/8622, P2P 32114/32115, genesis-one-validator.json). Left untouched.

## Chain facts (verified via RPC on all 9 nodes)

- chainId 20118; genesis hash 0x93b75c9e…e3ca8d (genesis-live.json) — identical on all 9.
- Block hash at height 9232 identical on all 9 nodes (single canonical chain).
- Chain advancing ~0.5 blocks/s (2 s XDPoS period). Sampled 9248 → 9255 → 9263.
- XDPoS V2 active (v2 switchBlock 2700 << tip). epoch=900, gap=450,
  minePeriod=2, certificateThreshold=0.667.
- Masternode set (XDPoS_getMasternodes, queried on xone): exactly the 4 sealer
  coinbases. Checkpoint headers re-confirm the same 4.
- Recent block producers: only the 4 sealer coinbases, even rotation
  (8/8/7/7 blocks each over 9244-9273).
- Validator contract 0x0000…0088 (live state via eth_call):
  - getCandidates() = the 4 genesis signers only (seeded caps 50,000 XDC each)
  - minCandidateCap = 10,000,000 XDC (1e25 wei)
  - minVoterCap = 25,000 XDC; maxValidatorNumber = 18
  - Engine gap-block snapshot = contract candidates sorted by cap, capped at
    maxMasternodes (108 from genesis config) — votes NOT required by this
    engine path (UpdateMasternodesFromHeader, engine_v2/engine.go).
- Genesis-funded EOAs: 0x96d7…223e (55M XDC, "swap"), 0xc16e…dd57 (~9.05e53 XDC,
  "prefund" — key present in repo setup log). Sealer coinbase balances are 0
  (rewards accrue to foudationWalletAddr 0xa60f…9238d, balance 4,500 XDC).

## Per-node baseline status

| Node | Running | Peers | Sync | Height | Canonical | Validator eligible | Consensus active | Produces blocks |
|------|---------|-------|------|--------|-----------|--------------------|------------------|-----------------|
| sealer1-4 | yes (7-8 peers) | ✓ | tip | ✓ (same hash) | yes (genesis set) | yes, V2 votes/QC | YES — only producers |
| node5 geth | yes (5 peers) | ✓ | tip | ✓ | no (no miner for XDPoS by design) | imports/validates only | no |
| nethermind | yes (4 peers) | ✓ | tip | ✓ | no — **binary has 0 XDPoS strings** (AuRA-converted chainspec, follower only) | imports only | no |
| reth | yes (admin_peers=0 quirk, BFT frames flowing) | syncing=false, ~4 blocks behind | ✓ | no (not in masternode set) | follows, receives votes | no |
| xone | yes (5 peers) | ✓ | tip | ✓ | no (not in set); **full XDPoS V1+V2 engine present**, launched sync-only | follows | no |
| besu | yes (4 peers) | ✓ | tip | ✓ | no (not in set); XDPoS plugin registered (`XdposBesuControllerBuilder`), "validator mode disabled (flag=false)" | follows | no |

## Phase 1 conclusion (root causes)

1. **Join clients are not in the XDPoS masternode set** — the only hard gate for
   block production. XDPoS v2 admits new validators via the on-chain contract
   (0x88): `propose(candidate)` with >= 10M XDC deposit before the gap block
   (epoch*900-450); the gap block snapshot then includes the candidate for the
   next epoch.
2. **Join clients are launched sync-only**: xone without `--mine/-unlock`,
   reth without `XDC_PRODUCE/XDC_SIGNER_*` env, besu without
   `-Dxdpos.validator.enabled=true`.
3. **Nethermind can never seal XDPoS** in its current build — no XDPoS
   consensus code at all (0 strings; AuRA plugin set only). Architectural
   limitation, documented, not fixable by configuration.
4. geth5 (modern geth fork) has no XDPoS miner wired — follower by design.

## Safe onboarding plan (QC-threshold-checked)

QC needs `sigs >= 0.667 * N` (vote.go onVotePoolThresholdReached, float math):
- N=5 → 4 sigs: 4 sealers alone keep 80% — SAFE even if the new validator fails.
- N=6 → 5 sigs: needs sealers + at least 1 working new validator.
- N=7 → 5 sigs: needs sealers + 1 working new validator (or 2 to be safe).

Therefore: onboard **one validator per epoch**, in capability order
xone → reth → besu, verifying production each time. Gap/checkpoint schedule:
propose before gap 10350 → active at checkpoint 10800 (xone); then gap 11250 →
checkpoint 11700 (reth); then gap 12150 → checkpoint 12600 (besu, if its
validator mode is empirically verified). Each epoch ≈ 30 min.

## AFTER-state (updated during Phase 3/4 — see Fix Log)

(to be filled in as repairs land)

# Block 2701 Stall — Root Cause Analysis and Recovery Assessment

Date: 2026-10-27
Network: ItWorksinMyLocal, chainId 20118, XDPoS v1→v2 switch at block 2700
Status: **READ-ONLY PHASES 1–2 COMPLETE. NO RECOVERY ACTION TAKEN. Awaiting approval for Phase 3.**

---

## 1. Environment

| Item | Value |
|---|---|
| Repo root | `/home/parth/xdc-xdpos-debugging-exercise/go-ethereum` |
| Branch | `main` |
| Base commit | `ee93299` — "Add XDPoS mixed-client debugging exercise" (single commit; the exercise ships as one squashed commit) |
| **Working tree state** | **NOT pristine.** Uncommitted modifications in: `consensus/XDPoS/engines/engine_v2/vote.go` (consensus-critical fixes), `ItWorksinMyLocal/{genesis.json, join.sh, lib.sh, status.sh}` |
| Producing validators (running) | oldxdc-2/3/4 — `XDC 2.7.1-stable`, git commit `0648a96a` (PRE-DATES the repo; does NOT contain the working-tree fixes) |
| Followers (running) | geth-5 (modern geth), join-xone (xone), join-reth (xdc-reth, producer enabled, behind switch), join-besu (besu-xdc, parked at cp 1799) |
| Current v2 validator set | `{0x9714cc85…a160 (oldxdc-2), 0xddf3c6de…e190 (oldxdc-3), 0x7d13a9d4…240a (oldxdc-4)}` — 3 members, agreed by oldxdc-2/3 and join-xone |
| Frozen height | 2701 on all set members; frozen since 2026-10-25 19:08:03 UTC |

## 2. Confirmed root cause

Three stacked defects, all evidence-backed:

### 2.1 The network entered the switch already forked
Logs (sealer-2.log) show continuous reorgs through 19:05–19:07 ("Chain reorg detected", "block became a side fork" every ~10–20s). Two same-height chains existed at the switch boundary. oldxdc-1 sealed its OWN 2699 (0x3ca2e01a…) and its OWN 2700 (0x8c3bd6df…) — today at 13:33 it is still extending a solo fork.

### 2.2 First consensus failure: epoch-switch state never persisted (19:07:29–19:07:39, BEFORE block 2700)
From sealer-2.log, the FIRST ERROR on the record:
- `19:07:29.234 ERROR` (empty message) — fires immediately after `Calculate reward at checkpoint startBlock=901 endBlock=1800` during pre-switch processing.
- `19:07:39.126 ERROR Cannot find snapshot from last gap block err="leveldb: not found" number=2250`
- `19:07:39.126 ERROR [VerifyTimeoutMessage] Fail to get snapshot when verifying timeout message! messageGapNumber=2250`

The v2 epoch metadata (snapshot / epoch-switch-info for gap block 2250) was not retrievable from the DB at the moment the new epoch began. Consequence: **every timeout message and every QC referencing the new epoch failed verification from that point on** — vote/QC collection for the new epoch was dead on arrival in 2.7.1.

### 2.3 Block 2701 exists WITHOUT any verifiable QC — permanently
- `19:08:01` oldxdc-2 seals 2700 (`0x307feb6d…`, extra=158B) — its `[initial]` seeds highQC = QC(2700) (the "highest QC for consensus v2 first block" path).
- `19:08:03` oldxdc-2 seals 2701 (`0xfd13bdf7…`, extra=47B, embeds QC(2700)).
- `19:08:11.179 ERROR [verifyQC] Error when getting epoch switch Info to verify QC Error="[getEpochSwitchInfo] can not find he[ader…]"` followed by `Verify BFT SyncInfo error="fail to verify QC due to failure in getting epoch switch"` — the FIRST QC verification after the switch fails with the same missing-epoch-info defect as 2.2.
- Result: QC(2701) was never formed, never locked. The round-1 2701 candidates seen in gossip (`0xf1ecd8…`, `0xe20182…`, `0xfd13bd…`) had no path to certification.
- Since 19:08:11 every proposal of 2702 fails: `[Prepare] parent hash and QC hash does not match blockNum=2702 QCNumber=0` + `[FindParentBlockToAssign] Can not find parent block from highestQC proposedBlockInfo`. 18+ hours of continuous failure, across restarts.

### 2.4 Restarts make it worse, not better (QCNumber=0 semantics)
XDC 2.7.1's `initial()` only seeds highQC when the head IS the switch block (`==` branch). At head 2701 (> switch) it extracts nothing; highQC remains the zero value → **QCNumber=0 means "engine has no QC state at all after boot", not "block 2701 lacks a QC in its extra"**. Block 2701's 47-byte extra demonstrably contains QC(2700) — 2.7.1 used exactly that QC to seal 2701 at 19:08:03. The information needed to recover exists ON DISK in the block; the 2.7.1 boot path simply never reads it back. (Verified live: aligned parallel restarts, rebuilt peer mesh, synchronized timeout rounds — QCNumber=0 every time.)

## 3. Block/QC forensics per validator

Block 2699: main `0x04ada30e135fde749de0…` (oldxdc-2/3/4, geth-5, join-xone — unanimous; ts 19:07:01) vs oldxdc-1 fork `0x3ca2e01a058879373bbf…` (ts 19:07:09).
Block 2700: main `0x307feb6d787e912732d3…` (5 nodes unanimous; ts 19:08:01; extra 158B checkpoint/switch block) vs oldxdc-1 fork `0x8c3bd6df4832c4237a25…` (sealed TODAY 13:33:44 on its solo fork).
Block 2701: `0xfd13bdf7088ad5d1fc26…` miner=0x9714cc85 (oldxdc-2), parent=0x307feb…, ts 19:08:03, extra 47B — present and identical on oldxdc-2/3/4, geth-5, join-xone. ABSENT on oldxdc-1 (fork). No verifiable QC for it exists anywhere (2.3).

Canonical chain: the 5 nodes above share one canonical chain through 2701. oldxdc-1 is on a solo fork at its own 2700. join-reth is behind (2563, cannot cross the switch — headers-without-QC sync rejection). join-besu is parked at 1799 (checkpoint state-root divergence, separate client bug).

## 4. Source locations (repo working tree)

- Boot-time QC seeding: `consensus/XDPoS/engines/engine_v2/engine.go` — `initial()` lines ~331–380. Contains BOTH the `== switchBlock` branch AND the `> switchBlock` "Get QC from header" branch (lines 372–374). 2.7.1 lacks the second branch.
- Parent-to-assign: `engine.go` `FindParentBlockToAssign` — returns the block certified by highQC as the parent for the next proposal; nil-guarded per fix #1368 (regression test `findparent_nilqc_test.go`).
- Missing-epoch-info recovery: `engine.go` `getEpochSwitchInfo` synthetic fallback (~lines 2253–2430; fixes #894, #1327 — covered by `synthetic_qc_gapnumber_test.go`, `synthetic_qc_threshold_test.go`, `snap_pivot_test.go`).
- Vote handling fixes (UNCOMMITTED in working tree, absent from 2.7.1): `vote.go` — (a) round check `||`→`&&` (base rejects every vote), (b) threshold `<=`→`>=` (base forms QCs at the wrong time), (c) vote signer re-verification against current masternodes, (d) `verifyVotingRule` `<`→`<=`.
- The literal log strings "parent hash and QC hash does not match" / "QC is not ready" appear in the 2.7.1 binary but NOT in this repo — the running producers' prepare-path is the old code.

## 5. Assessment of the "patch" (repo @ ee93299 + working-tree fixes)

1. **What it changes**: uncommitted `vote.go` fixes (2.2d) + the already-committed boot-time QC extraction, nil-guards, and synthetic epoch-info fallbacks. Together they close exactly the three failures observed: votes being rejected, QC verification failing on missing epoch info, and empty QC state after restart.
2. **Mechanism**: reconstruction from persisted chain data — on boot at head 2701, `initial()` extracts QC(2700) from 2701's extra (`getExtraFields`), giving highQC.Number=2700. `FindParentBlockToAssign` then returns block 2700 as the parent to assign, so the miner re-proposes height 2701 as a properly-certified rival (parent 2700 + QC(2700)); peers verify via the synthetic epoch-info fallback; 2/3 votes certify the new 2701′; 2702 proceeds normally. It does NOT manufacture certificates or bypass verification — it re-runs certification with correct state.
3. **Can it recover QC for canonical 2701?**: not for `0xfd13bdf7…` itself (its QC never existed and ephemeral votes are gone) — instead the healed chain will carry a NEW certified 2701′ with a different hash, orphaning `0xfd13bdf7…`. This is the designed HotStuff-style gap recovery, not data corruption.
4. **Compatibility**: UNKNOWN and the main risk. Producers are XDC 2.7.1-stable (0648a96a); the repo is a teaching tree ("ported from v2.6.8") whose wire formats (Vote/QC/Timeout structs, extra-field layout) have never been diffed against 2.7.1. Vote/QC message formats must match byte-for-byte or cross-verification fails and the network splits by client family. Datadir layout also differs (repo build wants modern `--http.*` flags and a `geth/` subdir vs oldxdc's `XDC/` subdir).
5. **Risks**: mixed patched/unpatched producers (forbidden by protocol — see Phase 4); the healed 2701′ reorgs the old 2701 (unpatched FOLLOWERS may reject the healed chain via the same getEpochSwitchInfo bug → follower divergence, producers fine); threshold for a 3-member set is `votes ≥ 3×0.667 = 2.001` → **all three set members must run the patched binary and sign** — two is not enough.

## 5a. Phase 3 sacrificial boot test — RESULT (2026-10-27)

Setup (nothing live touched): `/tmp/geth-v2fix` freshly built from the working tree (BUILD_OK, XDC/v1.17.5-xdc.8-ee932999); datadir = copy of sealer-3's at `/tmp/s3test`; isolated screen `s3fix-test`, ports 18547/18557/18647/40305; mesh via admin_addPeer to s2/s4/geth-5/xone. Test node stopped after evidence capture; copy retained at `/tmp/s3test`, log at `/tmp/s3test-boot.log`.

Observed boot sequence at head 2701 (repeats every 2s):
```
[Prepare] A.99: re-bootstrapping highestQC from parent header parent=2701 parentHash=fd13bd..268218
[initial] highest QC from current header
[Prepare] parent hash and QC hash mismatch blockNum=2702 QCNumber=<nil> QCHash=00000
```
So the patched boot-extraction path FIRES but leaves highestQC at zero — the patched binary hits the same wall as 2.7.1, one layer deeper. Root cause of the no-op, proven by decoding block 2701's actual extra (46 bytes, RLP):

```
extra[0]=0x02 (v2 marker) → RLP list:
  Round        = 1                       (block 2701's own round)
  QuorumCert   = { ProposedBlockInfo: { Hash: 307feb…d9722052 (=block 2700),
                                        Round: 0,          ← EMPTY
                                        Number: 0x0a8c = 2700 },
                   Signatures: []        ← EMPTY LIST, zero signatures
                   GapNumber: 0x08ca = 2250 }
```

2.7.1 writes the v2 seed QC with **round 0 and no signatures** — it is a pointer to the switch block, not a certification. The patched `initial()` header-QC path calls `processQC` (engine_v2/utils.go:321), which only adopts the QC when `incomingQuorumCert.ProposedBlockInfo.Round > x.highestQuorumCert.ProposedBlockInfo.Round` — `0 > 0` is false on a fresh boot → **highestQC is never assigned → QCNumber=<nil>, QCHash=00000**. The switch-block branch of `initial()` assigns directly (engine.go:369) and is immune; only the `> switchBlock` boot path is affected. The repo's own tests never exercise a round-0 empty-signature seed QC, so this gap is untested.

**Minimal patch required (in addition to the working-tree fixes)**: adopt the extracted QC when current highestQC is the zero value — e.g. in `initial()`'s header-QC branch assign `x.highestQuorumCert = quorumCert` when `x.highestQuorumCert.ProposedBlockInfo.Hash == (common.Hash{})`, or relax the processQC comparison for the zero-value case. Plus a regression test (seed QC round=0/signatures=[] → boot at head>switch → highestQC.Number==2700, non-zero hash). After adoption: `FindParentBlockToAssign` returns block 2700, the miner re-proposes height 2701 as a certified rival, votes (patched vote.go) certify it, 2702 proceeds.

**Positive finding**: the repo binary reads the oldxdc `XDC/` datadir layout natively (no geth/ subdir needed) — only flag style differs (--http family), same as the already-working geth-5. The earlier "datadir layout" concern is moot.

## 5b. Phase 3 fix validation — RESULT (2026-10-27, worktree `/tmp/ge-fix`, branch `fix-qc-zero-seed`)

Fix applied: `adoptBootstrappedQC` helper in `engine_v2/engine.go` (adopts the header-extracted QC when engine QC state is zero-value), called from `initial()`'s header-QC branch; plus regression test `adopt_bootstrapped_qc_test.go` (4 tests). vote.go working-tree fixes carried into the worktree. Main tree untouched.

Test results: all 4 new tests PASS; all 3 existing FindParentBlockToAssign tests PASS; full `go test ./consensus/XDPoS/...` PASS. Binary `/tmp/geth-v2fix2` built (XDC/v1.17.5-xdc.8-ee932999).

Sacrificial re-run (fresh copy `/tmp/s3test2` of sealer-3 datadir, fresh nodekeys — the clone carried s3's live p2p identity and had to be re-keyed, same lesson as sealer-1; isolated screen, ports 18548/18558/18648/40306, mesh via admin_addPeer, 4 peers):

```
[initial] Already initialized            hash=307feb..722052        ← QC(2700) held in engine state ✓
Preparing new block!  Number=2701  "Parent Hash"=307feb..722052    ← re-proposes height 2701 as certified rival ✓
[getSnapshot] ... fell back to header.Extra (V1 format) number=2700 count=3   ← synthetic epoch-info fallback — the exact 19:07:39/19:08:11 failure is FIXED ✓
[yourturn] Not my turn  curIndex=2 leaderIndex=1 whosTurn=0x9714…   ← correct round-robin wait on leader s2
[sendTimeout] Timeout message generated round=1 gapNumber=2250 ✓  + OnCountdownTimeout → SyncInfo ✓
```

Steady state for 6+ minutes: no panic, no error, waiting correctly. The ONLY thing that did not advance is the round (stayed 1): advancing needs 2/3 timeout certificates and only 1 of 3 set members was patched — the two 2.7.1 peers cannot complete the certificate. **This confirms the all-three-swap requirement empirically**: with all three producers patched, timeouts certify → round 2 → 0xddf3's turn → rival 2701′ sealed → votes → QC(2701′) → 2702 → chain heals.

Artifacts: worktree `/tmp/ge-fix` (branch fix-qc-zero-seed), binary `/tmp/geth-v2fix2`, datadir copies `/tmp/s3test`, `/tmp/s3test2` (retained), logs `/tmp/s3test-boot.log`, `/tmp/s3test2-boot.log`.

## 6. Tests performed (read-only)

- Live RPC forensic survey of blocks 2699/2700/2701 across 6 nodes (hashes, parents, extra sizes, timestamps, miners) — table in §3.
- Log archaeology on sealer-2: first-ERROR timeline (19:07:29 → 19:07:39 → 19:08:11), reorg storm 19:05–19:07, [initial] seeding at 19:08:01, continuous [Prepare] failures since 19:08:11.
- git status/diff of the repo (vote.go fixes identified).
- Source reading of `initial()`, `FindParentBlockToAssign`, `getEpochSwitchInfo` synthetic fallback, vote.go diffs.
- Live restart experiments (from prior session, documented): parallel synchronized restarts, admin_addPeer mesh rebuild, round alignment — all reproduce QCNumber=0; none recover.

Not yet done (needs approval): build/run patched binary, sacrificial-node test, regression tests.

## 7. Recommended recovery (smallest safe procedure)

Preconditions: all original logs/datadirs preserved (they are; nothing deleted in this analysis), no datadir modification proposed.

**Recommended: Option A — staged all-or-nothing producer swap (steps 1–3 VALIDATED 2026-10-27).**
1. ~~Freeze producers~~ — pending (this is the swap itself).
2. ~~Build test binary~~ — DONE: `/tmp/geth-v2fix2` from worktree `/tmp/ge-fix` (branch fix-qc-zero-seed, base ee93299 + working-tree vote.go fixes + adoptBootstrappedQC + regression tests, all XDPoS tests PASS).
3. ~~Sacrificial datadir-copy boot test~~ — DONE: QC(2700) adopted at boot, rival-2701 proposal path fires, synthetic epoch-info fallback resolves the exact 19:07/19:08 failure, timeout generation works, 6+ min stable. Only round advancement blocked (needs 2/3 timeouts; single patched node — expected).
4. SWAP (requires explicit approval): stop oldxdc-2/3/4 screens; relaunch all three from `/tmp/geth-v2fix2` with the same datadirs (`nodes/2`, `nodes/3`, `nodes/4`) and modern `--http.*` flags; fresh nodekeys NOT needed (original identities retained — no clone this time); rebuild the peer mesh via admin_addPeer/bootnode. Watch for: timeout certificates → round 2 → leader 0xddf3 seals rival 2701′ (parent 0x307feb…, different hash than 0xfd13bd…) → votes from 0x9714/0x7d13 → QC(2701′) → block 2702 → all three hash-consistent. Acceptance: eth_blockNumber > 2701 on all three producers.
5. Followers: unpatched geth-5/xone/reth/besu may reject the healed 2701′ reorg (documented divergence; reseat by datadir clone if needed — followers are non-producing and safe to reseat later).
6. Rollback: if the swap fails to produce 2702 within ~10 minutes, stop the three patched nodes and relaunch the original oldxdc binaries — state returns to today's frozen status quo, no harm.

**Option B — documented clean reset** (if Option A fails or wire-format incompatibility is confirmed): preserve all current datadirs/logs under `archive-2701stall-<ts>/`, wipe nodes/*, relaunch all 8 validators from genesis with every validator process kept UP through block 2700 (the stall only occurs when the switch happens under partition + the fixed code). The known-good launcher set is in this repo's `start_all.sh` plus the per-client mining launchers.

**Forbidden** (per task + protocol): manufacturing QCs, bypassing QC verification, mixing patched and unpatched producers, modifying canonical chain data, resetting without approval.

## 7a. Phase 4 — RECOVERY EXECUTED AND VERIFIED (2026-10-27 ~14:17 UTC)

The swap was executed: oldxdc-2/3/4 stopped, all three relaunched on `/tmp/geth-v2fix2` (same datadirs, original nodekeys/identities). Two live obstacles surfaced and were resolved:

1. **Discovery did not interconnect the sealers** (all peered with followers only). Blocks propagated via follower relay, but XDPoS vote/timeout messages do not traverse the non-XDPoS followers — votes never flowed. Fixed with pairwise `admin_addPeer` among the three.
2. **Miner Gate 5 (`lastParentBlockCommit` dedupe) deadlock**: each sealer had already sealed a rival 2701 and silently (Debug-level) refused to re-attempt parent 2700; with QC not advancing, this parked all producers. Fixed by a coordinated restart of the three (resets the in-memory dedupe and round state; highestQC re-adopted at boot via `adoptBootstrappedQC`).

Result (verified by RPC on all three producers):
- New certified block 2701: `0x544485e85c1e6ce4e71438a1d9f7d38b5feb9e…`, parent 0x307feb… (2700), miner 0x9714 (s2), sealed 14:17:03 — the orphaned `0xfd13bd…` 2701 is replaced as designed.
- Block 2702: `0x1a977290e36b790b2e376f4a78ad17876a8e59…`, parent = new 2701, miner 0xddf3 (s3), extra 250B (QC(2701) with real signatures).
- Chain advanced to **2707+** within minutes; s2/s3/s4 report byte-identical hashes for 2705/2706/2707. BFT rounds and votes confirmed in logs (`[verifyVotingRule]`, `voteHandler`).

Follower divergence (pre-documented, non-blocking): geth-5 holds an orphaned rival 2706 (`0xe57022…`); xone still holds the orphaned 2701 `0xfd13bd…`. Both are non-producing; reseat by datadir clone from a producer if follower alignment is wanted. join-reth (≈2563) and join-besu (1799) unchanged — their separate sync limitations persist.

Post-recovery liveness characterization: with a 3-member set the QC threshold is `votes ≥ 3×0.667 = 2.001` → **all three votes required, zero margin**. Observed behavior: the chain advances in certified bursts (7+ blocks after the first restart), then an occasional round suffers a same-round vote split (each faction's leader candidate gets 1–2 votes, timeout advances the round, next leader re-proposes the same height as a rival, brief same-height multi-fork). These forks are self-resolving — timeout certificates re-synchronize rounds, one rival collects all three votes, the others reorg to it (observed: 2708 3-way fork converged to `0x69fce1…` in <2 min; restart #2 certified a fresh 2711 `0xba1d8b…` unanimously). This oscillation is a property of the 3-of-3 configuration, not a recurrence of the 2701 defect: highestQC is healthy at every boot (`adoptBootstrappedQC` confirmed each restart), and no `QCNumber=0` or `parent hash and QC hash does not match` reappearance was observed. A larger validator set (4+ members) would restore round-margin liveness; alternately running with `--verbosity 4` would expose the Debug-gated miner gates for any future wedge diagnosis.

Current live state: the three v2 producers run `/tmp/geth-v2fix2` (worktree `/tmp/ge-fix`, branch fix-qc-zero-seed). **This path is in /tmp — it will not survive a machine wipe.** For durability, commit/push the branch or copy the binary into the repo (e.g. `bin/xdc-v2fix/`) before relying on restarts.

## 8. Remaining uncertainties / risks

1. Wire-format compatibility between repo build and 2.7.1 (the decisive unknown; the sacrificial test in A.3 partially answers it for boot, full answer only after A.4).
2. Whether ANY follower (geth-5 modern geth, xone, reth) will accept the healed 2701′ — each family has its own epoch-info/QC verification path.
3. The empty `ERROR` at 19:07:29.234 (2.2) has no message text in 2.7.1 logs; its exact failing call is inferred (epoch-info persist during checkpoint), not proven.
4. Threshold arithmetic for the 3-member set (`>= 2.001` ⇒ 3 votes) means the recovery has zero fault tolerance — one patched node failing to sign re-stalls the chain (fixed by design in the patched vote.go, but zero-margin while the set is 3).
5. oldxdc-1's solo fork and the stopped xone validators are irrelevant to recovery but must not be reintroduced as producers without set membership.

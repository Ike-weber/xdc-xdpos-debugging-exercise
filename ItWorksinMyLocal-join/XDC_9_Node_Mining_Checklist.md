# XDC 9-Node XDPoS Mining Checklist

Chain: chainId 20118, XDPoS v2, epoch 900 blocks, live gas limit 420,000,000.
Verified live 2026-10-21 ~10:45 UTC. All evidence cross-checked on-node via RPC.

## Node identities and roles

| # | Node | Client | RPC | P2P | Role | Datadir |
|---|------|--------|-----|-----|------|---------|
| 1 | sealer1 (0xd8e02afd…3e76) | oldxdc geth v2.7.1 | 8545 | 30303 | genesis validator + producer | nodes/1 |
| 2 | sealer2 (0xa66cf33f…33ab) | oldxdc geth v2.7.1 | 8546 | 30304 | genesis validator + producer | nodes/2 |
| 3 | sealer3 (0xfeefe597…9d79) | oldxdc geth v2.7.1 | 8547 | 30305 | genesis validator + producer | nodes/3 |
| 4 | sealer4 (0xf071b163…8721) | oldxdc geth v2.7.1 | 8548 | 30306 | genesis validator + producer | nodes/4 |
| 5 | node5-geth | repo geth v1.17.5-xdc.8 | 8549 | — | synced follower | nodes/5 |
| 6 | besu | xdc-besu (Java) | 9945 | 31713 | synced follower | nodes/besu-sync-live |
| 7 | nethermind | xdc-nethermind | 10045 | — | STALLED at 9918 (cannot seal — no XDPoS code) | nodes/nethermind-sync-live |
| 8 | reth (Victus-reth v2.2.0) | xdc-reth | 10145 | 31913 | STALLED at 9918 (execution divergence — see below) | nodes/reth-sync-live |
| 9 | xone → repo miner (0x946a6148…12d9) | /tmp/geth-fixed (repo build, fix #1368 + vote.go fixes) | 10245 | — | VALIDATOR + producer (xone's role) | nodes/geth-xone-miner |

## Process / peer / sync status (live)

- 4 sealers + node5-geth + besu + miner: running, synced at tip (~15960, all
  hashes agree).
- reth: running, follows canonical to 9918, halts (documented limitation).
- nethermind: running, stalls at 9918 (documented limitation).
- Screen sessions: join-xone (miner), join-reth.

## Validator set (live contract 0x…0088, via getCandidates)

5 candidates, 5 active validators since checkpoint 11700:
0xd8e02afd…, 0xa66cf33f…, 0xfeefe597…, 0xf071b163…, 0x946a6148…

## Produced-block evidence (last 60 blocks, 15880–15940, from sealer1)

- 0xd8e02afd… 13 blocks, 0xa66cf33f… 12, 0xfeefe597… 12,
  0xf071b163… 12, 0x946a6148… 12 — equal round-robin rotation.
- 5th validator (repo miner) admitted protocol-natively: uploadKYC →
  propose(10M XDC, block 10187) → sealer votes 25k XDC each (blocks
  10902–10911) → elected at checkpoint 11700.
- Cross-node acceptance: 7 nodes hash-confirmed miner's blocks (e.g. 11703 =
  0x3a7a1b51…); today all 9-node RPCs return identical tip hashes.

## Client compatibility limitations (established, evidence-backed)

1. **xone (prebuilt)**: panics at engine.go:2519 when mining starts on a live
   chain (nil QC ProposedBlockInfo; built against older dep). FIXED by
   building /tmp/geth-fixed from XinFinOrg/go-ethereum (fix #1368).
2. **reth-xdc v2.2.0**: CANNOT sync past first pre-Berlin tx block (9919) on
   custom chainId. Root cause: near-tip import paths (direct-importer /
   engine payload validation) execute with vanilla revm at a hardcoded
   Berlin@0 schedule; canonical is Istanbul until TIPSign (3M). Genesis fork
   keys (berlinBlock, tipTRC21FeeBlock) are ignored. The XDC-aware executor
   (M10 gas bypass, canonical fee settlement) only runs in the staged-sync
   pipeline, deliberately skipped on restart. Fix needs reth-xdc source
   (repo unavailable). Full evidence chain in XDC_9_Node_Fix_Log.md §Issue 7.
3. **nethermind**: binary contains zero XDPoS implementation — cannot seal
   votes/QC/blocks by architecture. Also affected by the same Berlin/Istanbul
   divergence at 9919 even for syncing. Unfixable in this environment.

## Test results / next actions per unresolved item

- [x] 5 producers verified (4 genesis + repo miner), rotation + acceptance.
- [x] reth stall root-caused to client bug; documented. Next action: none
      possible here (needs reth-xdc source/release). If a fixed release
      appears: relaunch `join.sh --client reth` with stock genesis; verify
      pass 9919 then Priority-2 onboarding (KYC → propose → votes at the next
      checkpoint, one validator per epoch).
- [x] nethermind documented as unsupported. Next action: none.
- [ ] besu validator mode: NOT yet tested (Priority 3). Isolated-datadir test
      with -Dxdpos.validator.enabled=true + its account from accounts-20118.json;
      gas-limit 420000000 mandatory if launched against live chain.
- [ ] Onboarding further validators (6th set member): only after reth or besu
      proves consensus-capable; QC math 6→5 sigs; admit one per epoch.

## Safety log

- No genesis regeneration, no chain resets, no datadir deletions, no
  consensus-parameter changes. Private keys never printed; all signing done
  in-process (scripts /tmp/kyc_propose.py, /tmp/fund_and_vote.py).
- Backups: /tmp/reth.toml.bak; all restarts used separate log files;
  genesis variants added (genesis-live-tipfix.json, genesis-reth-berlinfix.json)
  without touching genesis-live.json.

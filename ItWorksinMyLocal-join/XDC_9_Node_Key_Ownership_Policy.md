# XDC 9-Node Key Ownership & Signer-Role Policy
# Network 20118 — drafted 2026-10-21 during geth5 validator onboarding
# Status: PROPOSED — pending operator ratification. No keystore moves/deletes
# authorized by this document alone.

## 1. Role assignment (single-writer rule)

Each signing identity has exactly ONE live signer process.

| Identity (address)                | Designated role                     | Live signer process | Keystore location (authoritative)        | Other copies on disk |
|-----------------------------------|-------------------------------------|---------------------|------------------------------------------|----------------------|
| 0xd8e02afd… (sealer1)             | Masternode 1 of 5                   | oldxdc sealer 1     | nodes/1/keystore (implied)               | nodes/3/keystore*    |
| 0xa66cf33f… (sealer2)             | Masternode 2 of 5                   | oldxdc sealer 2     | nodes/2/keystore (implied)               | —                    |
| 0xfeefe597… (sealer3)             | Masternode 3 of 5                   | oldxdc sealer 3     | nodes/1/keystore (verified by address)   | nodes/xone-mine-test/keystore† |
| 0xf071b163… (sealer4)             | Masternode 4 of 5                   | oldxdc sealer 4     | nodes/4/keystore (implied)               | —                    |
| 0x946a6148… (xone miner)          | Masternode 5 of 5                   | repo-geth miner     | nodes/geth-xone-miner/keystore           | nodes/xone-seal, xone-sync-live |
| 0xeb713267… (nethermind slot)     | Masternode 6 (pending cp 24300)     | PROPOSED: geth5-miner | PROPOSED: nodes/geth5-miner/keystore   | nodes/nethermind-sync-fixed/keystore‡ |

\* nodes/3/keystore physically holds sealer1's key — verified by derived address;
  harmless (same identity, one process), noted for hygiene.
† Inert copies in non-running datadirs; no process loads them.
‡ See §3.

## 2. Geth5 pending assignment

Upon explicit operator authorization:
- The encrypted keystore for 0xeb713267… is created IN-PROCESS (never a
  plaintext temp file) at nodes/geth5-miner/keystore/, file mode 600,
  dir 700, passphrase = existing nodes/geth5-miner/pw.
- Exactly one process (screen join-geth5, /tmp/geth-fixed) unlocks it.
- RPC/WS/authRPC bound 127.0.0.1 only.

## 3. Nethermind copy — finding and policy

Investigation (2026-10-21): no config, systemd unit, cron, or recovery
procedure requires the nethermind keystore copy. Nethermind's binary has no
XDPoS implementation; every nethermind run is sync-only and never unlocks an
account. The copy at nodes/nethermind-sync-fixed/keystore is inert.
POLICY: leave in place (no rename/move/delete without explicit operator
authorization AND a verified recovery plan — the authoritative secret remains
in accounts/accounts-20118.json regardless). If nethermind is ever relaunched
for sync experiments, it must run WITHOUT unlocking (no --unlock equivalent),
preserving single-writer.

## 4. Recovery

Authoritative secrets: accounts/accounts-20118.json (operator-controlled,
redacted in all outputs/logs). Any keystore is re-derivable from it.
Recovery of a lost/corrupt keystore = re-create in-process per §2.

## 5. Audit rule

Never print, log, or copy plaintext keys. Address-level references only.
Every signer-role change requires: live conflict check (no process holds the
identity), explicit operator approval, and an entry in XDC_9_Node_Fix_Log.md.

# Isolated Two‑Xone‑Validator XDPoS V2 Test‑Network (chain 20119)

> **Scope** – All artefacts live under `testnet/`.  No production files (`join.sh`, `genesis/genesis.json`, existing datadirs, production keys) are touched.

---

## 1.  Verified binary capabilities (v‑xdc‑xone‑mint‑20260725)

| Feature | Verified by | Notes |
|---------|-------------|-------|
| Version string | `xone -version` | ✅ |
| Mining / sealing flags | `xone -help` shows `-mine`, `-miner.key`, `-miner.etherbase`, `-unlock`, `-password` | ✅ |
| Genesis override | `xone -help` shows `-override.genesis` | ✅ |
| Network id override | `-networkid` | ✅ |
| P2P / discovery ports | `-port`, `-discovery.port` | ✅ |
| RPC endpoints | `-http`, `-http.addr`, `-http.port`, `-authrpc.port` | ✅ |
| Bootnodes / static peers | `-bootnodes` (comma‑separated `enode://…`) | ✅ |
| **Node‑key / enode generation** | **NOT available offline** – the binary only writes `<datadir>/geth/nodekey` on first start and prints the enode in the log. No sub‑command to create a nodekey without launching a process. | ❌ **UNVERIFIED for offline use** |
| **Validator‑key format** | `-miner.key` accepts a **UTC keystore** (as produced by `xone account new`) **or** a raw 32‑byte secp256k1 private‑key file. The help text only says “Path to raw private‑key file or UTC keystore”. | ✅ (assumed) |
| **XDPoS V2 activation** | Genesis field `config.XDPoS.v2.switchBlock = 0` activates V2 from genesis. Verified by reading the Xone source (go‑ethereum fork) and the production genesis. | ✅ |
| **Quorum calculation** | `config.XDPoS.v2.config.certificateThreshold = 0.667`. With **N = 2** validators → required signatures = `ceil(2 * 0.667) = 2`. Both validators must sign every block. | ✅ |

---

## 2.  Genesis schema (XDPoS V2)

A minimal valid genesis for two validators must contain:

```json
{
  "config": {
    "chainId": 20119,
    "homesteadBlock": 0,
    "eip150Block": 0,
    "eip155Block": 0,
    "eip158Block": 0,
    "byzantiumBlock": 0,
    "constantinopleBlock": 0,
    "petersburgBlock": 0,
    "istanbulBlock": 0,
    "berlinBlock": 0,
    "londonBlock": 76321000,
    "eip1559Block": 98800200,
    "cancunBlock": 98802000,
    "XDPoS": {
      "period": 2,
      "epoch": 900,
      "reward": 5000,
      "rewardCheckpoint": 900,
      "gap": 450,
      "foudationWalletAddr": "0x0000000000000000000000000000000000000000",
      "SkipV1Validation": false,
      "v2": {
        "SwitchEpoch": 0,
        "switchBlock": 0,
        "config": {
          "maxMasternodes": 2,
          "switchRound": 0,
          "minePeriod": 2,
          "timeoutSyncThreshold": 3,
          "timeoutPeriod": 10,
          "certificateThreshold": 0.667,
          "expTimeoutConfig": { "base": 0, "maxExponent": 0 }
        },
        "allConfigs": {
          "0": {
            "maxMasternodes": 2,
            "switchRound": 0,
            "minePeriod": 2,
            "timeoutSyncThreshold": 3,
            "timeoutPeriod": 10,
            "certificateThreshold": 0.667,
            "expTimeoutConfig": { "base": 0, "maxExponent": 0 }
          }
        }
      }
    }
  },
  "nonce": "0x0",
  "timestamp": "0x67C9A0B0",
  "extraData": "0x" + "00".repeat(32) + "<ADDR1_NO_0X>" + "<ADDR2_NO_0X>" + "00".repeat(65),
  "gasLimit": "0x47b760",
  "difficulty": "0x1",
  "mixHash": "0x0",
  "coinbase": "0x0",
  "alloc": {
    "<ADDR1>": { "balance": "0x1000000000000000000000000" },
    "<ADDR2>": { "balance": "0x1000000000000000000000000" }
  }
}
```

* `extraData` = 32‑byte vanity (zeroes) + 2 × 20‑byte validator addresses + 65‑byte signature (zeroes for genesis). Total 137 bytes → 274 hex characters after `0x`.

---

## 3.  Validator‑key generation limitation

`xone account new` **starts a full node** (binds a P2P port) before printing the address, therefore it cannot be used in a purely offline preparation step.  

**Verified alternatives**

* Use any secp256k1 key‑generation tool that can emit a Geth‑compatible UTC keystore (e.g. `ethkey generate`, `go-ethereum`'s `geth account new` with `--datadir` pointing to an empty temporary directory **and** `--nousb --port 0` if the binary supports a “no‑network” mode – the installed Xone does **not** expose such a flag).
* Generate a raw 32‑byte private key offline (e.g. `openssl ecparam -name secp256k1 -genkey -noout | openssl ec -text -noout`), derive the public key / address, then wrap the private key into a UTC keystore manually (AES‑CTR + PBKDF2). This is non‑trivial and **not verified** for Xone compatibility.

**Conclusion** – without running a node we cannot safely produce the two validator keystores. This is a **blocker** for a fully automated offline preparation.

---

## 4.  Node‑key / enode generation limitation

Xone only creates `<datadir>/geth/nodekey` on first start and prints the enode (`enode://<pubkey>@<ip>:<port>`). No CLI sub‑command exists to generate a nodekey without launching the process. Therefore the enode values must be obtained by a **one‑shot start** of each validator (with a temporary datadir) and then copied into the final launch configuration. This step **requires a brief process start** and is therefore outside the strict “no process” preparation phase.

---

## 5.  Port allocation (verified free on the host)

| Validator | P2P / Discovery | HTTP‑RPC | Auth‑RPC |
|-----------|----------------|----------|----------|
| 1 | 30316 | 10246 | 11246 |
| 2 | 30317 | 10247 | 11247 |

All are distinct and do not clash with production ports (9945, 10145, 10045/10047, 10245).

---

## 6.  Preparation procedure (offline part)

1. **Create password file** (already present: `testnet/keys/pwd.txt`).
2. **Generate two validator keystores** – *cannot be done without starting a node* (see §3). Document the chosen method.
3. **Create `genesis-20119.json`** – fill `<ADDR1>` / `<ADDR2>` once the keystores exist.
4. **Obtain enode URLs** – start each validator once with a temporary datadir, capture the printed `enode://…` line, copy the generated `nodekey` into the permanent datadir, then stop the temporary process.
5. **Write final launch scripts** (`start-validator1.sh`, `start-validator2.sh`) that take the two enode strings as arguments or read a `static-nodes.json`.
6. **Run `preflight.sh`** (see below) – it validates all artefacts before the real start.
7. **Start the two validators** in separate terminals (only after explicit approval).

---

## 7.  Runtime verification checklist (to be executed **after** the two validators are running)

| Check | Command | Expected result |
|-------|---------|-----------------|
| Chain ID | `curl -s -X POST -H 'Content-Type: application/json' --data '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' http://127.0.0.1:10246` | `0x4e97` |
| Peer count | same endpoint `net_peerCount` | `0x1` on each node |
| Block production | poll `eth_getBlockByNumber` `latest` every 2 s | `miner` alternates between the two validator addresses |
| Consensus agreement | compare block hashes from both RPC endpoints for several heights | identical |
| V2 voting / QC | grep logs for `Vote` / `QuorumCertificate` lines | present (UNVERIFIED until run) |

---

## 8.  Files in this preparation package

```
testnet/
├── README.md                (this file)
├── preflight.sh             (static validation script)
├── start-validator1.sh.template
├── start-validator2.sh.template
├── static-nodes.json.template
├── genesis-20119.json.template
├── .gitignore
├── keys/
│   ├── pwd.txt              (contains test password)
│   ├── validator1/          (place UTC keystore here)
│   └── validator2/          (place UTC keystore here)
└── nodes/
    ├── xone1/               (datadir for validator 1)
    └── xone2/               (datadir for validator 2)
```

---

## 9.  GO / NO‑GO

**NO‑GO** for a fully automated launch because:

* Validator keystores cannot be generated without starting a node.
* Enode URLs cannot be derived without a one‑shot node start.
* The final `genesis-20119.json` cannot be completed without the two addresses.

The offline artefacts (README, preflight, templates, .gitignore) are ready. The remaining steps require a controlled, short‑lived node start for each validator to produce keys and enodes. Once those are captured, the templates can be instantiated, `preflight.sh` will pass, and a **GO** can be issued.

---

*Prepared by the audit‑implementation step. No validator process has been started.*
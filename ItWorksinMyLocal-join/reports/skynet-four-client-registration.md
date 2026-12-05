# Skynet Registration Feasibility & Support Request

**Project:** `~/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join`  
**Date:** 2026-10-10 (UTC)  
**Prepared by:** automated health-check script  

---

## 1. Executive Summary

Four XDC‑compatible follower clients (Besu, Reth, Nethermind‑fixed, Xone) run on a private XDC network (chain ID **20118 / 0x4e96**) behind localhost‑only RPC endpoints.  
The XDC Skynet dashboard registration form only accepts **publicly reachable** nodes on the **public XDC Mainnet (chain 50) or Testnet (chain 51)**.  
Our nodes run on a **private LAN** (`172.25.222.172`) with RPC bound to **127.0.0.1**, and the network uses **private chain ID 20118** which is not listed in the registration UI.  
An attempted registration of Xone produced the generic error:

```
Something went wrong. Refresh the page and try again. Contact support if the problem persists.
```

**Conclusion:** Under the current Skynet platform, the four followers **cannot be registered**. A support request to the Skynet team is required to determine whether private‑network / custom‑chain‑ID monitoring will ever be supported.

---

## 2. Client Summary

| Client | RPC endpoint (local) | Role | Chain ID | Current sync status | Mining? |
|--------|----------------------|------|----------|---------------------|---------|
| Besu | `http://127.0.0.1:9945` | Full‑node follower | 20118 (0x4e96) | Synced (block ≈ 34 178) | No |
| Reth | `http://127.0.0.1:10145` | Full‑node follower | 20118 | Synced (≈ 34 176) | No |
| Nethermind‑fixed | `http://127.0.0.1:10047` | Full‑node follower | 20118 | Fast‑sync in progress (block 0, highest ≈ 0x84a5) | No |
| Xone | `http://127.0.0.1:10245` | Full‑node follower | 20118 | Synced (≈ 34 179) | No |

All RPC endpoints bind to **127.0.0.1** only; the machine’s LAN address is **172.25.222.172** (private). No public IP or port forwarding is configured.

---

## 3. Skynet Registration Form – Observed Limitations

| Aspect | Observation |
|--------|-------------|
| **Registration mechanism** | Manual, authenticated three‑step web form (`https://skynet.xdcindia.com/register`). |
| **Chain ID field** | **Absent** – UI only targets public XDC Mainnet (chain 50) / Testnet (chain 51). |
| **Host / IP field** | Expects a *public* IP or FQDN reachable from the internet. Private LAN address `172.25.222.172` or `127.0.0.1` is not reachable from Skynet backend. |
| **Node role** | Options: Masternode / Full Node / Archive Node / RPC Node. “Full Node” is closest but still assumes public network participation. |
| **Authentication** | Requires Skynet account login; no public API or agent‑based registration. |
| **Error on test submission** | `Something went wrong. Refresh the page and try again. Contact support if the problem persists.` (observed when trying to register Xone with private LAN IP and localhost RPC). |

**Conclusion from evidence:** The current Skynet registration workflow **does not support private/custom chain IDs, non‑public RPC endpoints, or non‑mining follower nodes**.

---

## 4. Registration Status per Client

| Client | Registration attempted? | Dashboard confirmation | Status |
|--------|------------------------|-----------------------|--------|
| Besu | No (form not compatible) | No | **NOT ATTEMPTED** |
| Reth | No | No | **NOT ATTEMPTED** |
| Nethermind‑fixed | No | No | **NOT ATTEMPTED** |
| Xone | Attempted (test) | Failed – generic error | **FAILED** (form rejected) |

*No client has been successfully registered.*

---

## 5. Draft Support Request for Skynet Team

```
Subject: Inquiry – Monitoring support for private XDC network (chain ID 20118) and follower‑only nodes

Hi Skynet Team,

We operate a private XDC‑compatible network (chain ID 20118 / 0x4e96) that runs four follower clients:
- Besu (v26.7‑develop)   – RPC 127.0.0.1:9945
- Reth   (v0.3.1)        – RPC 127.0.0.1:10145
- Nethermind‑fixed (v1.36.0‑unstable) – RPC 127.0.0.1:10047
- Xone   (v‑xdc‑xone‑mint‑20260725) – RPC 127.0.0.1:10245

All nodes are **full‑node followers** (non‑mining) that sync to a set of four private validator nodes on a private LAN (172.25.222.172). The RPC endpoints bind to localhost only; the nodes are not exposed to the public internet.

We would like to monitor these nodes via the XDC Skynet dashboard. However, the registration form at https://skynet.xdcindia.com/register appears to require:
- a public IP / FQDN reachable from the internet,
- a node role limited to Masternode / Full Node / Archive / RPC Node (no “Follower” option),
- and it seems to target only the public XDC Mainnet (chain 50) / Testnet (chain 51).

Our attempt to register the Xone follower (using the LAN address `172.25.222.172` and the localhost RPC URL) produced the generic error:
> "Something went wrong. Refresh the page and try again. Contact support if the problem persists."

We would appreciate clarification on the following:

1. **Private / custom chain ID support** – Does Skynet plan to support private or custom XDC‑compatible networks (e.g., chain ID 20118), or is the dashboard limited to public Mainnet / Testnet?
2. **Follower / non‑mining node registration** – Is there a supported way to register full‑node followers that do not produce blocks?
3. **Private‑network monitoring** – Is there an outbound‑only agent, metrics push endpoint, or VPN‑based integration that would allow Skynet to monitor nodes that are not publicly reachable?
4. **Official registration workflow for private networks** – If the web form is only for public Mainnet/Testnet nodes, what is the official process (API, agent, email request) for registering private‑network nodes?

We are happy to provide any additional details (node versions, genesis hash, genesis file, etc.) required for evaluation. We are **not** willing to expose RPC ports publicly or modify the validator set.

Thank you for your guidance.

Best regards,
[Your Name / Team]
[Contact e‑mail]
```

---

## 5. Summary Table (per client)

| Client | RPC port | Chain ID | Registration attempted? | Dashboard visibility | Next action |
|--------|----------|----------|------------------------|---------------------|-------------|
| Besu | 9945 | 20118 | No | No | Await Skynet support for private networks |
| Reth | 10145 | 20118 | No | No | Await Skynet support |
| Nethermind‑fixed | 10047 | 20118 | No | No | Await Skynet support |
| Xone | 10245 | 20118 | Attempted (failed) | No | Await Skynet support / re‑try after platform update |

All four clients remain **NOT REGISTERED** on Skynet. No further registration attempts will be made until the Skynet team confirms support for private chain 20118 and provides a supported registration path.

---

## 6. Next Steps

1. Send the above support request (via Skynet support portal or email) and record the ticket number.  
2. Monitor Skynet announcements / changelog for any “private network support” or “custom chain ID” feature.  
3. If a private‑network monitoring agent or API becomes available, revisit registration using the accurate metadata above.  
4. Continue to run the four followers as healthy, non‑mining full‑nodes on the private chain 20118.

---

*Report generated automatically; no secrets, keys, or credentials are included.*
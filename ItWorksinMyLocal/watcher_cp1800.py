#!/usr/bin/env python3
"""Watch for the cp-1800 set re-election and verify the two re-seated validators.

Polls until tip >= 1800 (or 30 min timeout), then: capture masternode set,
wait ~4 min for first minted blocks from the re-seated pair, verify hash
agreement, and write a summary to watcher-cp1800-result.txt. Exits when done.
"""
import json, time, urllib.request, datetime, sys

def rpc(port, method, params=None):
    data = json.dumps({"jsonrpc":"2.0","method":method,"params":params or [],"id":1}).encode()
    req = urllib.request.Request(f"http://127.0.0.1:{port}", data=data,
                                 headers={"Content-Type":"application/json"})
    with urllib.request.urlopen(req, timeout=8) as r:
        resp = json.loads(r.read())
    return resp.get("result", resp)

TARGETS = {"0xeb713267b758b8ce55e7853f891a66854cfea11f": "validator-nethermind",
           "0x573c9e7d4ebb8776fb9f0850b9aeaad702443aec": "xone-mine"}
BASE = "/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal"

def log(msg):
    line = f"{datetime.datetime.now():%H:%M:%S} {msg}"
    print(line, flush=True)
    with open(f"{BASE}/watcher-cp1800.log", "a") as f:
        f.write(line + "\n")

def main():
    deadline = time.time() + 30*60
    tip, mset = 0, []
    while time.time() < deadline:
        try:
            tip = int(rpc(8545, "eth_blockNumber"), 16)
        except Exception as e:
            log(f"tip read failed: {e}")
            time.sleep(20); continue
        try:
            ms = rpc(8549, "XDPoS_getMasternodesByNumber", ["latest"])
            mset = sorted(m.lower() for m in ms.get("masternodes", []))
        except Exception as e:
            mset = []
        log(f"tip={tip} setsize={len(mset)}")
        if tip >= 1800 and len(mset) >= 8:
            break
        if tip >= 1830:  # past checkpoint even if set still 6
            break
        time.sleep(30)

    log(f"checkpoint reached tip={tip}; setsize={len(mset)}")
    log(f"set: {mset}")

    # wait up to 5 min for the pair to mint
    found = {v: [] for v in TARGETS.values()}
    deadline2 = time.time() + 5*60
    while time.time() < deadline2 and any(len(v) < 2 for v in found.values()):
        for f, name in [("validator-nethermind.log", "validator-nethermind"),
                        ("xone-mine.log", "xone-mine")]:
            try:
                for line in open(f"{BASE}/{f}", errors="replace"):
                    if "XDPoS V1: minted block" in line:
                        for t, v in TARGETS.items():
                            if t[2:] in line.lower() or t in line.lower():
                                num = line.split("number=")[1].split()[0]
                                if num not in [n for n, _ in found[v]]:
                                    found[v].append((num, line.split("hash=")[1].split()[0]))
            except FileNotFoundError:
                pass
        if all(len(v) >= 2 for v in found.values()):
            break
        time.sleep(30)

    # hash agreement on one of their blocks across 5 client types
    sample = None
    for v, lst in found.items():
        if lst:
            sample = (v, lst[-1]); break
    agree = "n/a"
    if sample:
        v, (num, h) = sample
        hashes = {}
        for name, port in [("s1",8545),("g5",8549),("reth",10145),("nm",10047),("besu",9945)]:
            b = rpc(port, "eth_getBlockByNumber", [hex(int(num)), False])
            hashes[name] = b.get("hash", "?")[:14] if isinstance(b, dict) else "?"
        agree = f"block #{num} unanimous={len(set(hashes.values()))==1} {hashes}"

    summary = (f"RESULT setsize={len(mset)}\n"
               f"pair minted: {found}\n"
               f"hash agreement: {agree}\n")
    log(summary)
    with open(f"{BASE}/watcher-cp1800-result.txt", "w") as f:
        f.write(summary)

if __name__ == "__main__":
    main()

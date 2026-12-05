#!/usr/bin/env python3
"""Detached health monitor for the ItWorksinMyLocal XDPoS network.

Polls eth_blockNumber on all 12 client RPCs every 60s, logs a status line,
and emits ALERT lines when a node is unreachable or falls behind the tip.
Stdlib only. Stop with: pkill -f xdc_health_monitor.py
"""
import json, time, urllib.request, datetime, sys

NODES = [
    ("sealer-1", 8545), ("sealer-2", 8546), ("sealer-3", 8547), ("sealer-4", 8548),
    ("geth-5", 8549),
    ("join-besu", 9945), ("join-nethermind", 10047), ("join-reth", 10145),
    ("join-xone", 10245),
    ("validator-besu", 11445), ("validator-nethermind", 12445), ("xone-mine", 10445),
]
LOG = "/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal/health-monitor.log"
LAG_ALERT = 30  # blocks

def height(port):
    data = json.dumps({"jsonrpc": "2.0", "method": "eth_blockNumber",
                       "params": [], "id": 1}).encode()
    req = urllib.request.Request(f"http://127.0.0.1:{port}", data=data,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=5) as r:
        resp = json.loads(r.read())
    return int(resp["result"], 16)

def main():
    one_shot = "--once" in sys.argv
    while True:
        now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        try:
            tip = height(8545)
        except Exception as e:
            tip = -1
        parts, alerts = [], []
        for name, port in NODES:
            try:
                h = height(port)
                lag = tip - h if tip >= 0 else "?"
                parts.append(f"{name}={h}({'ok' if isinstance(lag,int) and lag < LAG_ALERT else 'LAG'+str(lag)})")
                if isinstance(lag, int) and lag >= LAG_ALERT:
                    alerts.append(f"{name} lag {lag}")
            except Exception as e:
                parts.append(f"{name}=DEAD")
                alerts.append(f"{name} RPC dead: {e}")
        line = f"{now} tip={tip} " + " ".join(parts)
        with open(LOG, "a") as f:
            f.write(line + "\n")
            for a in alerts:
                f.write(f"{now} ALERT: {a}\n")
        print(line)
        if one_shot:
            break
        time.sleep(60)

if __name__ == "__main__":
    main()

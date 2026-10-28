#!/usr/bin/env python3
"""Create keystores for the 4 rescue miners, encrypted with the network's EMPTY
password, in a staging dir. Prints only addresses. Validates every keyfile by
decrypt + derive + assert before accepting."""
import json, os, re, sys, datetime

BASE = "/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal"
JOIN = "/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal-join/nodes"
STAGE = f"{BASE}/.keystore-staging"
os.makedirs(STAGE, exist_ok=True)

from eth_account import Account
from eth_keyfile import decode_keyfile_json, create_keyfile_json

def pad(b): return b if b.startswith("0x") else "0x"+b
def checksum(a): return Account.from_key(a).address

jobs = [
    ("geth5-0xd625", "0xd625f046db17a7023883599053c6640ab4bb9bb3", ("keyfile", f"{JOIN}/oldxdc-besu/keystore", b"test")),
    ("voter7-0xeb71", "0xeb713267b758b8ce55e7853f891a66854cfea11f", ("keyfile", f"{JOIN}/nethermind-sync-fixed/keystore", b"test")),
    ("xone-0x946a", "0x946a61480a3c5417f401fda1e857fcdf199d12d9", ("keyfile", f"{JOIN}/geth-xone-miner/keystore", b"xdc")),
]

# .env PRIVATE_KEY_1 = 0x3b46
dotenv = open(f"{BASE}/.env").read()
m = re.search(r"^PRIVATE_KEY_1=(\w+)", dotenv, re.M)
jobs.append(("oldxdc-0x3b46", "0x3b46ffc6532460fdf566ee67e1a852d58318e4a9", ("raw", m.group(1), None)))

EMPTY_PWD = b""  # ItWorksinMyLocal .pwd is empty

for name, expect, src in jobs:
    if src[0] == "keyfile":
        kdir = src[1]
        kfs = [f for f in os.listdir(kdir) if f.startswith("UTC--")]
        assert len(kfs) == 1, f"{kdir}: {kfs}"
        with open(os.path.join(kdir, kfs[0])) as f:
            priv = decode_keyfile_json(json.load(f), src[2]).hex()
    else:
        priv = src[1]
    addr = checksum(pad(priv))
    assert addr.lower() == expect.lower(), f"{name}: derived {addr} != expected {expect}"
    kf = create_keyfile_json(bytes.fromhex(priv.replace("0x", "")) if isinstance(priv, str) else priv,
                             EMPTY_PWD, iterations=262144, kdf="scrypt")
    d = f"{STAGE}/{name}"
    os.makedirs(d, exist_ok=True)
    fn = f"{d}/UTC--{datetime.datetime.utcnow().strftime('%Y-%m-%dT%H-%M-%S.%f') }Z--{addr[2:].lower()}"
    with open(fn, "w") as f:
        json.dump(kf, f)
    os.chmod(fn, 0o600); os.chmod(d, 0o700)
    # validate round-trip
    priv2 = decode_keyfile_json(json.load(open(fn)), EMPTY_PWD).hex()
    assert checksum(pad(priv2)).lower() == expect.lower(), f"{name}: roundtrip mismatch"
    print(f"OK {name}: {addr} -> {fn}")
print("ALL KEYFILES STAGED")

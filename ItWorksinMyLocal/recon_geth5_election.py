#!/usr/bin/env python3
"""Contract recon for geth-5 reseat. Prints ONLY addresses, caps, votes — never keys."""
import json, urllib.request, os, re

BASE = "/home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal"
RPC = "http://127.0.0.1:8547"
CONTRACT = "0x0000000000000000000000000000000000000088"

KICKED = ["0x3b46ffc6532460fdf566ee67e1a852d58318e4a9",
          "0x946a61480a3c5417f401fda1e857fcdf199d12d9",
          "0x573c9e7d4ebb8776fb9f0850b9aeaad702443aec",
          "0xd625f046db17a7023883599053c6640ab4bb9bb3",
          "0xeb713267b758b8ce55e7853f891a66854cfea11f"]
SEATED = ["0x9714cc851452fee3e4874a9a6fa13b1a4a5ca160",
          "0xddf3c6de672613ba37f5ad80a5f8028b8fa7e190",
          "0x7d13a9d47a751acb06f24479378f4c5f8074240a"]

SEL = {"getCandidates": "0x06a49fce", "minCandidateCap": "0xd55b7dff",
       "minVoterCap": None, "maxValidatorNumber": "0xd09f1ab4",
       "isCandidate": "0xd51b9e93", "getCandidateCap": "0x58e7525f",
       "getCandidateVoters": "0x2d15cc04", "getCandidateOwner": "0xb642facd",
       "getVoterCap": "0x302b6872"}

def rpc(method, params=None):
    req = urllib.request.Request(RPC, data=json.dumps(
        {"jsonrpc":"2.0","method":method,"params":params or [],"id":1}).encode(),
        headers={"Content-Type":"application/json"})
    return json.loads(urllib.request.urlopen(req, timeout=15).read())["result"]

def call(data, from_addr=None):
    p = [{"to": CONTRACT, "data": data}, "latest"]
    if from_addr: p[0]["from"] = from_addr
    try:
        r = rpc("eth_call", p)
        return r
    except Exception as e:
        return f"ERR {e}"

def addr_arg(a): return a.lower().replace("0x","").rjust(64,"0")

# derive minVoterCap selector via cast
import subprocess
env = dict(os.environ); env["PATH"] = os.path.expanduser("~/.foundry/bin")+":"+env["PATH"]
SEL["minVoterCap"] = subprocess.run(["cast","sig","minVoterCap()"],capture_output=True,text=True,env=env).stdout.strip()
print("minVoterCap selector:", SEL["minVoterCap"])

print("\n=== global params ===")
for k in ("minCandidateCap","minVoterCap","maxValidatorNumber"):
    r = call(SEL[k])
    if r and r.startswith("0x") and len(r) >= 66:
        print(f"{k}: {int(r,16)}")
    else:
        print(f"{k}: raw {r}")

print("\n=== all candidates ===")
r = call(SEL["getCandidates"])
if r and r != "0x":
    # dynamic array of addresses: offset, len, then addresses
    ln = int(r[66:130],16)
    addrs = ["0x"+r[130+64*i+24:130+64*i+64] for i in range(ln)]
    print(f"count={ln}", addrs)
else:
    print("raw:", r)

print("\n=== kicked genesis signers ===")
for a in KICKED:
    isc = call(SEL["isCandidate"]+addr_arg(a))
    cap = call(SEL["getCandidateCap"]+addr_arg(a))
    own = call(SEL["getCandidateOwner"]+addr_arg(a))
    owner = ("0x"+own[26:66]) if own and len(own)>=66 else own
    capv = int(cap,16) if cap and cap.startswith("0x") and len(cap)>=3 else cap
    print(f"{a}: isCandidate={int(isc,16) if isc and isc.startswith('0x') else isc} cap={capv} owner={owner}")
    voters_raw = call(SEL["getCandidateVoters"]+addr_arg(a))
    if voters_raw and len(voters_raw) >= 130:
        vln = int(voters_raw[66:130],16)
        vs = ["0x"+voters_raw[130+64*i+24:130+64*i+64] for i in range(min(vln,10))]
        print(f"   voters({vln}): {vs}")
        for v in vs[:5]:
            vc = call(SEL["getVoterCap"]+addr_arg(a)+addr_arg(v))
            print(f"   voterCap[{v}] = {int(vc,16) if vc and vc.startswith('0x') else vc}")

print("\n=== balances ===")
for label,a in [("sealer-2",SEATED[0]),("sealer-3",SEATED[1]),("sealer-4",SEATED[2]),
                ("kicked-3b46",KICKED[0]),("kicked-946a",KICKED[1]),("kicked-573c",KICKED[2]),
                ("kicked-d625",KICKED[3]),("kicked-eb71",KICKED[4])]:
    b = rpc("eth_getBalance",[a,"latest"])
    print(f"{label} {a}: {int(b,16)/1e18} XDC")

# derive .env addresses (keys never printed)
print("\n=== .env derived addresses ===")
try:
    from eth_account import Account
    dotenv = open(f"{BASE}/.env").read()
    for m in re.finditer(r"^(PRIVATE_KEY_\d|OWNER_PRIVATE_KEY|FOUNDATION_PRIVATE_KEY|PREFUND_PRIVATE_KEY|SWAP_PRIVATE_KEY)=(\w+)", dotenv, re.M):
        name, key = m.group(1), m.group(2)
        try:
            print(f"{name} -> {Account.from_key(key).address}")
        except Exception as e:
            print(f"{name} -> derive ERR {e}")
except ImportError:
    print("eth_account unavailable")

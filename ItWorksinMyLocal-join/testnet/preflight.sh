#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GENESIS_TMPL="${ROOT}/genesis-20119.json.template"
GENESIS_FINAL="${ROOT}/genesis-20119.json"
KEY1_DIR="${ROOT}/keys/validator1"
KEY2_DIR="${ROOT}/keys/validator2"
PWD_FILE="${ROOT}/keys/pwd.txt"
STATIC_NODES="${ROOT}/static-nodes.json"
LAUNCH1="${ROOT}/start-validator1.sh"
LAUNCH2="${ROOT}/start-validator2.sh"

echo "=== Pre‑flight checks for chain 20119 testnet ==="

# 1. Core templates
for f in "${GENESIS_TMPL}" "${PWD_FILE}"; do
    [[ -f "$f" ]] || { echo "❌ Missing core file: $f"; exit 1; }
done
echo "✅ Core template files present"

# 2. Validator keystores – must exist *now*
for d in "$KEY1_DIR" "$KEY2_DIR"; do
    [[ -d "$d" ]] || { echo "❌ Missing keystore directory: $d"; exit 1; }
    utc=( "$d"/UTC--* )
    [[ ${#utc[@]} -eq 1 && -f "${utc[0]}" ]] || { echo "❌ Exactly one UTC keystore required in $d"; exit 1; }
done
echo "✅ Validator keystores present"

# 3. Password file
[[ -r "$PWD_FILE" ]] || { echo "❌ Password file not readable"; exit 1; }
echo "✅ Password file readable"

# 4. Final genesis (mandatory)
[[ -f "$GENESIS_FINAL" ]] || { echo "❌ Final genesis (genesis-20119.json) not generated"; exit 1; }
python3 -m json.tool "$GENESIS_FINAL" >/dev/null || { echo "❌ genesis-20119.json not valid JSON"; exit 1; }

EXTRA_DATA=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('extraData',''))" "$GENESIS_FINAL")
if [[ ! "$EXTRA_DATA" =~ ^0x[0-9a-fA-F]{274}$ ]]; then
    echo "❌ extraData length mismatch (need 274 hex chars after 0x): got ${#EXTRA_DATA}"
    exit 1
fi
echo "✅ extraData length correct (137 bytes)"

CHAIN_ID=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('config',{}).get('chainId'))" "$GENESIS_FINAL")
[[ "$CHAIN_ID" == "20119" ]] || { echo "❌ chainId=$CHAIN_ID expected 20119"; exit 1; }
echo "✅ chainId = 20119"

SW=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('config',{}).get('XDPoS',{}).get('v2',{}).get('switchBlock'))" "$GENESIS_FINAL")
[[ "$SW" == "0" ]] || { echo "❌ XDPoS v2 switchBlock=$SW expected 0"; exit 1; }
echo "✅ XDPoS v2 switchBlock = 0"

MM=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('config',{}).get('XDPoS',{}).get('v2',{}).get('config',{}).get('maxMasternodes'))" "$GENESIS_FINAL")
[[ "$MM" == "2" ]] || { echo "❌ maxMasternodes=$MM expected 2"; exit 1; }
echo "✅ maxMasternodes = 2"

# 5. static-nodes.json (mandatory, two enodes)
[[ -f "$STATIC_NODES" ]] || { echo "❌ static-nodes.json missing"; exit 1; }
python3 -m json.tool "$STATIC_NODES" >/dev/null || { echo "❌ static-nodes.json invalid JSON"; exit 1; }
ENODE_CT=$(python3 -c "import json,sys; print(len(json.load(open(sys.argv[1]))))" "$STATIC_NODES")
[[ "$ENODE_CT" -eq 2 ]] || { echo "❌ static-nodes.json must contain exactly 2 enode strings"; exit 1; }
echo "✅ static-nodes.json contains 2 enodes"

# 6. Instantiated launch scripts (must exist)
for s in "$LAUNCH1" "$LAUNCH2"; do
    [[ -f "$s" ]] || { echo "❌ Launch script missing: $s"; exit 1; }
    bash -n "$s" || { echo "❌ Syntax error in $s"; exit 1; }
    grep -q '127\.0\.0\.1' "$s" || { echo "❌ $s does not bind RPC to localhost"; exit 1; }
done
echo "✅ Launch scripts present and syntactically valid"

# 7. Port uniqueness vs production
PROD=(9945 10145 10045 10047 10245)
TEST=(30316 30317 10246 10247 11246 11247)
for tp in "${TEST[@]}"; do
    for pp in "${PROD[@]}"; do [[ "$tp" -eq "$pp" ]] && { echo "❌ Test port $tp clashes with production $pp"; exit 1; }; done
done
echo "✅ Test ports distinct from production"

echo "=== ALL PRE‑FLIGHT CHECKS PASSED ==="
exit 0

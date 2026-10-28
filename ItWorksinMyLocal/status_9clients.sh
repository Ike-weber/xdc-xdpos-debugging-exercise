#!/usr/bin/env bash
# Report RPC liveness, peer count and height for all 9 clients.
cd /home/parth/xdc-xdpos-debugging-exercise/ItWorksinMyLocal
probe() { # name port [miner]
  local name="$1" port="$2" r h p
  r=$(curl -s -m 3 -X POST -H 'Content-Type: application/json' \
    --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' "http://localhost:$port" 2>/dev/null)
  case "$r" in
    *'"result"'*)
      h=$((16#$(echo "$r" | sed 's/.*"result":"0x\([0-9a-f]*\)".*/\1/')))
      p=$(curl -s -m 3 -X POST -H 'Content-Type: application/json' \
        --data '{"jsonrpc":"2.0","method":"net_peerCount","params":[],"id":1}' "http://localhost:$port" 2>/dev/null \
        | sed 's/.*"result":"0x\([0-9a-f]*\)".*/\1/')
      printf "%-16s rpc=%-6s UP   height=%-6s peers=%d\n" "$name" "$port" "$h" "$((16#$p))" ;;
    *) printf "%-16s rpc=%-6s DOWN\n" "$name" "$port" ;;
  esac
}
probe oldxdc-1    8545
probe sealer-2    8546
probe sealer-3    8547
probe sealer-4    8548
probe geth-5      8549
probe join-besu   9945
probe join-neth   10047
probe join-reth   10145
probe join-xone   10245
echo "producers (2/3/4) must stay on bin/xdc-v2fix2 — see restart_v2fix_producers.sh"

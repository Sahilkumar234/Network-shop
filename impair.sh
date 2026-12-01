#!/usr/bin/env bash
# impair.sh <C1|C2|C3|D2|D3|clear>
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run with: sudo ./impair.sh <condition>"; exit 1; }

clear_all() {
  ip netns exec r1 tc qdisc del dev veth-r1b root 2>/dev/null || true
  ip netns exec r2 tc qdisc del dev veth-r2a root 2>/dev/null || true
}

apply() {   # apply <namespace> <interface>
  ip netns exec "$1" tc qdisc add dev "$2" root handle 1: netem delay ${DELAY}ms loss ${LOSS}%
  ip netns exec "$1" tc qdisc add dev "$2" parent 1:1 handle 10: tbf rate 10mbit burst 128kb latency 400ms
}

case "${1:-}" in
  C1) DELAY=20;  LOSS=0 ;;
  C2) DELAY=20;  LOSS=2 ;;
  C3) DELAY=20;  LOSS=5 ;;
  D2) DELAY=100; LOSS=0 ;;
  D3) DELAY=200; LOSS=0 ;;
  clear) clear_all; echo "Impairment removed."; exit 0 ;;
  *) echo "Usage: sudo ./impair.sh C1|C2|C3|D2|D3|clear"; exit 1 ;;
esac

clear_all
apply r1 veth-r1b    # buyer -> server direction
apply r2 veth-r2a    # server -> buyer direction
echo "Applied $1: ${DELAY} ms delay, ${LOSS}% loss, 10 Mbit, both directions"

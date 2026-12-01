#!/usr/bin/env bash
# capture.sh - records one .pcapng per key protocol exchange into captures/
#
#   sudo ./capture.sh
#
# Captures are taken on the BUYER's interface (veth-b), so both directions are visible.
# Each capture runs for a fixed time (-a duration), so no signal is needed to stop it.
# Files are recorded in /tmp first and then copied into captures/.
# tshark's messages go to logs/tshark.log.
set -uo pipefail
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || { echo "Run with: sudo ./capture.sh"; exit 1; }
command -v tshark >/dev/null || { echo "tshark missing: sudo apt install -y tshark"; exit 1; }
mkdir -p captures logs
LOG=logs/tshark.log; : > "$LOG"
TMP=/tmp/netshop-cap; rm -rf "$TMP"; mkdir -p "$TMP"; chmod 777 "$TMP"
SERVER=10.10.3.10
IF=veth-b
DUR=${DUR:-12}      # seconds each capture runs

ns() { local n=$1; shift; ip netns exec "$n" "$@"; }

capture() {   # capture <file> <capture-filter> <command...>
  local file=$1 filter=$2; shift 2
  ip netns exec buyer tshark -i "$IF" -f "$filter" -a duration:"$DUR" -F pcapng -w "$TMP/$file" >>"$LOG" 2>&1 &
  local tpid=$!
  sleep 3                       # let tshark start listening
  "$@" >/dev/null 2>&1
  wait "$tpid"                  # tshark stops by itself after $DUR seconds
  if [[ -s "$TMP/$file" ]]; then
    cp "$TMP/$file" "captures/$file"
    echo "  captures/$file   ($(tshark -r "captures/$file" 2>/dev/null | wc -l) packets)"
  else
    echo "  FAILED: $file was not written. Last lines of $LOG:"; tail -5 "$LOG"
  fi
}

./impair.sh clear >/dev/null
./start_services.sh || exit 1

echo "1. ICMP echo"
capture 01_icmp_ping.pcapng "icmp" ns buyer ping -c 4 "$SERVER"

echo "2. TCP handshake + HTTP GET and POST"
capture 02_tcp_handshake_http.pcapng "tcp port 3000" bash -c "
  ip netns exec buyer curl -s http://$SERVER:3000/api/products
  ip netns exec buyer curl -s -X POST -H 'Content-Type: application/json' -d '{\"product_id\":1,\"qty\":1}' http://$SERVER:3000/api/order"

echo "3. WebSocket upgrade + chat frames"
capture 03_websocket_chat.pcapng "tcp port 3000" ns buyer node app/chat-client.js 5 "$SERVER"

echo "4. TCP retransmissions under C3 (5% loss each way)"
./impair.sh C3 >/dev/null
capture 04_tcp_retransmissions_C3.pcapng "tcp port 5201" ns buyer iperf3 -c "$SERVER" -t 6
./impair.sh clear >/dev/null

./stop_services.sh >/dev/null
chown -R "${SUDO_USER:-root}:" captures logs 2>/dev/null
echo
echo "Done. Open in Wireshark. Port 3000 is not decoded as HTTP by default:"
echo "  Analyze > Decode As... > TCP port 3000 > HTTP"
echo "Text version for screenshots (no GUI):"
echo "  tshark -r captures/02_tcp_handshake_http.pcapng -d tcp.port==3000,http"
echo "  tshark -r captures/04_tcp_retransmissions_C3.pcapng -Y tcp.analysis.retransmission"

#!/usr/bin/env bash
# run_experiments.sh - measures every metric under every condition, RUNS times each,
# and appends one CSV row per run to results/results.csv.
#
#   sudo ./run_experiments.sh                  # all conditions, 3 runs  (~15-20 min)
#   sudo CONDITIONS="C1 C3" RUNS=1 ./run_experiments.sh    # quick test
#   sudo RESET=1 ./run_experiments.sh          # delete old results first
#
# Metrics per run
#   ping_avg_ms     average ping RTT            ping_loss_pct   ping packet loss
#   http_mean_ms    mean curl total time (new TCP connection + GET /api/products)
#   chat_mean_ms    mean WebSocket chat round trip (connection already open)
#   throughput_mbps iperf3 receiver bitrate, 10 s, buyer -> server
#   retrans_app     TCP retransmitted segments (nstat) during the HTTP + chat tests
#   retrans_iperf   TCP retransmitted segments (nstat) during the iperf3 test
set -uo pipefail
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || { echo "Run with: sudo ./run_experiments.sh"; exit 1; }

CONDITIONS=${CONDITIONS:-"C1 C2 C3 D2 D3"}
RUNS=${RUNS:-3}
PING_COUNT=${PING_COUNT:-50}
HTTP_N=${HTTP_N:-20}
CHAT_N=${CHAT_N:-50}
IPERF_T=${IPERF_T:-10}
SERVER=10.10.3.10
CSV=results/results.csv

mkdir -p results logs
[[ "${RESET:-0}" == "1" ]] && rm -f "$CSV"
[[ -f "$CSV" ]] || echo "condition,run,ping_avg_ms,ping_loss_pct,http_mean_ms,chat_mean_ms,throughput_mbps,retrans_app,retrans_iperf" > "$CSV"

ns() { local n=$1; shift; ip netns exec "$n" "$@"; }

# total TCP retransmitted segments seen by the buyer and server namespaces
retrans() {
  local total=0 v n
  for n in buyer server; do
    v=$(ns "$n" nstat -az TcpRetransSegs 2>/dev/null | awk '/TcpRetransSegs/{print $2}')
    total=$(( total + ${v:-0} ))
  done
  echo "$total"
}

cleanup() { ./impair.sh clear >/dev/null 2>&1; ./stop_services.sh >/dev/null 2>&1; }
trap cleanup EXIT

./impair.sh clear >/dev/null
./start_services.sh || exit 1

for cond in $CONDITIONS; do
  ./impair.sh "$cond" || { echo "bad condition: $cond"; exit 1; }
  for run in $(seq 1 "$RUNS"); do
    echo "== $cond  run $run/$RUNS"
    sleep 2

    # 1. ping
    out=$(ns buyer ping -c "$PING_COUNT" -i 0.2 -q "$SERVER" 2>&1)
    ping_loss=$(echo "$out" | sed -n 's/.* \([0-9.]*\)% packet loss.*/\1/p')
    ping_avg=$(echo "$out" | awk -F'/' '/^rtt/{print $5}')

    r0=$(retrans)
    # 2. HTTP latency: each curl opens a new TCP connection
    http_ms=$(for _ in $(seq 1 "$HTTP_N"); do
        ns buyer curl -s -o /dev/null --max-time 30 -w '%{time_total}\n' "http://$SERVER:3000/api/products"
      done | awk '{s+=$1; n++} END{ if(n) printf "%.3f", s/n*1000; else print "NaN" }')

    # 3. chat latency over one open WebSocket
    chat_ms=$(ns buyer node app/chat-client.js "$CHAT_N" "$SERVER" 2>&1 | sed -n 's/.*chat_mean_ms=\([0-9.]*\).*/\1/p')
    r1=$(retrans)

    # 4. throughput
    j=$(ns buyer iperf3 -c "$SERVER" -t "$IPERF_T" -J 2>/dev/null)
    thr=$(echo "$j" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(round(d["end"]["sum_received"]["bits_per_second"]/1e6,3))' 2>/dev/null)
    r2=$(retrans)

    row="$cond,$run,${ping_avg:-NaN},${ping_loss:-NaN},${http_ms:-NaN},${chat_ms:-NaN},${thr:-NaN},$((r1-r0)),$((r2-r1))"
    echo "   $row"
    echo "$row" >> "$CSV"
  done
done

echo "Done. Raw results: $CSV   Next: python3 analyze.py"

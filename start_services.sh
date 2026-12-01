#!/usr/bin/env bash
# start_services.sh - starts the shop (port 3000) and the iperf3 server (port 5201)
# inside the "server" namespace, in the background.
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || { echo "Run with: sudo ./start_services.sh"; exit 1; }
ip netns list | grep -qw server || { echo "Namespaces missing. Run: sudo ./setup.sh"; exit 1; }
mkdir -p logs

./stop_services.sh >/dev/null 2>&1      # never run two copies
ip netns exec server node app/server.js > logs/server.log 2>&1 &
ip netns exec server iperf3 -s > logs/iperf3-server.log 2>&1 &

# wait until the shop answers a request coming from the buyer room
for i in $(seq 1 20); do
  if ip netns exec buyer curl -s -o /dev/null --max-time 2 http://10.10.3.10:3000/api/products; then
    echo "Services up: shop on 10.10.3.10:3000, iperf3 on 10.10.3.10:5201"
    exit 0
  fi
  sleep 0.5
done
echo "Shop did not start. See logs/server.log"; cat logs/server.log; exit 1

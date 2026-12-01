#!/usr/bin/env bash
# demo.sh - live demo for the instructor. Press Enter to move between steps.
#   sudo ./demo.sh
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || { echo "Run with: sudo ./demo.sh"; exit 1; }
SERVER=10.10.3.10
ns() { local n=$1; shift; ip netns exec "$n" "$@"; }
step() { echo; echo "=================== $1"; read -r -p "(Enter to run) " _; }

trap './impair.sh clear >/dev/null 2>&1; ./stop_services.sh >/dev/null 2>&1' EXIT

# the four numbers we show before and after each impairment
show_numbers() {
  echo "--- ping (20 packets)"
  ns buyer ping -c 20 -i 0.2 -q $SERVER | tail -2
  echo "--- HTTP: GET /api/products (curl total time, 5 requests)"
  for _ in 1 2 3 4 5; do
    ns buyer curl -s -o /dev/null -w '%{time_total} s\n' http://$SERVER:3000/api/products
  done
  echo "--- chat: 20 messages over one WebSocket"
  ns buyer node app/chat-client.js 20 $SERVER
}

step "0. Build the network (4 namespaces, 3 veth links, static routes)"
./setup.sh

step "1. Routes and forwarding in each device"
for n in buyer r1 r2 server; do echo "--- $n"; ns $n ip route; done
echo "--- ip_forward on the routers"
ns r1 sysctl net.ipv4.ip_forward; ns r2 sysctl net.ipv4.ip_forward

step "2. Traceroute: buyer -> server must show R1, R2, server"
ns buyer traceroute -n $SERVER

step "3. Start the shop (port 3000) and iperf3 server (port 5201)"
./start_services.sh

step "4. Normal network: buyer browses, orders, chats"
ns buyer curl -s http://$SERVER:3000/api/products; echo
ns buyer curl -s -X POST -H 'Content-Type: application/json' -d '{"product_id":1,"qty":1}' http://$SERVER:3000/api/order; echo
show_numbers

step "5. Apply D2: 100 ms delay each way + 10 Mbit limit"
./impair.sh D2
ns r1 tc qdisc show dev veth-r1b
show_numbers

step "6. Apply C3: 20 ms delay, 5% loss each way, 10 Mbit limit"
./impair.sh C3
show_numbers

step "7. Throughput under the 10 Mbit limit (C1), then without it"
./impair.sh C1
ns buyer iperf3 -c $SERVER -t 5 | tail -4
./impair.sh clear
ns buyer iperf3 -c $SERVER -t 5 | tail -4

step "8. Back to normal: remove impairment and repeat"
./impair.sh clear
show_numbers

echo; echo "Demo finished."

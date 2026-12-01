# Screenshots

Evidence for the Network-Aware Chat-Enabled Online Shopping System.
Every image is in `docs/screenshots/`. Each entry gives the command used and what it proves.

## 1. Topology and connectivity

### 1.1 Topology build and traceroute
Command: `sudo ./setup.sh`

![setup.sh output: three OK lines and traceroute via 10.10.1.1, 10.10.2.2, 10.10.3.10](docs/screenshots/01-topology-setup.png)

Caption: Buyer reaches the server through R1 and R2; traceroute shows all three hops.

### 1.2 Addresses
Commands: `sudo ip netns list`, `sudo ip netns exec buyer ip addr`, `sudo ip netns exec server ip addr`

![Namespaces and IP addresses](docs/screenshots/02-addresses.png)

Caption: Four namespaces; buyer 10.10.1.10/24 and server 10.10.3.10/24.

### 1.3 Routes and forwarding
Commands: `ip route` in each namespace, `sysctl net.ipv4.ip_forward` in r1 and r2

![Static routes and ip_forward=1](docs/screenshots/03-routes-forwarding.png)

Caption: Static routes on every device; both routers forward packets (ip_forward = 1).

## 2. Application (proof of concept)

### 2.1 HTTP shop API
Commands: `sudo ./start_services.sh`, then `curl` GET /api/products and POST /api/order from the buyer

![HTTP GET products and POST order from the buyer](docs/screenshots/04-http-proof.png)

Caption: HTTP request from the buyer crosses both routers and the server replies.

### 2.2 Chat baseline
Commands: `sudo ip netns exec buyer node app/chat-client.js 20`, `cat logs/server.log`

![Chat client mean round trip and server log](docs/screenshots/05-chat-baseline.png)

Caption: WebSocket chat works; baseline round trip with no impairment.

## 3. Impairments

### 3.1 netem and tbf on both directions
Commands: `sudo ./impair.sh C2`, `tc qdisc show` on r1 (veth-r1b) and r2 (veth-r2a)

![tc qdisc show on r1 and r2](docs/screenshots/06-qdisc-C2.png)

Caption: Delay, loss and the 10 Mbit limit are applied on both sides of the R1-R2 link.

### 3.2 Ping baseline
Commands: `sudo ./impair.sh clear`, `ping -c 10 10.10.3.10` from the buyer

![Ping with no impairment](docs/screenshots/07-ping-baseline.png)

Caption: About 0.1 ms RTT without impairment.

### 3.3 Ping with delay
Commands: `sudo ./impair.sh C1`, same ping

![Ping under C1](docs/screenshots/08-ping-delay.png)

Caption: About 40 ms RTT: 20 ms in each direction.

### 3.4 Ping with loss
Commands: `sudo ./impair.sh C3`, `ping -c 200 -i 0.2 10.10.3.10`

![Ping loss under C3](docs/screenshots/09-ping-loss.png)

Caption: About 10% round-trip loss from 5% loss in each direction.

### 3.5 Throughput with the 10 Mbit limit
Commands: `sudo ./impair.sh C1`, `iperf3 -c 10.10.3.10 -t 10` from the buyer

![iperf3 under C1](docs/screenshots/10-iperf-capped.png)

Caption: Receiver throughput about 9 Mbit/s, close to the 10 Mbit/s cap.

### 3.6 Throughput without a limit
Commands: `sudo ./impair.sh clear`, same iperf3

![iperf3 without impairment](docs/screenshots/11-iperf-uncapped.png)

Caption: Tens of Gbit/s: the limit is what holds C1 near 10 Mbit/s.

## 4. Packet captures (Wireshark)

### 4.1 Capture files
Commands: `sudo ./capture.sh`, `ls -l captures/`

![The four .pcapng files](docs/screenshots/12-captures-list.png)

### 4.2 ICMP
File: `captures/01_icmp_ping.pcapng`, filter `icmp`

![ICMP echo request and reply](docs/screenshots/13-wireshark-icmp.png)

Caption: Echo request and echo reply.

### 4.3 TCP three-way handshake
File: `captures/02_tcp_handshake_http.pcapng`, filter `tcp.flags.syn==1 or tcp.flags.fin==1`

![SYN, SYN-ACK, ACK](docs/screenshots/14-wireshark-handshake.png)

Caption: SYN, SYN-ACK, ACK before any HTTP data.

### 4.4 HTTP exchange
Same file, Decode As TCP 3000 = HTTP, filter `http`

![HTTP GET and 200 OK](docs/screenshots/15-wireshark-http.png)

Caption: GET /api/products with 200 OK, and POST /api/order.

### 4.5 WebSocket upgrade
File: `captures/03_websocket_chat.pcapng`, Decode As TCP 3000 = HTTP, filter `http`

![Upgrade: websocket and 101 Switching Protocols](docs/screenshots/16-wireshark-ws-upgrade.png)

Caption: HTTP request with Upgrade: websocket, answered by 101 Switching Protocols.

### 4.6 Chat frames
Same file, filter `websocket`

![WebSocket chat frames](docs/screenshots/17-wireshark-ws-frames.png)

Caption: Chat messages travel as WebSocket frames on the same TCP connection.

### 4.7 TCP retransmissions under 5% loss
File: `captures/04_tcp_retransmissions_C3.pcapng`, filter `tcp.analysis.retransmission`

![TCP retransmissions under C3](docs/screenshots/18-wireshark-retrans.png)

Caption: Lost segments are detected and sent again by TCP.

## 5. Experiments

### 5.1 Experiment run
Command: `sudo ./run_experiments.sh`

![run_experiments.sh output](docs/screenshots/19-experiment-run.png)

### 5.2 Mean and standard deviation
Command: `python3 analyze.py`

![Summary table, mean ± std dev](docs/screenshots/20-summary-table.png)

### 5.3 Charts
Files: `results/*.png`

![Charts, one per metric](docs/screenshots/21-charts.png)

## 6. Live demo

Command: `sudo ./demo.sh`

![demo.sh](docs/screenshots/22-demo.png)

---

### How to fill this file
1. `mkdir -p ~/netshop/docs/screenshots`
2. Take each screenshot and save it into that folder with the exact file name shown in the `![...](...)` line above.
3. Open this file in VS Code and press `Ctrl+Shift+V`: every image that shows is in the right place; a broken image means the file name or path is wrong.

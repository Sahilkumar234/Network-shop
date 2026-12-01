# Network-Aware Chat-Enabled Online Shopping System

A small shop (REST API + real-time chat) running over a routed network built from Linux
network namespaces. We add delay, loss and a bandwidth limit on the R1-R2 link and measure
how HTTP and WebSocket traffic react.

```
buyer 10.10.1.10/24 --[10.10.1.0/24]-- r1 --[10.10.2.0/30]-- r2 --[10.10.3.0/24]-- server 10.10.3.10/24
                                          (netem + tbf here)                      :3000 shop+chat  :5201 iperf3
```
Architecture diagram: `docs/architecture.png`.

## Requirements
Ubuntu 22.04/24.04 (a VirtualBox VM is fine; WSL2 usually lacks `netem`), root access, Node.js 18+.

```bash
sudo apt update
sudo apt install -y iproute2 traceroute iperf3 tshark curl nodejs npm sqlite3 \
                    python3-pandas python3-matplotlib
sudo modprobe sch_netem && echo "netem ok"      # if this fails: sudo apt install linux-modules-extra-$(uname -r)
cd app && npm install express socket.io socket.io-client better-sqlite3@11 && cd ..
chmod +x *.sh
```
(If `better-sqlite3` fails to build: `sudo apt install -y build-essential python3`, then retry.)

## Reproduce everything (run from the project folder)
Namespaces vanish on reboot, so always start with step 1.

| Step | Command | What it does |
|---|---|---|
| 1 | `sudo ./setup.sh` | Builds buyer/r1/r2/server, veth links, IPs, static routes, ip_forward; runs ping + traceroute (expect 10.10.1.1, 10.10.2.2, 10.10.3.10) |
| 2 | `sudo ./start_services.sh` | Starts the shop (:3000) and iperf3 server (:5201) in the server namespace |
| 3 | `sudo ip netns exec buyer curl -s http://10.10.3.10:3000/api/products` | HTTP test |
| 4 | `sudo ip netns exec buyer node app/chat-client.js 20` | Chat test: prints mean round trip |
| 5 | `sudo ./impair.sh C3` ... `sudo ./impair.sh clear` | Apply / remove a condition (C1, C2, C3, D2, D3) |
| 6 | `sudo ./capture.sh` | Writes 4 `.pcapng` files to `captures/` |
| 7 | `sudo ./run_experiments.sh` | All conditions x 3 runs -> `results/results.csv` (about 15-20 min) |
| 8 | `python3 analyze.py` | Mean and std dev table + one chart per metric in `results/` |
| 9 | `sudo ./demo.sh` | Live demo |
| - | `sudo ./stop_services.sh`, `sudo ./teardown.sh` | Stop the services / delete the namespaces |

## Network conditions
Applied by `impair.sh` on **both** sides of the R1-R2 link (`veth-r1b` in r1 and `veth-r2a` in r2),
so requests and replies are both impaired. netem acts only on traffic *leaving* an interface, hence
the two interfaces. Consequences: a ping RTT is about 2x the configured delay, and ping loss is about
1-(1-p)^2 (5% each way gives roughly 9.75%). `tbf` caps the rate at 10 Mbit/s under netem.

| Condition | Delay (each way) | Loss (each way) | Rate |
|---|---|---|---|
| C1 (= D1) | 20 ms | 0% | 10 Mbit/s |
| C2 | 20 ms | 2% | 10 Mbit/s |
| C3 | 20 ms | 5% | 10 Mbit/s |
| D2 | 100 ms | 0% | 10 Mbit/s |
| D3 | 200 ms | 0% | 10 Mbit/s |

## Metrics (per run, in `results/results.csv`)
| Column | Tool | Meaning |
|---|---|---|
| ping_avg_ms, ping_loss_pct | ping, 50 packets, 0.2 s apart | ICMP RTT and loss |
| http_mean_ms | curl, 20 requests | Mean total time of GET /api/products, each on a new TCP connection |
| chat_mean_ms | app/chat-client.js, 50 messages | Mean WebSocket round trip on an open connection |
| throughput_mbps | iperf3, 10 s | **Receiver** bitrate buyer -> server |
| retrans_app, retrans_iperf | nstat TcpRetransSegs | TCP retransmitted segments (buyer + server namespaces) during the HTTP/chat tests and the iperf3 test |

Standard deviation is the sample standard deviation (n-1) over the runs of each condition.

## Captures (`captures/`)
| File | Shows |
|---|---|
| 01_icmp_ping.pcapng | ICMP echo request/reply |
| 02_tcp_handshake_http.pcapng | TCP SYN, SYN-ACK, ACK; HTTP GET + 200; POST + 200; FIN |
| 03_websocket_chat.pcapng | HTTP Upgrade, 101 Switching Protocols, WebSocket/Socket.IO frames |
| 04_tcp_retransmissions_C3.pcapng | iperf3 under 5% loss; filter `tcp.analysis.retransmission` |

Wireshark does not decode port 3000 as HTTP by default: *Analyze > Decode As... > TCP port 3000 > HTTP*.
Useful filters: `tcp.flags.syn==1`, `http`, `http.response.code==101`, `websocket`, `tcp.analysis.retransmission`.
`SCREENSHOTS.md` lists every screenshot to take.

## Known limitations (say these in the report)
- Everything runs in one VM: CPU scheduling adds jitter (occasional RTT spikes), so mean and std dev are noisy; compare with the minimum/median too.
- Without impairment the virtual link carries tens of Gbit/s and can drop packets when saturated, so we only report throughput under the 10 Mbit/s limit.
- Loss is random, so each run differs; that is why each condition is run at least 3 times.

## Team
| Member | Role |
|---|---|
| Member 1 | Network topology, impairments (setup.sh, impair.sh) |
| Member 2 | Application (server, chat client, SQLite) |
| Member 3 | Measurement and analysis (run_experiments.sh, captures, analyze.py) |

(Replace with real names; the proposal listed only two roles.)

## AI-use disclosure
See `AI_DISCLOSURE.md`.

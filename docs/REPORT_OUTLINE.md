# Technical report outline (6-10 pages)

1. **Introduction (0.5 p)**: question: how do loss, delay and low bandwidth affect HTTP vs WebSocket chat?
2. **Design (1.5 p)**: `architecture.png`; subnets, IPs, ports 3000/5201, routers, protocol flows; why namespaces + veth; static routes; ip_forward; roles of each team member.
3. **Application (1 p)**: REST endpoints, SQLite tables, Socket.IO chat, why WebSocket transport is forced in the client.
4. **Impairment method (1 p)**: netem (delay, loss) + tbf (10 Mbit) on both sides of R1-R2; why both directions (RTT = 2x delay; loss about 1-(1-p)^2); table of C1, C2, C3, D2, D3.
5. **Protocol evidence (1.5 p)**: annotated Wireshark shots: ICMP, TCP handshake, HTTP, WebSocket upgrade (101), chat frames, retransmissions under C3.
6. **Experiments (2 p)**: metric definitions, number of runs, `results/summary.md` table, one chart per metric.
7. **Analysis (1.5 p)**: explain WHY. Examples to check against your own data: HTTP pays several RTTs per fresh connection (handshake + request) while an open WebSocket pays about one; loss triggers TCP retransmission timeouts and hits HTTP with its short connections hard (lost SYN = 1 s wait); throughput falls under loss because TCP shrinks its window; throughput under D2/D3 is limited by the window / RTT.
8. **Limitations (0.5 p)**: single VM jitter, virtual link, only 3 runs, random loss, impairments in both directions.
9. **Conclusion (0.25 p)**
10. **AI-use disclosure** (from `AI_DISCLOSURE.md`)

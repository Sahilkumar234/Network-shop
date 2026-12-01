# AI-use disclosure

**Tool:** Claude (Anthropic), used through the claude.ai chat interface, November 2026.

**What the AI did**
- Explained the concepts (network namespaces, veth, routing, netem/tbf, TCP retransmission, HTTP vs WebSocket).
- Drafted code and scripts: `setup.sh`, `teardown.sh`, `impair.sh`, the Express/Socket.IO/SQLite server, the chat client, `start_services.sh`, `run_experiments.sh`, `capture.sh`, `demo.sh`, `analyze.py`, the architecture diagram script, and the README.
- Helped interpret our measured outputs (for example why ping RTT is about twice the one-way delay, and why loss over two directions is about 10% rather than 5%).

**What we did ourselves** (edit this list so it is true for your team)
- Set up the Ubuntu VM and ran every command and script.
- Built and tested the topology step by step; confirmed traceroute shows 10.10.1.1, 10.10.2.2, 10.10.3.10.
- Ran all experiments and captures, took the screenshots, and checked the results.
- Wrote the analysis and conclusions in the report in our own words.

**Verification:** AI-written code was run and tested by us. Where AI output was wrong or incomplete it was corrected (example: the first loss estimate; the explanation that iperf3 sender bitrate is not the real throughput).

**Limits:** AI suggestions were not accepted without running them. All measurements in this report come from our own runs.

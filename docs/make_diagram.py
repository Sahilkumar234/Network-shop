#!/usr/bin/env python3
"""Draws docs/architecture.png  (python3 docs/make_diagram.py; needs python3-matplotlib)"""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch

fig, ax = plt.subplots(figsize=(15, 7))
ax.set_xlim(0, 15); ax.set_ylim(0, 7); ax.axis("off")

def box(x, y, w, h, title, lines, fc):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.04", fc=fc, ec="#333", lw=1.4))
    ax.text(x + w / 2, y + h - 0.28, title, ha="center", va="top", fontsize=12, weight="bold")
    ax.text(x + w / 2, y + h - 0.75, "\n".join(lines), ha="center", va="top", fontsize=9.5, linespacing=1.5)

W, H, Y = 2.5, 2.3, 2.6
box(0.2, Y, W, H, "buyer namespace", ["Node client / curl / ping", "veth-b: 10.10.1.10/24", "gateway 10.10.1.1"], "#e8f0fe")
box(4.2, Y, W, H, "r1 (router)", ["veth-r1a: 10.10.1.1/24", "veth-r1b: 10.10.2.1/30", "ip_forward=1", "route 10.10.3.0/24 via 10.10.2.2"], "#fff4e0")
box(8.2, Y, W, H, "r2 (router)", ["veth-r2a: 10.10.2.2/30", "veth-r2b: 10.10.3.1/24", "ip_forward=1", "route 10.10.1.0/24 via 10.10.2.1"], "#fff4e0")
box(12.2, Y, W, H, "server namespace", ["veth-s: 10.10.3.10/24", "Express + Socket.IO :3000", "SQLite (shop.db)", "iperf3 server :5201", "gateway 10.10.3.1"], "#e6f4ea")

mid = Y + H / 2
for x1, x2 in [(2.7, 4.2), (6.7, 8.2), (10.7, 12.2)]:
    ax.plot([x1, x2], [mid, mid], color="#333", lw=2.2)
ax.text(3.45, mid + 0.18, "veth", ha="center", fontsize=8)
ax.text(3.45, mid - 0.35, "10.10.1.0/24", ha="center", fontsize=9, weight="bold")
ax.text(7.45, mid - 0.35, "10.10.2.0/30", ha="center", fontsize=9, weight="bold")
ax.text(11.45, mid - 0.35, "10.10.3.0/24", ha="center", fontsize=9, weight="bold")
ax.text(7.45, mid + 0.18, "veth", ha="center", fontsize=8)

# impairment marker on the R1-R2 link
ax.add_patch(FancyBboxPatch((5.85, 5.3), 3.2, 0.85, boxstyle="round,pad=0.04", fc="#fde8e8", ec="#b3261e", lw=1.4))
ax.text(7.45, 5.72, "Impairment on R1-R2 link (both directions)\nnetem: delay + loss    tbf: 10 Mbit/s", ha="center", va="center", fontsize=9)
ax.annotate("", xy=(7.45, mid + 0.05), xytext=(7.45, 5.3), arrowprops=dict(arrowstyle="->", color="#b3261e", lw=1.4))

# protocol flows
flows = [
    ("ICMP echo (ping, traceroute)", 1.85, "#555"),
    ("HTTP over TCP :3000  (GET /api/products, POST /api/order)", 1.40, "#1a56c4"),
    ("WebSocket (Socket.IO): HTTP Upgrade -> 101 -> frames, TCP :3000", 0.95, "#0f7b3f"),
    ("iperf3 over TCP :5201 (throughput test)", 0.50, "#8a4b00"),
]
for text, y, col in flows:
    ax.annotate("", xy=(13.4, y), xytext=(1.45, y), arrowprops=dict(arrowstyle="<->", color=col, lw=1.8))
    ax.text(7.45, y + 0.07, text, ha="center", va="bottom", fontsize=9, color=col, weight="bold")

ax.text(0.2, 6.9, "Network-Aware Chat-Enabled Online Shopping System - architecture", fontsize=13, weight="bold", va="top")
fig.savefig("docs/architecture.png", dpi=160, bbox_inches="tight")
print("wrote docs/architecture.png")

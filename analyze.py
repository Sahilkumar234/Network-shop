#!/usr/bin/env python3
"""analyze.py - turns results/results.csv into mean and standard deviation per
condition, a markdown table for the report, and one chart per metric.

    python3 analyze.py

Standard deviation is the SAMPLE standard deviation (n-1), which is pandas' default.
Charts need matplotlib:  sudo apt install -y python3-matplotlib   (tables work without it)
"""
import sys
import pandas as pd

CSV = "results/results.csv"
ORDER = ["C1", "C2", "C3", "D2", "D3"]
LABEL = {"C1": "C1\n20 ms, 0%", "C2": "C2\n20 ms, 2%", "C3": "C3\n20 ms, 5%",
         "D2": "D2\n100 ms, 0%", "D3": "D3\n200 ms, 0%"}
METRICS = [  # column, title, y-axis label
    ("ping_avg_ms",     "Ping RTT",                      "ms"),
    ("ping_loss_pct",   "Ping packet loss",              "%"),
    ("http_mean_ms",    "HTTP latency (curl, new TCP connection)", "ms"),
    ("chat_mean_ms",    "Chat round-trip (WebSocket)",   "ms"),
    ("throughput_mbps", "Throughput (iperf3, receiver)", "Mbit/s"),
    ("retrans_app",     "TCP retransmissions (HTTP + chat tests)", "segments"),
    ("retrans_iperf",   "TCP retransmissions (iperf3 test)",       "segments"),
]

df = pd.read_csv(CSV)
df = df[df["condition"].isin(ORDER)]
if df.empty:
    sys.exit(f"No rows for {ORDER} in {CSV}")

cols = [m[0] for m in METRICS]
g = df.groupby("condition")[cols]
mean = g.mean().reindex([c for c in ORDER if c in df["condition"].values])
std = g.std().reindex(mean.index)          # sample std; NaN if only 1 run
runs = g.size().reindex(mean.index)

# long summary CSV
summary = pd.concat({"mean": mean, "std": std}, axis=1)
summary.insert(0, "runs", runs)
summary.to_csv("results/summary.csv", float_format="%.3f")

# markdown table: "mean ± std" per cell
lines = ["| Condition | Runs | " + " | ".join(f"{t} ({u})" for _, t, u in METRICS) + " |",
         "|---|---|" + "---|" * len(METRICS)]
for c in mean.index:
    cells = []
    for col, _, _ in METRICS:
        m, s = mean.loc[c, col], std.loc[c, col]
        cells.append(f"{m:.2f} ± {s:.2f}" if pd.notna(s) else f"{m:.2f}")
    lines.append(f"| {c} | {runs[c]} | " + " | ".join(cells) + " |")
open("results/summary.md", "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
print("\nWrote results/summary.csv and results/summary.md")

# charts
try:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
except ImportError:
    sys.exit("matplotlib missing - run: sudo apt install -y python3-matplotlib")

BAR, INK, GRID = "#2a6fdb", "#222222", "#dddddd"
for col, title, unit in METRICS:
    fig, ax = plt.subplots(figsize=(7, 4))
    x = range(len(mean.index))
    err = std[col].fillna(0)
    ax.bar(x, mean[col], yerr=err, capsize=5, color=BAR, width=0.55,
           error_kw={"ecolor": INK, "elinewidth": 1.2})
    for i, c in enumerate(mean.index):          # the mean on top of each bar
        ax.annotate(f"{mean.loc[c, col]:.1f}", (i, mean.loc[c, col] + err[c]),
                    ha="center", va="bottom", fontsize=9, color=INK,
                    xytext=(0, 3), textcoords="offset points")
    ax.set_xticks(list(x))
    ax.set_xticklabels([LABEL[c] for c in mean.index], fontsize=9)
    ax.set_ylabel(unit)
    ax.set_title(f"{title}  (mean ± std dev, {int(runs.min())}+ runs)", fontsize=11, color=INK)
    ax.set_ylim(bottom=0)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    fig.tight_layout()
    fig.savefig(f"results/{col}.png", dpi=150)
    plt.close(fig)
print("Wrote one PNG per metric in results/")

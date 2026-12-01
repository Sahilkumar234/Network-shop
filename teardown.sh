#!/usr/bin/env bash
# teardown.sh - removes everything setup.sh created
if [[ $EUID -ne 0 ]]; then echo "Run with: sudo ./teardown.sh"; exit 1; fi
for ns in buyer r1 r2 server; do ip netns del "$ns" 2>/dev/null || true; done
echo "Topology removed."

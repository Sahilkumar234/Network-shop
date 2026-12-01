#!/usr/bin/env bash
# stop_services.sh - stops everything running inside the "server" namespace
[[ $EUID -eq 0 ]] || { echo "Run with: sudo ./stop_services.sh"; exit 1; }
pids=$(ip netns pids server 2>/dev/null)
[[ -n "$pids" ]] && kill $pids 2>/dev/null
echo "Services stopped."

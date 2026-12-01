#!/usr/bin/env bash
# setup.sh - builds: buyer -- r1 -- r2 -- server
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "Run with: sudo ./setup.sh"; exit 1; fi

# start clean so the script can be re-run safely
for ns in buyer r1 r2 server; do ip netns del "$ns" 2>/dev/null || true; done

# 1. the four "rooms"
for ns in buyer r1 r2 server; do
  ip netns add "$ns"
  ip netns exec "$ns" ip link set lo up
done

# 2. the three "cables" (veth pairs)
ip link add veth-b   type veth peer name veth-r1a   # buyer  <-> r1
ip link add veth-r1b type veth peer name veth-r2a   # r1     <-> r2
ip link add veth-r2b type veth peer name veth-s     # r2     <-> server

# 3. plug each end into its room
ip link set veth-b   netns buyer
ip link set veth-r1a netns r1
ip link set veth-r1b netns r1
ip link set veth-r2a netns r2
ip link set veth-r2b netns r2
ip link set veth-s   netns server

# 4. IP addresses
ip netns exec buyer  ip addr add 10.10.1.10/24 dev veth-b
ip netns exec r1     ip addr add 10.10.1.1/24  dev veth-r1a
ip netns exec r1     ip addr add 10.10.2.1/30  dev veth-r1b
ip netns exec r2     ip addr add 10.10.2.2/30  dev veth-r2a
ip netns exec r2     ip addr add 10.10.3.1/24  dev veth-r2b
ip netns exec server ip addr add 10.10.3.10/24 dev veth-s


# 5. switch every interface on
ip netns exec buyer  ip link set veth-b up
ip netns exec r1     ip link set veth-r1a up
ip netns exec r1     ip link set veth-r1b up
ip netns exec r2     ip link set veth-r2a up
ip netns exec r2     ip link set veth-r2b up
ip netns exec server ip link set veth-s up

# 6. routers pass packets along
ip netns exec r1 sysctl -qw net.ipv4.ip_forward=1
ip netns exec r2 sysctl -qw net.ipv4.ip_forward=1

# 7. static routes (the signposts)
ip netns exec buyer  ip route add default via 10.10.1.1
ip netns exec r1     ip route add 10.10.3.0/24 via 10.10.2.2
ip netns exec r2     ip route add 10.10.1.0/24 via 10.10.2.1
ip netns exec server ip route add default via 10.10.3.1

echo "Topology built. Quick tests:"
ip netns exec buyer ping -c 2 -W 1 10.10.1.1  >/dev/null && echo "buyer -> r1     OK"
ip netns exec buyer ping -c 2 -W 1 10.10.2.2  >/dev/null && echo "buyer -> r2     OK"
ip netns exec buyer ping -c 2 -W 1 10.10.3.10 >/dev/null && echo "buyer -> server OK"
echo "Traceroute (expect 10.10.1.1, 10.10.2.2, 10.10.3.10):"
ip netns exec buyer traceroute -n -q 1 10.10.3.10

#!/usr/bin/env bash
# Test RTT: 20 ping, keluarkan min/avg/max/mdev + loss%
source "$(dirname "$0")/config.sh"
SCEN="$1"
OUT="$LOG_DIR/ping_${SCEN}.txt"
ping -c 20 -i 0.2 -W 2 "$HOST" 2>&1 | tee "$OUT" >/dev/null
# Parse
LINE_LOSS=$(grep -E "packet loss" "$OUT" | tail -1)
LINE_RTT=$(grep -E "rtt min/avg/max" "$OUT" | tail -1)
LOSS=$(echo "$LINE_LOSS" | grep -oE '[0-9.]+% packet loss' | grep -oE '[0-9.]+')
RTT_AVG=$(echo "$LINE_RTT" | awk -F'=' '{print $2}' | awk -F'/' '{print $2}')
RTT_MDEV=$(echo "$LINE_RTT" | awk -F'=' '{print $2}' | awk -F'/' '{print $4}' | awk '{print $1}')
echo "ping_avg_ms=${RTT_AVG:-NA} ping_mdev_ms=${RTT_MDEV:-NA} ping_loss_pct=${LOSS:-NA}"

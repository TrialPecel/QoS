#!/usr/bin/env bash
# Cek interface & qdisc awal (Bagian 7 modul)
source "$(dirname "$0")/config.sh"

OUT="$LOG_DIR/01_baseline_check.txt"
{
  echo "### Baseline check @ $(date -Iseconds)"
  echo ""
  echo "## Interface aktif (ip a)"
  ip -br a
  echo ""
  echo "## qdisc awal dev $DEV"
  tc qdisc show dev "$DEV"
  echo ""
  echo "## Service check"
  for svc in mosquitto nfs-server nginx; do
    printf "  - %-14s : %s\n" "$svc" "$(systemctl is-active $svc)"
  done
  echo ""
  echo "## Listening ports"
  ss -tlnp 2>/dev/null | grep -E ":(1883|2049|${HLS_PORT}|${RTSP_PORT})" || true
} | tee "$OUT"
echo ""
echo "Saved -> $OUT"

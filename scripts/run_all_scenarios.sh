#!/usr/bin/env bash
# Orkestrator utama: untuk tiap skenario -> apply tc -> jalankan semua test -> reset
# NOTE: tanpa `set -u` — beberapa variabel bisa jadi kosong saat parsing
# gagal (mis. NFS timeout). Kita prefer log terus daripada berhenti.
source "$(dirname "$0")/config.sh"
source "$(dirname "$0")/tc_helpers.sh"

# Default semua variabel yang akan di-eval, supaya kalau test script error
# kita tidak kena unbound variable.
ping_avg_ms=NA; ping_mdev_ms=NA; ping_loss_pct=NA
hls_startup_ms=NA; hls_total_ready_ms=NA; rtsp_surrogate_ms=NA
nfs_time_s=NA; nfs_rate=NA

SUMMARY_CSV="$RESULT_DIR/summary.csv"
SUMMARY_JSON="$RESULT_DIR/summary.json"

echo "scenario,desc,tc_rule,ping_avg_ms,ping_mdev_ms,ping_loss_pct,mqtt_q0,mqtt_q1,hls_startup_ms,hls_total_ready_ms,rtsp_surrogate_ms,nfs_time_s,nfs_rate" > "$SUMMARY_CSV"
echo "[" > "$SUMMARY_JSON"
FIRST=1

for entry in "${SCENARIOS[@]}"; do
  IFS='|' read -r NAME DESC RULE <<< "$entry"
  echo ""
  echo "============================================================"
  echo "  SKENARIO: $NAME — $DESC"
  echo "  tc rule : $RULE"
  echo "============================================================"

  tc_apply "$RULE"
  # simpan qdisc aktif
  tc_show | tee "$LOG_DIR/qdisc_${NAME}.txt"

  # Reset default per-iterasi
  ping_avg_ms=NA; ping_mdev_ms=NA; ping_loss_pct=NA
  hls_startup_ms=NA; hls_total_ready_ms=NA; rtsp_surrogate_ms=NA
  nfs_time_s=NA; nfs_rate=NA

  # 1) ping
  PING_LINE=$(bash "$(dirname "$0")/test_ping.sh" "$NAME")
  echo "  $PING_LINE"
  eval "$PING_LINE"

  # 2) MQTT
  MQTT_OUT=$(bash "$(dirname "$0")/test_mqtt.sh" "$NAME")
  echo "$MQTT_OUT"
  MQTT_Q0=$(echo "$MQTT_OUT" | grep '^mqtt_q0:' | sed 's/^mqtt_q0: //')
  MQTT_Q1=$(echo "$MQTT_OUT" | grep '^mqtt_q1:' | sed 's/^mqtt_q1: //')

  # 3) RTSP/HLS
  RH_LINE=$(bash "$(dirname "$0")/test_rtsp_hls.sh" "$NAME")
  echo "  $RH_LINE"
  eval "$RH_LINE"

  # 4) NFS
  NFS_LINE=$(bash "$(dirname "$0")/test_nfs.sh" "$NAME")
  echo "  $NFS_LINE"
  eval "$NFS_LINE"

  # Reset setelah tiap skenario (sesuai modul §20)
  tc_reset

  # Catat CSV
  # escape koma pada MQTT_Q0/Q1 (pakai ';')
  MQTT_Q0_S=$(echo "$MQTT_Q0" | tr ',' ';')
  MQTT_Q1_S=$(echo "$MQTT_Q1" | tr ',' ';')
  echo "$NAME,\"$DESC\",\"$RULE\",${ping_avg_ms},${ping_mdev_ms},${ping_loss_pct},\"$MQTT_Q0_S\",\"$MQTT_Q1_S\",${hls_startup_ms},${hls_total_ready_ms},${rtsp_surrogate_ms},${nfs_time_s},\"${nfs_rate}\"" >> "$SUMMARY_CSV"

  # JSON
  [[ $FIRST -eq 0 ]] && echo "," >> "$SUMMARY_JSON"
  FIRST=0
  cat >> "$SUMMARY_JSON" <<EOF
  {
    "scenario": "$NAME",
    "desc": "$DESC",
    "tc_rule": "$RULE",
    "ping_avg_ms": "${ping_avg_ms}",
    "ping_mdev_ms": "${ping_mdev_ms}",
    "ping_loss_pct": "${ping_loss_pct}",
    "mqtt_q0": "$MQTT_Q0_S",
    "mqtt_q1": "$MQTT_Q1_S",
    "hls_startup_ms": "${hls_startup_ms}",
    "hls_total_ready_ms": "${hls_total_ready_ms}",
    "rtsp_surrogate_ms": "${rtsp_surrogate_ms}",
    "nfs_time_s": "${nfs_time_s}",
    "nfs_rate": "${nfs_rate}"
  }
EOF

  # Screenshot qdisc show (teks rendered ke .png via imagemagick kalau ada)
  if command -v convert >/dev/null 2>&1; then
    convert -size 900x200 xc:white -font "DejaVu-Sans-Mono" -pointsize 14 \
            -draw "text 10,30 'tc qdisc show dev $DEV — $NAME'" \
            -draw "text 10,60 '$(tc qdisc show dev $DEV | tr '\n' ' ' | head -c 200)'" \
            "$SCREEN_DIR/p8_tc_${NAME}.png" 2>/dev/null || true
  fi
done

echo "]" >> "$SUMMARY_JSON"

echo ""
echo "=== Generate tabel markdown ==="
python3 "$(dirname "$0")/generate_table.py"

echo ""
echo "=== Selesai. Artefak: ==="
ls -la "$RESULT_DIR"
echo ""
echo "Tabel: $REPO_ROOT/docs/p8_measurement_table.md"

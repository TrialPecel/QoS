#!/usr/bin/env bash
# Konfigurasi global Modul 8 — QoS (Fedora 44 adaptation)

# Interface yang akan dikenai tc netem.
# Pakai 'lo' untuk single-host testing (akurat & aman).
# Ganti ke 'wlp4s0' atau interface nyata jika uji multi-mesin.
export DEV="${DEV:-lo}"

# Host target untuk semua layanan (loopback single-host)
export HOST="127.0.0.1"

# MQTT
export MQTT_PORT=1883
export MQTT_TOPIC="p8/attendance"
export MQTT_EVENTS=20

# RTSP / HLS
export RTSP_PORT=8554
# Port 8080 dipilih karena sudah termasuk http_port_t di SELinux Fedora
# (tidak perlu `semanage port -a`).
export HLS_PORT=8080
export HLS_PATH="/srv/hls_p8"
export HLS_PLAYLIST="http://127.0.0.1:${HLS_PORT}/stream.m3u8"

# NFS
export NFS_EXPORT_DIR="/srv/nfs_p8"
export NFS_MOUNT_DIR="/mnt/nas_p8"
export NFS_TEST_FILE="${NFS_MOUNT_DIR}/test.bin"
export NFS_TEST_SIZE_MB=100

# Lokasi repo
export REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export LOG_DIR="${REPO_ROOT}/logs"
export RESULT_DIR="${REPO_ROOT}/results"
export SCREEN_DIR="${REPO_ROOT}/screenshots"

mkdir -p "$LOG_DIR" "$RESULT_DIR" "$SCREEN_DIR"

# Skenario: nama|deskripsi|command tc (tanpa "sudo tc qdisc ... dev $DEV")
# Gunakan token SCEN_* untuk iterasi stabil.
export SCENARIOS=(
  "baseline|Tanpa impairment|NONE"
  "delay100|Delay tetap 100ms|netem delay 100ms"
  "jitter|Delay 100ms + Jitter 30ms|netem delay 100ms 30ms distribution normal"
  "loss5|Packet loss 5%|netem loss 5%"
  "delay_loss|Delay 100ms + Loss 3%|netem delay 100ms loss 3%"
  "rate1mbit|Rate limit 1mbit (tbf)|tbf rate 1mbit burst 32kbit latency 400ms"
)

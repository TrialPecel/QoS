#!/usr/bin/env bash
# Uji RTSP latency sederhana + HLS startup delay.
# Strategi:
# - Generate HLS segments on-the-fly dengan ffmpeg (video test lavfi) selama
#   sekitar 8 detik, tulis ke $HLS_PATH.
# - Ukur HLS startup delay: waktu dari mulai request playlist sampai segment
#   pertama terdownload & dibaca oleh ffprobe.
# - RTSP: karena tidak memiliki server RTSP eksternal, kita ukur surrogate
#   latency menggunakan ffmpeg streaming over TCP dengan "rtp/udp-ish" via
#   mpegts over UDP ke 127.0.0.1 -> ukur selisih PTS. Sebagai proxy yang
#   konsisten antar-skenario kita gunakan startup time ffplay/ffprobe terhadap
#   stream udp://.
source "$(dirname "$0")/config.sh"
SCEN="$1"
STREAM_SEC=8

LIVE_DIR="$HLS_PATH"
sudo rm -f "$LIVE_DIR"/*.ts "$LIVE_DIR"/*.m3u8 2>/dev/null || true

# Jalankan ffmpeg producer di background (HLS)
ffmpeg -hide_banner -loglevel error -re \
  -f lavfi -i "testsrc=size=640x360:rate=25" \
  -f lavfi -i "sine=frequency=440" \
  -c:v libx264 -preset veryfast -tune zerolatency -g 25 \
  -c:a aac -b:a 64k \
  -f hls -hls_time 1 -hls_list_size 4 -hls_flags delete_segments+append_list \
  "$LIVE_DIR/stream.m3u8" >"$LOG_DIR/hls_ffmpeg_${SCEN}.log" 2>&1 &
FFMPEG_PID=$!

# --- HLS startup delay ---
# Tunggu playlist ada, lalu ukur waktu sampai ffprobe berhasil membaca stream.
T0_NS=$(date +%s%N)
for i in $(seq 1 50); do
  if curl -sf -o /dev/null "$HLS_PLAYLIST"; then break; fi
  sleep 0.1
done
# Saat playlist sudah ada, ukur startup = waktu ffprobe sampai dapat duration/frame
HLS_START_NS=$(date +%s%N)
ffprobe -v error -timeout 5000000 -i "$HLS_PLAYLIST" \
        -show_entries stream=codec_type -of csv=p=0 \
        > "$LOG_DIR/hls_probe_${SCEN}.log" 2>&1
HLS_END_NS=$(date +%s%N)
HLS_STARTUP_MS=$(( (HLS_END_NS - HLS_START_NS) / 1000000 ))
HLS_TOTAL_MS=$(( (HLS_END_NS - T0_NS) / 1000000 ))

# --- RTSP surrogate: UDP MPEG-TS stream latency ---
# Kirim UDP TS di port 5004, ukur waktu ffprobe connect+read header.
UDP_URL="udp://127.0.0.1:5004?pkt_size=1316"
ffmpeg -hide_banner -loglevel error -re \
  -f lavfi -i "testsrc=size=640x360:rate=25" \
  -c:v libx264 -preset ultrafast -tune zerolatency -g 25 \
  -f mpegts "$UDP_URL" >"$LOG_DIR/rtsp_ffmpeg_${SCEN}.log" 2>&1 &
UDP_PID=$!
sleep 0.5
RTSP_T0=$(date +%s%N)
timeout 6 ffprobe -v error -i "$UDP_URL" -show_entries stream=codec_type \
         -of csv=p=0 >"$LOG_DIR/rtsp_probe_${SCEN}.log" 2>&1 || true
RTSP_T1=$(date +%s%N)
RTSP_MS=$(( (RTSP_T1 - RTSP_T0) / 1000000 ))

# Bereskan
kill "$FFMPEG_PID" "$UDP_PID" 2>/dev/null || true
wait "$FFMPEG_PID" "$UDP_PID" 2>/dev/null || true

echo "hls_startup_ms=${HLS_STARTUP_MS} hls_total_ready_ms=${HLS_TOTAL_MS} rtsp_surrogate_ms=${RTSP_MS}"

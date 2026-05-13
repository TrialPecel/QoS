#!/usr/bin/env bash
# Uji MQTT: kirim 20 event dengan timestamp, ukur delay & loss.
# Jalankan untuk QoS 0 dan QoS 1.
source "$(dirname "$0")/config.sh"
SCEN="$1"

run_qos() {
  local qos=$1
  local TOPIC="${MQTT_TOPIC}/q${qos}/${SCEN}"
  local SUBLOG="$LOG_DIR/mqtt_${SCEN}_q${qos}_sub.log"
  local PUBLOG="$LOG_DIR/mqtt_${SCEN}_q${qos}_pub.log"

  # Subscriber: tulis "<recv_ns> <payload>"
  : > "$SUBLOG"
  stdbuf -oL mosquitto_sub -h "$HOST" -p "$MQTT_PORT" -q "$qos" -t "$TOPIC" -v \
    -W 15 \
    -F '%U %p' > "$SUBLOG" 2>/dev/null &
  local SUB_PID=$!
  sleep 0.5

  # Publisher: payload "seq=<i> t_send_ns=<ns>"
  : > "$PUBLOG"
  for i in $(seq 1 "$MQTT_EVENTS"); do
    local tns=$(date +%s%N)
    echo "seq=$i t_send_ns=$tns" >> "$PUBLOG"
    mosquitto_pub -h "$HOST" -p "$MQTT_PORT" -q "$qos" -t "$TOPIC" \
                  -m "seq=$i t_send_ns=$tns"
    sleep 0.1
  done
  # Tunggu subscriber
  sleep 2
  kill "$SUB_PID" 2>/dev/null || true
  wait "$SUB_PID" 2>/dev/null || true

  # Hitung delay ms dan loss
  python3 - "$SUBLOG" "$MQTT_EVENTS" <<'PY'
import sys, re
path, expected = sys.argv[1], int(sys.argv[2])
delays=[]; seqs=set()
with open(path) as f:
    for line in f:
        # format: "<recv_unix_sec.frac> seq=<n> t_send_ns=<ns>"
        m = re.match(r'([\d.]+)\s+.*seq=(\d+)\s+t_send_ns=(\d+)', line)
        if not m: continue
        t_recv = float(m.group(1))
        seq = int(m.group(2))
        t_send_ns = int(m.group(3))
        t_send = t_send_ns / 1e9
        d_ms = (t_recv - t_send) * 1000.0
        if seq not in seqs:
            seqs.add(seq); delays.append(d_ms)
received = len(delays)
lost = expected - received
avg = sum(delays)/received if delays else float('nan')
mn = min(delays) if delays else float('nan')
mx = max(delays) if delays else float('nan')
print(f"recv={received}/{expected} lost={lost} avg_ms={avg:.2f} min_ms={mn:.2f} max_ms={mx:.2f}")
PY
}

Q0=$(run_qos 0)
Q1=$(run_qos 1)
echo "mqtt_q0: $Q0"
echo "mqtt_q1: $Q1"

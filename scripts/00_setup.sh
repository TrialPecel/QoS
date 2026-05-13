#!/usr/bin/env bash
# Setup Fedora 44 untuk Modul 8 QoS
# NOTE: sengaja TIDAK pakai `set -e` karena `dnf install` bisa gagal
# pada paket yang sudah terpasang dengan nama berbeda (mis. ffmpeg-free
# vs ffmpeg). Kita cek keberadaan binary, bukan status dnf.
source "$(dirname "$0")/config.sh"

echo "=== [00_setup] Install paket (Fedora, best-effort) ==="
# Paket inti yang wajib ada. `mosquitto-clients` TIDAK ada di Fedora
# (sudah dibundel di paket `mosquitto`). ffmpeg-free cukup, tidak perlu
# ffmpeg dari rpmfusion.
sudo dnf install -y --skip-unavailable --skip-broken \
    iproute-tc iperf3 htop iftop nload iputils \
    mosquitto nfs-utils nginx bc jq 2>&1 | tail -5 || true

# Pastikan ffmpeg ada (ffmpeg-free OK)
if ! command -v ffmpeg >/dev/null; then
    sudo dnf install -y --skip-unavailable ffmpeg-free 2>&1 | tail -3 || true
fi

# Verifikasi binary yang kita butuhkan benar-benar ada
missing=0
for b in tc mosquitto mosquitto_pub mosquitto_sub ffmpeg ffprobe curl nginx dd; do
    if ! command -v "$b" >/dev/null; then
        echo "   ! MISSING: $b"; missing=1
    fi
done
[[ $missing -eq 1 ]] && { echo "Ada binary hilang, stop."; exit 1; }
echo "   Semua binary tersedia."

echo "=== [00_setup] Info sistem ==="
{
  echo "# System Info (auto-generated)"
  echo "- Date      : $(date -Iseconds)"
  echo "- Hostname  : $(hostname)"
  echo "- OS        : $(cat /etc/fedora-release)"
  echo "- Kernel    : $(uname -r)"
  echo "- tc        : $(tc -V 2>&1)"
  echo "- iperf3    : $(iperf3 -v 2>&1 | head -1)"
  echo "- mosquitto : $(mosquitto -h 2>&1 | head -1)"
  echo "- ffmpeg    : $(ffmpeg -version 2>&1 | head -1)"
  echo "- Interface uji (DEV): $DEV"
  echo ""
  echo "## ip a"
  echo '```'
  ip -br a
  echo '```'
  echo ""
  echo "## qdisc awal pada \$DEV=$DEV"
  echo '```'
  tc qdisc show dev "$DEV"
  echo '```'
} > "$RESULT_DIR/system_info.md"
cp "$RESULT_DIR/system_info.md" "$RESULT_DIR/system_info.txt"
echo "   -> $RESULT_DIR/system_info.md"

echo "=== [00_setup] Mosquitto (MQTT) ==="
# Config listener lokal sederhana
sudo tee /etc/mosquitto/conf.d/p8.conf >/dev/null <<EOF
listener ${MQTT_PORT} 127.0.0.1
allow_anonymous true
EOF
sudo systemctl enable --now mosquitto
sudo systemctl restart mosquitto
sleep 1
ss -tlnp 2>/dev/null | grep ":${MQTT_PORT}" && echo "   MQTT listening OK"

echo "=== [00_setup] NFS server ==="
sudo mkdir -p "$NFS_EXPORT_DIR" "$NFS_MOUNT_DIR"
sudo chown nobody:nobody "$NFS_EXPORT_DIR" || true
sudo chmod 777 "$NFS_EXPORT_DIR"
# Export ke localhost (untuk single-host test)
if ! grep -q "$NFS_EXPORT_DIR .*127.0.0.1" /etc/exports 2>/dev/null; then
  echo "${NFS_EXPORT_DIR} 127.0.0.1(rw,sync,no_subtree_check,no_root_squash)" | sudo tee -a /etc/exports >/dev/null
fi
sudo systemctl enable --now nfs-server
sudo exportfs -ra
# Mount
if ! mountpoint -q "$NFS_MOUNT_DIR"; then
  sudo mount -t nfs -o vers=4 127.0.0.1:"$NFS_EXPORT_DIR" "$NFS_MOUNT_DIR"
fi
sudo chmod 777 "$NFS_MOUNT_DIR"
mountpoint -q "$NFS_MOUNT_DIR" && echo "   NFS mounted at $NFS_MOUNT_DIR"

echo "=== [00_setup] HLS via nginx (static) + ffmpeg generator ==="
sudo mkdir -p "$HLS_PATH"
sudo chmod 777 "$HLS_PATH"
# Nginx site khusus HLS di port $HLS_PORT
sudo tee /etc/nginx/conf.d/p8_hls.conf >/dev/null <<EOF
server {
    listen ${HLS_PORT};
    server_name 127.0.0.1;
    location / {
        root ${HLS_PATH};
        add_header Cache-Control no-cache;
        types { application/vnd.apple.mpegurl m3u8; video/mp2t ts; }
        autoindex on;
    }
}
EOF
# SELinux: izinkan nginx baca /srv/hls_p8 (Fedora biasanya enforcing)
sudo chcon -Rt httpd_sys_content_t "$HLS_PATH" 2>/dev/null || true
sudo setsebool -P httpd_read_user_content 1 2>/dev/null || true

# SELinux: izinkan nginx bind ke port custom 8088.
# Tanpa ini nginx gagal start dengan error "Permission denied bind()".
if command -v semanage >/dev/null; then
    sudo semanage port -a -t http_port_t -p tcp "$HLS_PORT" 2>/dev/null \
        || sudo semanage port -m -t http_port_t -p tcp "$HLS_PORT" 2>/dev/null \
        || true
else
    sudo dnf install -y policycoreutils-python-utils >/dev/null 2>&1 || true
    sudo semanage port -a -t http_port_t -p tcp "$HLS_PORT" 2>/dev/null || true
fi

# Cek apakah port sudah dipakai proses lain
if ss -tlnp 2>/dev/null | grep -q ":${HLS_PORT} "; then
    echo "   ! Port ${HLS_PORT} sudah dipakai proses lain. Coba ganti HLS_PORT di config.sh"
fi

sudo systemctl enable --now nginx 2>/dev/null || true
sudo nginx -t
sudo systemctl restart nginx
sleep 1
if systemctl is-active --quiet nginx; then
    echo "   HLS server -> http://127.0.0.1:${HLS_PORT}/  (nginx aktif)"
else
    echo "   ! nginx GAGAL start. Cek: sudo journalctl -xeu nginx --no-pager | tail -20"
    sudo journalctl -xeu nginx --no-pager 2>&1 | tail -10
fi

echo "=== [00_setup] Firewall (buka port lokal) ==="
for p in $MQTT_PORT $RTSP_PORT $HLS_PORT 2049; do
  sudo firewall-cmd --add-port=${p}/tcp --permanent >/dev/null 2>&1 || true
done
sudo firewall-cmd --reload >/dev/null 2>&1 || true

echo "=== [00_setup] Selesai ==="

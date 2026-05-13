#!/usr/bin/env bash
# Uji tulis NFS 100MB, keluarkan throughput & waktu.
source "$(dirname "$0")/config.sh"
SCEN="$1"
OUT="$LOG_DIR/nfs_${SCEN}.log"

rm -f "$NFS_TEST_FILE" 2>/dev/null || true
# dd tulis sync untuk menghindari page cache menutupi efek jaringan
/usr/bin/time -v dd if=/dev/zero of="$NFS_TEST_FILE" \
  bs=1M count="$NFS_TEST_SIZE_MB" conv=fdatasync status=none \
  > "$OUT" 2>&1 || true

# dd + time -v output campur. Ekstrak dari dd sendiri:
dd if=/dev/zero of="$NFS_TEST_FILE" bs=1M count="$NFS_TEST_SIZE_MB" \
   conv=fdatasync 2> "$OUT"
# Parse "X bytes (Y MB, Z MiB) copied, T s, R MB/s"
LINE=$(grep -E 'copied' "$OUT" | tail -1)
TIME_S=$(echo "$LINE" | grep -oE '[0-9.]+ s' | head -1 | awk '{print $1}')
# Gabungkan angka+unit jadi satu token tanpa spasi, mis "94.4MB/s"
RATE=$(echo "$LINE" | grep -oE '[0-9.]+ [GM]B/s' | tail -1 | tr -d ' ')

rm -f "$NFS_TEST_FILE" 2>/dev/null || true
echo "nfs_time_s=${TIME_S:-NA} nfs_rate=${RATE:-NA}"

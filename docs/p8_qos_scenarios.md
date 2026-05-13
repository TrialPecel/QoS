# P8 QoS Scenarios

## Interface
- Tested interface : `$DEV` (default `lo` — lihat `scripts/config.sh`)
- Hostname         : lihat `results/system_info.md`
- Role             : edge+server+client (single-host lab, Fedora 44)

## Skenario yang diuji

1. **baseline**   — tanpa impairment (referensi)
2. **delay100**   — `netem delay 100ms`
3. **jitter**     — `netem delay 100ms 30ms distribution normal`
4. **loss5**      — `netem loss 5%`
5. **delay_loss** — `netem delay 100ms loss 3%`
6. **rate1mbit**  — `tbf rate 1mbit burst 32kbit latency 400ms`

Setiap skenario direset setelah diuji (§20 modul):

```bash
sudo tc qdisc del dev $DEV root
```

## Commands Used

```bash
# cek interface & qdisc
ip a
tc qdisc show dev $DEV

# delay tetap
sudo tc qdisc add     dev $DEV root netem delay 100ms

# delay + jitter (distribusi normal)
sudo tc qdisc replace dev $DEV root netem delay 100ms 30ms distribution normal

# loss
sudo tc qdisc replace dev $DEV root netem loss 5%

# delay + loss
sudo tc qdisc replace dev $DEV root netem delay 100ms loss 3%

# rate limit (tbf)
sudo tc qdisc replace dev $DEV root tbf rate 1mbit burst 32kbit latency 400ms

# reset
sudo tc qdisc del     dev $DEV root
```

## Layanan yang diuji pada tiap skenario

| Layanan | Cara uji (otomatis) | Metrik |
|---|---|---|
| Ping    | `ping -c 20`                                        | RTT avg/mdev, loss %     |
| MQTT    | 20 event ber-timestamp, QoS 0 dan QoS 1             | delay avg, event hilang  |
| RTSP    | ffmpeg UDP mpegts + ffprobe (surrogate)             | startup latency (ms)     |
| HLS     | ffmpeg HLS writer + nginx + curl/ffprobe            | startup delay (ms)       |
| NFS     | `dd bs=1M count=100 conv=fdatasync` ke mount NFS    | waktu tulis, throughput  |

Semua pengukuran dijalankan oleh `scripts/run_all_scenarios.sh`.

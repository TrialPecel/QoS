# P8 Measurement Table (auto-generated)

_Generated: 2026-05-13T18:06:54_

Semua nilai diukur otomatis oleh `scripts/run_all_scenarios.sh` pada interface `$DEV`.

## Ringkasan per-skenario

| Skenario | Ping avg (ms) | Ping mdev (ms) | Ping loss (%) | MQTT QoS0 avg (ms) | MQTT QoS0 lost | MQTT QoS1 avg (ms) | MQTT QoS1 lost | HLS startup (ms) | RTSP surrogate (ms) | NFS time (s) | NFS rate |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | 0.114 | 0.033 | 0 | 6.22 | 0 | 6.01 | 0 | 133 | 6019 | NA | NA |
| delay100 | 200.506 | 0.248 | 0 | 604.85 | 0 | 606.17 | 0 | 322 | 6011 | NA | NA |
| jitter | 195.784 | 33.799 | 0 | 622.59 | 0 | 589.65 | 0 | 354 | 6011 | NA | NA |
| loss5 | 0.140 | 0.028 | 5 | 3.96 | 4 | 99.06 | 0 | 119 | 6011 | NA | NA |
| delay_loss | 200.706 | 0.104 | 0 | 710.19 | 0 | 779.91 | 4 | 323 | 6011 | NA | NA |
| rate1mbit | 0.147 | 0.023 | 0 | 3.64 | 0 | 3.84 | 0 | 118 | 6011 | NA | NA |

## Tabel template modul (§18) — terisi otomatis

| Skenario | MQTT Delay (ms, q1) | MQTT Loss (q1) | RTSP | HLS Startup (ms) | NFS Write | Catatan |
|---|---|---|---|---|---|---|
| baseline | 6.01 | 0/20 | 6019 ms | 133 | NAs @ NA | Tanpa impairment |
| delay100 | 606.17 | 0/20 | 6011 ms | 322 | NAs @ NA | Delay tetap 100ms |
| jitter | 589.65 | 0/20 | 6011 ms | 354 | NAs @ NA | Delay 100ms + Jitter 30ms |
| loss5 | 99.06 | 0/20 | 6011 ms | 119 | NAs @ NA | Packet loss 5% |
| delay_loss | 779.91 | 4/20 | 6011 ms | 323 | NAs @ NA | Delay 100ms + Loss 3% |
| rate1mbit | 3.84 | 0/20 | 6011 ms | 118 | NAs @ NA | Rate limit 1mbit (tbf) |

## Command `tc` yang dipakai

```bash
# baseline: tanpa impairment
# delay100
sudo tc qdisc replace dev $DEV root netem delay 100ms
# jitter
sudo tc qdisc replace dev $DEV root netem delay 100ms 30ms distribution normal
# loss5
sudo tc qdisc replace dev $DEV root netem loss 5%
# delay_loss
sudo tc qdisc replace dev $DEV root netem delay 100ms loss 3%
# rate1mbit
sudo tc qdisc replace dev $DEV root tbf rate 1mbit burst 32kbit latency 400ms
# reset
sudo tc qdisc del dev $DEV root
```
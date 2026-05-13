# P8 Measurement Table

> File ini akan **di-generate otomatis** oleh
> `scripts/generate_table.py` setelah `run_all_scenarios.sh` selesai.
> Jika kamu melihat placeholder di bawah, jalankan skenario dulu.

## Tabel (placeholder sebelum eksekusi)

| Scenario | MQTT Delay | MQTT Loss | RTSP Condition | HLS Startup | NFS Write Time | Notes |
|----------|------------|-----------|----------------|-------------|----------------|-------|
| Baseline |            |           |                |             |                |       |
| Delay 100ms              | | | | | | |
| Delay 100ms + Jitter 30ms| | | | | | |
| Loss 5%                  | | | | | | |
| Delay 100ms + Loss 3%    | | | | | | |
| Rate 1mbit               | | | | | | |

Jalankan:
```bash
cd scripts && ./run_all_scenarios.sh
```

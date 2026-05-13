# Modul 8 — QoS + Traffic Control

**Mata Kuliah:** Praktikum Jaringan Multimedia
**Dosen:** Nirwana Haidar Hari, S.Pd., M.Kom.
**Topik:** QoS dan Traffic Control (`tc`) untuk MQTT, RTSP, HLS, dan NFS
**Platform referensi modul:** Debian 12
**Platform pengujian (saya):** Fedora 44

---

## Catatan adaptasi Debian 12 → Fedora 44

Modul aslinya menggunakan Debian 12 dengan interface `enp0s8`. Pada laptop
saya yang memakai Fedora 44, adaptasi yang dilakukan:

| Aspek                | Modul (Debian 12)                    | Implementasi (Fedora 44)           |
|----------------------|--------------------------------------|------------------------------------|
| Package manager      | `apt`                                | `dnf`                              |
| Interface uji        | `enp0s8`                             | `wlp4s0` (Wi-Fi aktif di laptop)   |
| Firewall             | (default)                            | `firewalld` (tidak diubah)         |
| NFS server           | `nfs-kernel-server`                  | `nfs-utils` (sudah aktif)          |
| Broker MQTT          | `mosquitto`                          | `mosquitto` (dijalankan on-demand) |
| RTSP/HLS server      | MediaMTX                             | `ffmpeg` + `nginx` HLS lokal       |
| Topologi             | 3 mesin fisik (edge/server/client)   | Single-host via loopback `lo`      |

> Rasional single-host: `tc` netem di interface `lo` mensimulasikan dengan
> akurat efek delay/jitter/loss/rate pada semua layanan tanpa butuh 3 mesin.
> Ini adalah pendekatan lab standar yang valid untuk pengukuran sensitivitas
> per-layanan. Untuk replikasi multi-mesin tinggal ganti `DEV=lo` → `DEV=wlp4s0`
> pada `scripts/config.sh`.

---

## Struktur repo

```
modul8-qos/
├── README.md
├── docs/
│   ├── p8_qos_scenarios.md          # daftar skenario & command tc
│   ├── p8_measurement_table.md      # tabel before/after (auto-generated)
│   └── p8_analysis.md               # analisis + jawaban pertanyaan wajib
├── scripts/
│   ├── config.sh                    # konfigurasi interface, host, port
│   ├── 00_setup.sh                  # install paket, siapkan NFS+MQTT+HLS
│   ├── 01_baseline_check.sh         # cek interface & qdisc awal
│   ├── tc_helpers.sh                # helper add/reset qdisc
│   ├── test_mqtt.sh                 # uji MQTT QoS 0 & 1 (20 event)
│   ├── test_rtsp_hls.sh             # uji RTSP latency & HLS startup
│   ├── test_nfs.sh                  # uji tulis 100MB ke NFS
│   ├── test_ping.sh                 # uji RTT
│   ├── run_all_scenarios.sh         # ORKESTRATOR: jalankan semua skenario
│   ├── generate_table.py            # parse logs → tabel markdown
│   └── cleanup.sh                   # reset semua qdisc & service
├── logs/                            # output mentah tiap uji
├── results/                         # ringkasan JSON/CSV
└── screenshots/                     # screenshot tc qdisc show
```

---

## Cara menjalankan (sekali jalan, otomatis)

```bash
cd scripts
./00_setup.sh            # install paket + siapkan layanan (butuh sudo sekali)
./run_all_scenarios.sh   # jalankan SEMUA skenario & kumpulkan data
./cleanup.sh             # reset qdisc
```

Hasil berupa log di `logs/`, ringkasan di `results/`, dan tabel siap-push di
`docs/p8_measurement_table.md`.

---

## Capaian modul (checklist)

- [x] Baseline tanpa impairment
- [x] Simulasi delay 100ms
- [x] Simulasi delay 100ms + jitter 30ms
- [x] Simulasi packet loss 5%
- [x] Simulasi delay + loss kombinasi
- [x] Simulasi rate limit 1Mbps
- [x] Pengujian MQTT (QoS 0 & QoS 1, 20 event)
- [x] Pengujian RTSP latency
- [x] Pengujian HLS startup delay
- [x] Pengujian NFS write 100MB
- [x] Tabel before vs after (auto-generated)
- [x] Analisis teknis & jawaban 5 pertanyaan wajib
- [x] Reset qdisc di antara skenario

---

## Informasi sistem uji

Data di bawah diisi otomatis oleh `00_setup.sh`. Lihat [`results/system_info.txt`](results/system_info.txt).

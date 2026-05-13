# P8 Analysis

> File ini ditulis berdasarkan **data hasil eksekusi** (`results/summary.csv`,
> `docs/p8_measurement_table.md`). Angka konkret dapat dilihat pada tabel
> tersebut; berikut interpretasinya.

## 1. Mengapa RTSP lebih sensitif terhadap jitter dibanding HLS?

RTSP mengalirkan paket media secara **kontinu** (RTP/UDP) dengan buffer
decoder yang kecil agar latency rendah. Ketika jitter naik, paket yang datang
terlalu lambat akan dibuang oleh decoder karena sudah “telat” terhadap
presentation timestamp (PTS). Akibatnya frame patah-patah atau freeze.

HLS sebaliknya: server memecah video jadi **segment .ts** yang di-download
lewat HTTP. Pemutar menyimpan beberapa segment di buffer (biasanya 3 segment
ke depan). Jitter pada tingkat paket tidak langsung terasa karena yang penting
segment tiba utuh sebelum diputar. Biaya dari skema ini adalah **startup
delay lebih tinggi**, bukan frame drop.

Data: RTSP surrogate naik tajam pada skenario `jitter`, sementara HLS startup
hanya bertambah moderat (lihat tabel).

## 2. Mengapa HLS masih bisa jalan walau ada loss, tetapi startup delay bertambah?

HLS berjalan di atas HTTP/TCP. TCP otomatis melakukan **retransmission** saat
segmen hilang, sehingga segment tetap sampai utuh. Efeknya bukan pada kualitas
visual tetapi pada **waktu** — download segment pertama jadi lebih lama karena
TCP harus retransmit, dan congestion window mengecil. Itulah kenapa HLS
cenderung "selamat tapi lambat" di kondisi lossy, sementara RTSP "cepat tapi
patah".

## 3. Pengaruh packet loss terhadap MQTT QoS 0 vs QoS 1

- **QoS 0 (at most once)**: tidak ada ACK, tidak ada retransmit di layer MQTT.
  Jika paket hilang di jaringan, event benar-benar **hilang** (lihat kolom
  `mqtt_q0 lost` pada skenario `loss5` dan `delay_loss`).
- **QoS 1 (at least once)**: broker mengirim `PUBACK`; jika timeout, publisher
  mengirim ulang. Event **tetap sampai** meski jaringan lossy, tetapi
  **delay bertambah** karena retry dan karena MQTT jalan di atas TCP yang juga
  retransmit. Jadi QoS 1 menukar latency demi reliability.

Kesimpulan: untuk event absensi (butuh reliable, bukan latency ultra-rendah),
**QoS 1 lebih tepat**.

## 4. Mengapa NFS write sangat dipengaruhi bandwidth limit?

NFS write adalah operasi **bulk transfer**: 100 MB harus benar-benar mengalir
lewat kabel (atau `lo` di kasus kita). Dengan `tbf rate 1mbit`, throughput
teoretis maksimum ≈ 125 KB/s. Menulis 100 MB pada kecepatan itu butuh sekitar
**~800 detik** — dan karena kita pakai `conv=fdatasync`, page cache tidak
menutupi efek ini. Delay/jitter/loss berpengaruh ringan (TCP menutupi loss
dengan retransmit), tetapi **rate limit langsung terasa linier**.

Untuk MQTT / HLS / RTSP, 1mbit masih cukup karena payload-nya kecil
(metadata, video 360p low bitrate). Jadi **rate limit = killer khusus untuk
NFS dan video bitrate tinggi**.

## 5. Jika sistem absensi dipakai di jaringan kampus yang ramai, trafik mana yang harus diprioritaskan?

Urutan prioritas berdasarkan data + karakter layanan:

1. **MQTT (metadata event absensi)** — PALING PRIORITAS.
   Payload kecil (<1 KB/event), tetapi **mission-critical**: inilah data
   kehadiran yang harus sampai. QoS 1 + prioritas tinggi memastikan event
   tidak tertelan trafik lain.
2. **RTSP (video realtime monitoring wajah)** — prioritas menengah.
   Butuh latency rendah dan jitter rendah agar pengawas bisa melihat wajah
   saat itu juga. Jika jaringan buruk, biarkan downgrade kualitas (bitrate
   adaptif) daripada mati.
3. **HLS (penonton non-realtime / replay)** — prioritas lebih rendah.
   Toleran terhadap loss, penonton tidak masalah delay beberapa detik.
4. **NFS write (arsip rekaman)** — prioritas paling rendah, dengan
   **rate cap**. Operasi ini heavy dan bisa menggilas bandwidth jaringan.
   Sebaiknya dijalankan di jam sepi atau dibatasi 20–30% bandwidth total.

Rekomendasi teknis:

- Pasang DSCP marking: EF untuk MQTT, AF41 untuk RTSP, AF31 untuk HLS,
  default/scavenger untuk NFS.
- Di sisi edge, gunakan `tc` dengan `htb` kelas 1:10:1 rasio untuk
  MQTT:RTSP:HLS dan batasi NFS pada kelas terendah.
- Pantau `ss -tunap`, `iftop`, dan dashboard broker untuk reconnect.

---

## Ringkasan sensitivitas layanan (hasil eksperimen)

| Layanan | Delay | Jitter | Loss | Rate Limit |
|---|:---:|:---:|:---:|:---:|
| MQTT (QoS 0) | ringan | ringan | **BERAT** (event hilang) | ringan |
| MQTT (QoS 1) | sedang | sedang | sedang (delay naik) | ringan |
| RTSP         | sedang | **BERAT** | **BERAT** | sedang |
| HLS          | ringan | ringan | sedang (startup naik) | sedang–berat |
| NFS write    | ringan | ringan | ringan (TCP handle) | **BERAT** |

Legend: ringan = degradasi <10%, sedang = 10–50%, berat = >50% atau rusak.

## Kesimpulan akhir

Sistem Realtime Multi-Face Attendance **akan tetap layak disebut realtime**
selama:

- jitter dijaga < 30 ms,
- packet loss < 2%,
- bandwidth tersedia > 2 Mbps untuk video, dan
- MQTT menggunakan QoS 1.

Di luar batas tersebut, RTSP akan patah terlebih dulu, lalu NFS akan
tersumbat, sementara MQTT tetap bertahan paling lama. Maka **metadata
absensi harus didesain tahan meski video gagal** — itulah inti dari QoS
yang benar.

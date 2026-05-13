# System Info (auto-generated)
- Date      : 2026-05-13T15:42:56+07:00
- Hostname  : fedora
- OS        : Fedora release 44 (Forty Four)
- Kernel    : 7.0.4-200.fc44.x86_64
- tc        : tc utility, iproute2-6.17.0, libbpf 1.6.3
- iperf3    : iperf 3.20 (cJSON 1.7.15)
- mosquitto : 1778661776: mosquitto version 2.1.2 terminating
- ffmpeg    : ffmpeg version 8.0.1 Copyright (c) 2000-2025 the FFmpeg developers
- Interface uji (DEV): lo

## ip a
```
lo               UNKNOWN        127.0.0.1/8 ::1/128 
enp5s0           DOWN           
wlp4s0           UP             192.168.1.31/24 fe80::ee99:116:127d:a6d3/64 
```

## qdisc awal pada $DEV=lo
```
qdisc netem 8004: root refcnt 2 limit 1000 delay 100ms loss 3% seed 11241176306924472050
```

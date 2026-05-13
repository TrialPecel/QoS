#!/usr/bin/env python3
"""Parse results/summary.csv -> docs/p8_measurement_table.md (Markdown rapi)."""
import csv, os, re, pathlib, datetime

ROOT = pathlib.Path(__file__).resolve().parents[1]
CSV = ROOT / "results" / "summary.csv"
OUT = ROOT / "docs" / "p8_measurement_table.md"

def parse_mqtt(s):
    # contoh: "recv=20/20 lost=0 avg_ms=0.45 min_ms=0.20 max_ms=1.10"
    if not s: return {}
    d = {}
    for m in re.finditer(r'(\w+)=([\d./]+)', s):
        d[m.group(1)] = m.group(2)
    return d

rows = list(csv.DictReader(open(CSV)))

lines = []
lines.append("# P8 Measurement Table (auto-generated)\n")
lines.append(f"_Generated: {datetime.datetime.now().isoformat(timespec='seconds')}_\n")
lines.append("Semua nilai diukur otomatis oleh `scripts/run_all_scenarios.sh` pada interface `$DEV`.\n")

lines.append("## Ringkasan per-skenario\n")
lines.append("| Skenario | Ping avg (ms) | Ping mdev (ms) | Ping loss (%) | MQTT QoS0 avg (ms) | MQTT QoS0 lost | MQTT QoS1 avg (ms) | MQTT QoS1 lost | HLS startup (ms) | RTSP surrogate (ms) | NFS time (s) | NFS rate |")
lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
for r in rows:
    q0 = parse_mqtt(r.get("mqtt_q0",""))
    q1 = parse_mqtt(r.get("mqtt_q1",""))
    lines.append("| {sc} | {pa} | {pm} | {pl} | {q0a} | {q0l} | {q1a} | {q1l} | {hs} | {rs} | {nt} | {nr} |".format(
        sc=r["scenario"],
        pa=r["ping_avg_ms"], pm=r["ping_mdev_ms"], pl=r["ping_loss_pct"],
        q0a=q0.get("avg_ms","-"), q0l=q0.get("lost","-"),
        q1a=q1.get("avg_ms","-"), q1l=q1.get("lost","-"),
        hs=r["hls_startup_ms"], rs=r["rtsp_surrogate_ms"],
        nt=r["nfs_time_s"], nr=r["nfs_rate"],
    ))

lines.append("\n## Tabel template modul (§18) — terisi otomatis\n")
lines.append("| Skenario | MQTT Delay (ms, q1) | MQTT Loss (q1) | RTSP | HLS Startup (ms) | NFS Write | Catatan |")
lines.append("|---|---|---|---|---|---|---|")
for r in rows:
    q1 = parse_mqtt(r.get("mqtt_q1",""))
    lines.append("| {sc} | {a} | {l}/{e} | {rs} ms | {hs} | {nt}s @ {nr} | {d} |".format(
        sc=r["scenario"], a=q1.get("avg_ms","-"), l=q1.get("lost","-"),
        e=q1.get("recv","-").split("/")[-1] if "/" in q1.get("recv","") else "-",
        rs=r["rtsp_surrogate_ms"], hs=r["hls_startup_ms"],
        nt=r["nfs_time_s"], nr=r["nfs_rate"], d=r["desc"].strip('"'),
    ))

lines.append("\n## Command `tc` yang dipakai\n")
lines.append("```bash")
for r in rows:
    rule = r["tc_rule"].strip('"')
    if rule == "NONE":
        lines.append(f"# {r['scenario']}: tanpa impairment")
    else:
        lines.append(f"# {r['scenario']}")
        lines.append(f"sudo tc qdisc replace dev $DEV root {rule}")
lines.append("# reset")
lines.append("sudo tc qdisc del dev $DEV root")
lines.append("```")

OUT.write_text("\n".join(lines))
print(f"Wrote {OUT}")

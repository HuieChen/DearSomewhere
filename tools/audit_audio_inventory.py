"""Decode every tracked sound without altering originals. Requires numpy/soundfile.

Metrics are diagnostics, not a claim of listening acceptance or LUFS loudness.
The HTML is an opt-in audition index, never autoplays and starts at 20% volume.
"""
import argparse
import hashlib
import html
import json
import math
from pathlib import Path
import subprocess

import numpy as np
import soundfile as sf


def db(value):
    return round(20 * math.log10(max(1e-10, float(value))), 3)


def inspect(path):
    pcm, rate = sf.read(path, dtype="float32", always_2d=True)
    if not len(pcm) or not np.isfinite(pcm).all():
        raise ValueError("Empty or non-finite decoded audio")
    mono_energy = np.mean(pcm.astype(np.float64) ** 2, axis=1)
    block = max(1, int(rate * .05))
    windows = np.array([math.sqrt(float(np.mean(mono_energy[i:i+block])))
                        for i in range(0, len(pcm), block)])
    active = windows[windows > max(1e-5, windows.max() * .01)]
    occupied = np.flatnonzero(np.max(np.abs(pcm), axis=1) > .001)
    return dict(rate=rate, channels=pcm.shape[1], seconds=round(len(pcm)/rate, 4),
                peak_dbfs=db(np.max(np.abs(pcm))), rms_dbfs=db(np.sqrt(np.mean(mono_energy))),
                active_rms_dbfs=db(np.sqrt(np.mean(active ** 2))) if len(active) else -200,
                p95_50ms_dbfs=db(np.percentile(windows, 95)),
                full_scale_samples=int(np.count_nonzero(np.abs(pcm) >= .9999)),
                dc_peak=db(np.max(np.abs(np.mean(pcm, axis=0)))),
                seam_step_dbfs=db(np.max(np.abs(pcm[-1]-pcm[0]))),
                leading_below_minus60_s=round(int(occupied[0])/rate, 4) if len(occupied) else len(pcm)/rate,
                trailing_below_minus60_s=round((len(pcm)-int(occupied[-1])-1)/rate, 4) if len(occupied) else len(pcm)/rate)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    repo = args.repo.resolve()
    args.out.mkdir(parents=True, exist_ok=True)
    names = subprocess.check_output(["git", "-C", str(repo), "ls-files", "-z"]).decode().split("\0")
    sources = {}
    for name in names:
        if name.endswith((".gd", ".json", ".tscn")) and name.startswith(("scripts/", "modules/", "extensions/", "data/", "scenes/")):
            path = repo / name
            if path.is_file():
                sources[name] = path.read_text("utf-8", errors="replace")
    records = []
    for name in names:
        if not name.endswith((".wav", ".ogg", ".mp3")):
            continue
        path = repo / name
        row = dict(path=name, subjective_listening="pending", references=[])
        # Basename hits are hints for dynamic banks, not proof of reachability.
        row["references"] = [p for p, content in sources.items() if name in content or path.name in content]
        try:
            row["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
            row.update(inspect(path))
        except Exception as exc:
            row["error"] = str(exc)
        records.append(row)
    report = dict(source_commit=subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"]).decode().strip(),
                  method="Full-file decode and PCM measurements. Not LUFS, subjective listening, or gameplay coverage.",
                  total=len(records), decode_failures=sum("error" in r for r in records), records=records)
    (args.out / "inventory.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), "utf-8")
    body = ['<!doctype html><meta charset="utf-8"><title>Dear Somewhere 音频核对</title>',
            '<style>body{background:#f5efdf;color:#493e34;font:16px system-ui;max-width:1000px;margin:40px auto}section{border-top:1px solid #c9bca6;padding:16px}audio{width:100%}small{display:block;overflow-wrap:anywhere}h2{font-size:17px}</style>',
            '<h1>Dear Somewhere · 音频素材核对</h1><p>全部原件，未改文件。这里是单独素材原声，不是游戏混音。主观试听尚待确认；所有播放器默认 20% 音量，不自动播放。</p>']
    for row in records:
        body.append('<section><h2>'+html.escape(row['path'])+'</h2>')
        if "error" in row:
            body.append('<p>'+html.escape(row['error'])+'</p>')
        else:
            body.append('<audio controls preload="none" src="'+html.escape((repo/row['path']).as_uri(), quote=True)+'"></audio>')
            body.append('<small>%.2f 秒 · 峰值 %.2f dBFS · 有效段 RMS %.2f dBFS</small>' % (row['seconds'], row['peak_dbfs'], row['active_rms_dbfs']))
        body.append('</section>')
    body.append('<script>document.querySelectorAll("audio").forEach(a=>{a.volume=.2;a.addEventListener("play",()=>document.querySelectorAll("audio").forEach(b=>{if(a!==b)b.pause()}))})</script>')
    (args.out / "audition.html").write_text('\n'.join(body), "utf-8")
    print(json.dumps({k:v for k,v in report.items() if k != "records"}, ensure_ascii=False))


if __name__ == "__main__":
    main()

"""Bake non-audio light cues from the project's existing Ogg banks.
Developer-only: numpy and ffmpeg (or imageio_ffmpeg). No network, no game dependencies.
Run from the project root: python tools/record_lighting.py
"""
from pathlib import Path
import argparse
import hashlib
import json
import os
import shutil
import struct
import subprocess

import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "assets/record_library"
HOP = 320  # 40 ms at 8 kHz; retain one light value per 80 ms
FRAME = 1024
F = np.fft.rfftfreq(FRAME, 1/8000)
BANDS = np.searchsorted(F, [105, 200, 330, 480, 680, 900, 1250, 1680, 2150, 2850, 3550])
BASE = np.arange(BANDS[0], BANDS[7])
PC = np.rint(12 * np.log2(F[BASE]/440)).astype(int) % 12
WINDOW = np.hanning(FRAME).astype('f')
CLIP = lambda v: np.clip(v, 0, 1)


def decode(row, decoder):
    with (ROOT / (row['genre']+'.bank')).open('rb') as f:
        f.seek(row['offset'])
        raw = f.read(row['length'])
    assert hashlib.sha256(raw).hexdigest() == row['sha256']
    cmd = [decoder, '-v', 'error', '-threads', '1', '-f', 'ogg', '-i', 'pipe:0',
           '-ac', '1', '-ar', '8000', '-f', 'f32le', 'pipe:1']
    result = subprocess.run(cmd, input=raw, check=True, stdout=subprocess.PIPE,
                            creationflags=0x08000000 if os.name == 'nt' else 0)
    signal = np.frombuffer(result.stdout, '<f4')
    assert abs(len(signal)/8000-row['seconds']) < .15
    return signal


def blur(x, n):
    return np.convolve(np.pad(x, n, mode='edge'), np.ones(2*n+1)/(2*n+1), 'valid')


def measure(signal):
    samples = np.pad(signal, (FRAME//2, FRAME//2))
    frames = np.lib.stride_tricks.sliding_window_view(samples, FRAME)[::HOP]
    bands, colour = [], []
    for start in range(0, len(frames), 512):
        power = np.abs(np.fft.rfft(frames[start:start+512]*WINDOW))**2
        bands.append(np.add.reduceat(power, BANDS, axis=1)[:, :-1])
        # Broad harmonic colour only. Suppress the old presses' continuous hiss.
        tops = np.maximum(power[:, BASE] - (power[:, BASE-2]+power[:, BASE+2])*.5, 0)**.5
        colour.append(np.stack([tops[:, PC == k].sum(axis=1) for k in range(12)], axis=1))
    e = np.concatenate(bands)
    dry = np.maximum(e - np.percentile(e, 14, axis=0), 0.)
    loud = dry.sum(axis=1)**.5
    voice = CLIP(loud/max(1e-6, np.percentile(loud, 88)))
    flux = np.maximum(np.diff(np.log1p(dry/np.maximum(np.median(e, axis=0), .0001)),
                              axis=0, prepend=0), 0).mean(axis=1)
    flux = np.maximum(0., flux - blur(flux, 4)*.62)*voice
    peak = CLIP(flux/max(.04, np.percentile(flux, 98)))
    # Reject close neighbours and knocks less than ~160 ms apart.
    local = np.lib.stride_tricks.sliding_window_view(np.pad(peak, 2), 5).max(axis=1)
    strikes = np.where((peak >= local) & (peak > .23), peak, 0)
    near = np.lib.stride_tricks.sliding_window_view(np.pad(strikes, 3), 7).max(axis=1)
    strikes *= (strikes >= near)
    # Timing is deliberately lossy: one brightness per 80 ms, no pitch or waveform.
    flash = CLIP(.26*blur(voice, 2)+.74*strikes)
    flash = np.maximum(flash[::2], np.pad(flash, (0, len(flash)%2))[1::2])
    strength = 25*blur(strikes**.5, 60)
    high = dry[:, 5:].sum(axis=1)/np.maximum(.001, dry.sum(axis=1))
    glare = blur(high*voice, 65)/np.maximum(.12, blur(voice, 65))
    # Tendency toward major/minor sonorities is a soft cue, never a mood label.
    c = np.concatenate(colour)
    c = c/np.maximum(.001, c.sum(axis=1, keepdims=True))
    c = np.stack([blur(x, 4) for x in c.T], axis=1)
    base = c + .76*np.roll(c, -7, axis=1)
    maj = (base + .95*np.roll(c, -4, axis=1)).max(axis=1)
    minor = (base + .95*np.roll(c, -3, axis=1)).max(axis=1)
    tilt = blur(np.tanh((maj-minor)*22)*voice, 80)/np.maximum(.12, blur(voice, 80))
    # Only coarse four-second summaries survive.
    blocks = np.stack([strength, glare, tilt], axis=1)
    return np.stack([b.mean(axis=0) for b in np.array_split(blocks, np.arange(100, len(c), 100))]), flash


def gather(rows, cache):
    decoder = shutil.which('ffmpeg')
    if not decoder:
        from imageio_ffmpeg import get_ffmpeg_exe
        decoder = get_ffmpeg_exe()
    cache.mkdir(exist_ok=True, parents=True)
    results = []
    for i, row in enumerate(rows):
        path = cache/(row['sha256']+'.npz')
        if path.exists():
            with np.load(path) as f:
                blocks, light = f['colour'], f['light']
        else:
            blocks, signal = measure(decode(row, decoder))
            light = np.rint(signal*255).astype('uint8')
            np.savez(path, colour=blocks, light=light)
        results.append((blocks, light))
        if not i%50: print(i, row['genre'], blocks.mean(axis=0), flush=True)
    return results


def pack(rows, results, dest):
    # Calibrate on the full library, so the same sound gets the same treatment
    # regardless of which shelf the player used to reach it.
    mid = np.array([np.median(pair[0], axis=0) for pair in results])
    lo, high = np.percentile(mid, [8,92], axis=0)
    header = bytearray(b'LP02'+struct.pack('<I', len(rows)))
    offset = 8+40*len(rows)
    body = bytearray()
    for row, (blocks, light), avg in zip(rows, results, mid):
        local = (blocks*.46 + avg*.54-lo)/(high-lo)
        pace, glint, mode = np.clip(local.T, -.15, 1.15)
        warmth = CLIP(.5 + (pace-.5)*.62 + (glint-.5)*.26 + (mode-.5)*.48)
        energy = CLIP(.83*pace + .17*glint)
        # One short ramp per 4 s, with a separate envelope for the small highlights.
        # Separate timbre and harmonic tendency to avoid conflating brisk,
        # dark recordings with quieter, bright ones. A fifth channel tracks
        # phrase dynamics independently of the short highlights.
        strength = np.array([bar.mean() for bar in np.array_split(light, np.arange(50, len(light), 50))])
        swell = CLIP((np.interp(np.arange(len(blocks)), np.arange(len(strength)), strength)/255-.06)*3.1)
        controls = np.rint(255*np.stack([warmth,energy,CLIP(glint),CLIP(mode),swell],axis=1)).astype('uint8')
        payload = struct.pack('<H',len(blocks)) + controls.tobytes() + light.tobytes()
        header += bytes.fromhex(row['sha256']) + struct.pack('<II', offset+len(body), len(payload))
        body += payload
    dest.write_bytes(header+body)
    print('Wrote', len(rows), 'light tracks,', dest.stat().st_size, 'bytes')


if __name__ == '__main__':
    import tempfile
    parser = argparse.ArgumentParser()
    parser.add_argument('--cache',type=Path, help='Optional developer scratch folder for reusing measurements')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        rows = json.loads((ROOT/'records.json').read_text(encoding='utf-8'))
        results = gather(rows, args.cache or Path(tmp))
        pack(rows, results, ROOT/'listening_light.bin')

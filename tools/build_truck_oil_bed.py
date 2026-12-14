"""Rebuild the truck oil loop from the three registered CC0 kitchen recordings."""

from __future__ import annotations

import argparse
import hashlib
import json
import wave
from pathlib import Path

import numpy as np

RECORDINGS = Path(__file__).resolve().parents[1] / "modules/restaurant/assets/audio/recorded"
RATE = 44100
NAME = "fry_oil_pan.wav"


def recording(filename: str) -> np.ndarray:
    with wave.open(str(RECORDINGS / filename), "rb") as source:
        if source.getnchannels() != 1 or source.getsampwidth() != 2:
            raise ValueError(f"Expected 16-bit mono PCM in {filename}")
        pcm = np.frombuffer(source.readframes(source.getnframes()), dtype="<i2").astype(float)
        source_step = source.getframerate() / RATE
    pcm = np.interp(np.arange(0, len(pcm), source_step), np.arange(len(pcm)), pcm)
    return (pcm - pcm.mean()) / np.std(pcm)


def average(samples: np.ndarray, length: int) -> np.ndarray:
    return np.convolve(samples, np.ones(length) / length, mode="same")


def crackle(samples: np.ndarray) -> np.ndarray:
    # Emphasize brief recorded oil transients, suppressing steady room noise.
    high = samples - average(samples, 13)
    envelope = average(abs(high), 96) / (average(abs(high), 2600) + .025)
    return high * np.clip(envelope - .68, 0, 1.5)


def render() -> bytes:
    base = recording("fry_vegetable_01.wav")
    crisp = recording("fry_meat_01.wav")[:len(base)]
    pops = recording("fry_egg_01.wav")[48000:48000 + len(base)]
    mixed = .63 * base + .65 * crackle(base) + .27 * (crisp - average(crisp, 90)) + .35 * crackle(pops)
    limited = np.tanh(mixed / 4.3) * .89
    overlap = int(.24 * RATE)
    fade = np.linspace(0, np.pi / 2, overlap)
    seam = limited[-overlap:] * np.cos(fade) + limited[:overlap] * np.sin(fade)
    loop = np.r_[seam, limited[overlap:-overlap]]
    return (loop * 32767).astype("<i2").tobytes()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="write to the registered WAV location")
    args = parser.parse_args()
    pcm = render()
    path = RECORDINGS / NAME
    if args.write:
        with wave.open(str(path), "wb") as target:
            target.setparams((1, 2, RATE, 0, "NONE", ""))
            target.writeframes(pcm)
    with wave.open(str(path), "rb") as existing:
        if existing.getframerate() != RATE or existing.readframes(existing.getnframes()) != pcm:
            raise ValueError("The loop differs from the source mix")
    catalog = json.loads((RECORDINGS / "manifest.json").read_text(encoding="utf-8"))
    entry = next(row for row in catalog["frying_derivatives"] if row["file"].endswith("/" + NAME))
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != entry["sha256"] or len(pcm) != 2 * entry["frames"]:
        raise ValueError("Frying loop differs from the registered recording")
    print(NAME, len(pcm) // 2, "frames", digest)


if __name__ == "__main__":
    main()

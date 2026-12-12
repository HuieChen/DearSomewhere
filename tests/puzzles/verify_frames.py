"""Validate actual rendered PNGs from folio_route.gd --layouts without a GPU."""
import argparse
import struct
import zlib
from pathlib import Path

def shape(path):
    with path.open("rb") as stream:
        assert stream.read(8) == b"\x89PNG\r\n\x1a\n", path
        size = None
        while True:
            length, kind = struct.unpack(">I4s", stream.read(8))
            data = stream.read(length)
            assert len(data) == length, path
            assert struct.unpack(">I", stream.read(4))[0] == zlib.crc32(kind + data), path
            if kind == b"IHDR":
                size = struct.unpack(">II", data[:8])
            if kind == b"IEND":
                return size

def verify(directory, primary):
    count = 0
    other = "en" if primary == "zh" else "zh"
    for case in ("A2", "S1", "W", "H1", "R1", "G1"):
        for w,h in ((1920,1080),(1600,900),(1366,768),(960,540)):
            for suffix in ("", "-" + other):
                path = directory / f"{primary}-{case}-width-{w}{suffix}.png"
                actual = shape(path)
                # 1366 by 768 can reserve one column outside the 16:9 game.
                assert actual == (w,h) or ((w,h)==(1366,768) and actual==(1365,768)), (path,actual)
                count += 1
    print(count, "rendered images, six cases, four widths, both languages")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    parser.add_argument("--primary", choices=["zh","en"], default="zh")
    args = parser.parse_args()
    verify(args.directory, args.primary)

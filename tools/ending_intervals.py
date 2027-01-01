"""Locate long frames in an existing five-day --qa-buffer-trace recording."""
import argparse
from array import array
import hashlib
import json
import math
from pathlib import Path
import sys


def report(folder: Path, limit_ms: float) -> list[str]:
    receipt = json.loads((folder / "receipt.json").read_bytes())

    def checked(name):
        data = (folder / name).read_bytes()
        if hashlib.sha256(data).hexdigest() != receipt["hashes"][name]:
            raise ValueError(f"{name} does not match receipt")
        return data

    def ticks(name):
        values = array("q", checked(name))
        if sys.byteorder != "little":
            values.byteswap()
        return values

    post, process, pre = map(ticks, ("frames.bin", "process.bin", "predraw.bin"))
    size = len(post)
    # Quit can leave one process callback without a corresponding draw.
    if not size or len(pre) != size or len(process) not in (size, size + 1):
        raise ValueError("incomplete or mismatched frame buffers")
    sections = json.loads(checked("sections.json"))
    if not sections or sections[0][0] != 0:
        raise ValueError("missing first section")
    sections.append([size, ""])
    hits = []
    count = 0
    for (first, label), (end, _) in zip(sections, sections[1:]):
        if not 0 <= first < end <= size:
            raise ValueError(f"invalid section at {first}")
        if "ending_still" not in label.split():
            continue
        for i in range(max(first, 1), end):
            if not post[i - 1] <= process[i] <= pre[i] <= post[i]:
                raise ValueError(f"out-of-order timestamps at frame {i}")
            count += 1
            gap = post[i] - post[i - 1]
            if gap <= limit_ms * 1000:
                continue
            # Three elapsed intervals, not a CPU/GPU attribution. Include
            # the first frame of each cut even when it follows another shot.
            split = (process[i] - post[i - 1], pre[i] - process[i], post[i] - pre[i])
            offset = (post[i] - post[first]) / 1e6
            hits.append(
                f"{i}\t{label.strip()}\t+{offset:.3f}\t{gap / 1000:.3f}\t"
                + "\t".join(f"{part / 1000:.3f}" for part in split)
            )
    if not count:
        raise ValueError("no ending_still intervals")
    return [
        f"{folder.name} {receipt['revision']} run_passed={receipt['passed']} "
        f"intervals={count} over_{limit_ms:g}ms={len(hits)}",
        "frame\tsection\toffset_s\tgap_ms\tto_process_ms\tto_predraw_ms\tto_postdraw_ms",
        *hits,
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("routes", nargs="+", type=Path, help="directories containing receipt.json")
    parser.add_argument("--over-ms", default=50.0, type=float)
    args = parser.parse_args()
    if not math.isfinite(args.over_ms) or args.over_ms < 0:
        parser.error("expected a finite, nonnegative threshold")
    for folder in args.routes:
        try:
            print("\n".join(report(folder, args.over_ms)))
        except (OSError, ValueError, KeyError, IndexError, TypeError) as exc:
            parser.error(f"{folder}: {exc}")


if __name__ == "__main__":
    main()

"""Check the opening for a single-frame colour jump, optionally against the prior cut."""
import argparse
import json
from pathlib import Path
import subprocess

SOURCE = Path(__file__).resolve().parents[1] / "assets/authoring/opening_20261204/solmere_opening_playback.ogv"


def decode(ffmpeg, path, options):
    return subprocess.check_output([
        ffmpeg, "-nostdin", "-loglevel", "error", "-threads", "2", "-i", str(path),
        "-map", "0:v:0", "-fps_mode", "passthrough", "-threads", "1", *options, "-",
    ])


def fingerprints(ffmpeg, path):
    data = decode(ffmpeg, path, ["-f", "framemd5"]).decode("ascii")
    return [tuple(value.strip() for value in row.split(",")) for row in data.splitlines()
            if row and not row.startswith("#")]


def difference(left, right):
    return sum(abs(a - b) for a, b in zip(left, right)) / (len(left) * 255)


def check(ffmpeg, movie, before):
    raw = decode(ffmpeg, movie, ["-vf", "scale=80:45", "-pix_fmt", "rgb24", "-f", "rawvideo"])
    stride = 80 * 45 * 3
    if len(raw) % stride:
        raise ValueError("Incomplete decoded image")
    frames = [raw[i:i + stride] for i in range(0, len(raw), stride)]
    # Reject an isolated colour jump only when both neighbouring images agree.
    steps = [difference(left, right) for left, right in zip(frames, frames[1:])]
    jumps = [i for i in range(1, len(frames) - 1)
             if min(steps[i - 1:i + 1]) > 0.065
             and difference(frames[i - 1], frames[i + 1]) < 0.38 * min(steps[i - 1:i + 1])]
    result = {"frame_count": len(frames), "isolated_colour_jumps": jumps}
    if before:
        old, new = fingerprints(ffmpeg, before), fingerprints(ffmpeg, movie)
        result["all_timestamps_match"] = [r[:-1] for r in old] == [r[:-1] for r in new]
        result["changed_frames"] = [i for i, (a, b) in enumerate(zip(old, new)) if a != b]
        result["night_repair_matches_previous_frame"] = len(new) > 269 and new[269][-1] == old[268][-1]
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--movie", type=Path, default=SOURCE)
    parser.add_argument("--before", type=Path, help="The supplied delivery before the frame-269 repair")
    args = parser.parse_args()
    report = check(args.ffmpeg, args.movie, args.before)
    print(json.dumps(report, indent=2))
    passed = report["frame_count"] == 626 and not report["isolated_colour_jumps"]
    if args.before:
        passed = (passed and report["all_timestamps_match"] and report["changed_frames"] == [269]
                  and report["night_repair_matches_previous_frame"])
    raise SystemExit(0 if passed else 1)


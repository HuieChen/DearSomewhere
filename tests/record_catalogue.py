"""Offline integrity check for the shop's listening library, including exported byte ranges."""
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import re
import sys
import struct


def check(condition, message):
    if not condition:
        raise ValueError(message)


def audit(project):
    root = project / "assets/record_library"
    rows = json.loads((root / "records.json").read_text(encoding="utf-8"))
    check(len(rows) == 500, "expected exactly 500 sides")
    for key in ("id", "original_md5", "sha256"):
        check(len({r[key] for r in rows}) == len(rows), f"duplicate {key}")
    titles = {re.sub(r"[\W_]", "", r["title"].casefold()) for r in rows}
    check(len(titles) == len(rows), "duplicate title")
    genres = Counter(r["genre"] for r in rows)
    check(len(genres) == 16, "expected 16 shelves")
    offsets = Counter()

    def load_part(bank, part):
        check(part["offset"] == offsets[bank], f"gap or overlap in {bank} at {part['offset']}")
        with (root / bank).open("rb") as file:
            file.seek(part["offset"])
            data = file.read(part["length"])
        check(len(data) == part["length"] and sha256(data).hexdigest() == part["sha256"],
              f"bad range in {bank} at {part['offset']}")
        offsets[bank] += len(data)
        return data

    scans = set()
    covers = set()
    lights = (root / "listening_light.bin").read_bytes()
    check(struct.unpack_from("<4sI", lights) == (b"LP01", len(rows)), "lighting version or side count")
    end_light = 8 + 40 * len(rows)
    for i, r in enumerate(rows):
        name = r["title"]
        digest, start, length = struct.unpack_from("<32sII", lights, 8+i*40)
        check(digest.hex() == r["sha256"] and start == end_light, "wrong lighting strip for "+name)
        blocks, = struct.unpack_from("<H", lights, start)
        steps = length-2-blocks*2
        check(abs(steps*.08-r["seconds"]) < .32 and abs(blocks*4-r["seconds"]) < 4.1,
              "unmatched envelope or colour sections for "+name)
        end_light += length
        check(r["item"] == f"https://www.loc.gov/item/jukebox-{r['id']}/", name)
        check(r["rights"].startswith("https://citizen-dj.labs.loc.gov/loc-jukebox-"), name)
        check(r["date"][:4] <= "1921" and r["artist"] and r["seconds"] > 0, name)
        audio = load_part(r["genre"] + ".bank", r)
        check(audio.startswith(b"OggS") and b"vorbis" in audio[:80], name)
        check(("scan" in r) != ("painting" in r), name)
        if "scan" in r:
            art = r["scan"]
            check(art["source"].startswith("https://tile.loc.gov/"), name)
            scans.add(art["sha256"])
        else:
            art = r["painting"]
            check(art["license"] == "CC0" and art["artist"] and art["title"] and art["reason"], name)
            covers.add(art["sha256"])
        image = load_part("labels.bank", art)
        check((art["format"] == "jpg" and image.startswith(b"\xff\xd8")) or
              (art["format"] == "webp" and image[8:12] == b"WEBP"), f"art for {name}")

    check(end_light == len(lights), "incomplete lighting file")
    check(len(scans) == 496 and len(covers) == 4, "unexpected image reuse or missing art")
    for bank, end in offsets.items():
        check((root / bank).stat().st_size == end, f"trailing data in {bank}")
    print(f"{len(rows)} records, {len(genres)} shelves, {len(scans)} labels, "
          f"{len(covers)} paintings, {sum(offsets.values())} indexed bytes")


if __name__ == "__main__":
    audit(Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1])

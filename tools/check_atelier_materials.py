"""Offline checks for the illustrated folio and envelope stock."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "modules/letter_office/atelier"


def load(name):
    return json.loads((BASE / (name + ".json")).read_bytes())


def verify():
    catalogue, spreads, postage = map(load, ["sources", "spreads", "postage"])
    images = {key: item for key, item in catalogue.items()
              if not item.get("legacy") and "excerpt" not in item}
    # The last index is a dedicated filter over the same mixed leaves.
    ids = [entry for group in spreads[:4] for entry in group]
    assert len(spreads) == 5 and all(len(group) % 6 == 0 for group in spreads)
    clips = {key for key in ids if images[key].get("mask") == "alpha"}
    assert len(clips) == len(spreads[4]) >= 210 and clips == set(spreads[4])
    assert len(ids) >= 1062 and len({images[key]["sha256"] for key in ids}) == len(ids)
    assert sum(images[key]["path"].endswith("/plates.bin") for key in ids) >= 200
    for group in spreads[:4]:
        for first in range(0, len(group), 6):
            pair = group[first:first + 6]
            assert 1 <= len(set(pair) & clips) <= 2, pair
            assert all(key not in clips or n in (2, 5) for n, key in enumerate(pair))
    assert all(not images[key].get("saved_only") for key in ids)
    assert len(postage) == 108 and len({s["sha256"] for s in postage.values()}) == len(postage)
    assert not any(k.startswith(("watercolor_", "ph_")) for k in images)
    rolls = {BASE / "art" / name: [] for name in ("prints.bin", "clippings.bin", "plates.bin")}
    packs = {path: path.read_bytes() for path in rolls}
    for key, item in {**images, **postage}.items():
        assert item["license"] in {"CC0", "Public domain", "Public Domain Mark 1.0", "Apache-2.0"}, key
        assert item["creator"] and item["source"].startswith("https://"), key
        path = ROOT / item["path"].removeprefix("res://")
        if "offset" in item:
            start = item["offset"]
            end = start + item["length"]
            pack = packs[path]
            assert 0 <= start < end <= len(pack), key
            rolls[path].append((start, end))
            data = pack[start:end]
            assert data[:4] == b"RIFF" and data[8:12] == b"WEBP", key
        else:
            data = path.read_bytes()
        assert hashlib.sha256(data).hexdigest() == item["sha256"], key
    for path, spans in rolls.items():
        boundary = 0
        for start, end in sorted(spans):
            assert start == boundary, (path, start, boundary)
            boundary = end
        assert boundary == len(packs[path])
    print(len(ids) // 3, "illustrated pages,", len(ids), "distinct prints,",
          len(clips), "cutouts,", len(postage), "stamps")


if __name__ == "__main__":
    verify()

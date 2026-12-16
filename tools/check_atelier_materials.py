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
    ids = [entry for group in spreads for entry in group]
    assert len(spreads) == 4 and all(len(group) % 6 == 0 for group in spreads)
    assert len(ids) >= 600 and len({images[key]["sha256"] for key in ids}) == len(ids)
    assert len(postage) == 108 and len({s["sha256"] for s in postage.values()}) == len(postage)
    assert not any(k.startswith(("watercolor_", "ph_")) for k in images)
    pack = (BASE / "art/prints.bin").read_bytes()
    spans = []
    for key, item in {**images, **postage}.items():
        assert item["license"] in {"CC0", "Public Domain Mark 1.0", "Apache-2.0"}, key
        assert item["creator"] and item["source"].startswith("https://"), key
        path = ROOT / item["path"].removeprefix("res://")
        if "offset" in item:
            start = item["offset"]
            end = start + item["length"]
            assert path == BASE / "art/prints.bin" and 0 <= start < end <= len(pack), key
            spans.append((start, end))
            data = pack[start:end]
            assert data[:4] == b"RIFF" and data[8:12] == b"WEBP", key
        else:
            data = path.read_bytes()
        assert hashlib.sha256(data).hexdigest() == item["sha256"], key
    boundary = 0
    for start, end in sorted(spans):
        assert start == boundary
        boundary = end
    assert boundary == len(pack)
    print(len(ids) // 3, "illustrated pages,", len(ids), "distinct prints,",
          len(spans), "packed works,", len(postage), "stamps")


if __name__ == "__main__":
    verify()

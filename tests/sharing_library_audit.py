"""Read-only audit of the Sharing Week reader, existing gallery and archive.

Run with Python 3.10+, no third-party packages. Optional --assets points at
an existing, complete project root when this checkout is sparse.
"""
import argparse
from hashlib import sha256
from pathlib import Path
import json
import re
import struct


ROOT = Path(__file__).resolve().parents[1]


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def pair(value):
    require(isinstance(value, list) and len(value) == 2, f"missing translation {value}")
    require(all(isinstance(v, str) and v.strip() for v in value), f"bad pair {value}")


def read_part(path, row):
    with path.open("rb") as stream:
        stream.seek(row["offset"])
        portion = stream.read(row["length"])
    require(len(portion) == row["length"], f"short bank {path.name}")
    require(sha256(portion).hexdigest() == row["sha256"], f"wrong bank {path.name}")
    return portion


def audit(source: Path, brief: Path | None):
    files = [ROOT / "data/sharing/library.json",
             *sorted((ROOT / "scripts/sharing").glob("library*.gd"))]
    require(len(files) >= 4, "missing reader sources")
    texts = [p.read_text("utf-8") for p in files]
    for path, text in zip(files, texts):
        require(not any(line.rstrip() != line for line in text.splitlines()), f"whitespace {path}")
        require(not re.search(r"https?://|HTTP(Client|Request)|user://|FileAccess\.WRITE", text),
                f"reader must not fetch, write user files, or expose addresses: {path}")
    book = json.loads(texts[0])
    atlas = json.loads((ROOT / "data/sharing/atlas.json").read_text("utf-8"))
    regions = {"fables", "food", "fashion", "inner_sleeve", "sleeve_wave",
               "sleeve_orange", "sleeve_night", "sleeve_lamp"}
    pages = {}
    for key, count in (("fables", 4), ("fashion", 6), ("food", 6)):
        edition = book[key]
        for field in ("title", "opening", "by", "credits"):
            pair(edition[field])
        require(len(edition["entries"]) == count, f"wrong spread count {key}")
        pages[key] = 2 * (2 + count)
        for entry in edition["entries"]:
            if "source" not in entry:
                pair(entry["title"])
            if key in ("fables", "fashion"):
                pair(entry["left"])
                pair(entry["right"])
            if key == "fashion":
                pair(entry["caption"])
                pair(entry["note"])
                require(len(entry["looks"]) == 2 and all(1 <= len(g) <= 3 for g in entry["looks"]),
                        "missing flat lay")
                for look in entry["looks"]:
                    regions.update(look)
            if key == "food":
                pair(entry["ingredients"])
                pair(entry["method"])
                require(entry["minutes"] > 0 and entry["servings"] in (1, 2), "missing yield or time")
                for ingredients, method in zip(entry["ingredients"], entry["method"]):
                    require(re.search(r"[0-9]", ingredients) and len(method.splitlines()) == 3, "missing quantities or method")
                    require(all(part.strip() for part in method.splitlines()), "empty step")
                for item in entry["drawings"]:
                    rel = f"modules/restaurant/assets/prepared_food/{item}.png"
                    require((source / rel).is_file() and rel in texts[1], f"missing ingredient {rel}")
    recipe = book["food"]["entries"][3]
    pair(recipe["note"])
    require(recipe["source"] == "kitchen_tomato_noodles", "wrong recipe for chef's note")
    require("Kitchen.starter" in texts[1], "must use the kitchen's own starter")
    require({row["title"][1] for row in book["fables"]["entries"]} ==
            {"The Prophet", "The Rogue and the Oracle", "The Traveller and Fortune",
             "The Farmer and Fortune"}, "unreviewed fable")
    if brief:
        manuscript = brief.read_text("utf-8")
        # The new edition expands the original short captions and recipe cards.
        for sentence in recipe["note"]:
            require(sentence in manuscript, "salt note changed")
        for volume in ("food", "fashion"):
            require(book[volume]["title"][0] in manuscript, "wrong book")
        for word, row in zip(["玉米", "番茄", "面包"], book["food"]["entries"]):
            require(word in row["ingredients"][0] and word in manuscript, "wrong home recipe")
    require(all("Y2K" in line for line in book["fashion"]["opening"]), "missing date context")
    require(all("{ml}" in s for s in recipe["ingredients"]), "missing kitchen water measure")
    plate_root = source / "assets/bookshop/plates"
    gallery = json.loads((plate_root / "credits.json").read_text("utf-8"))
    plates = {}
    for row in book["fables"]["entries"]:
        item = row["plate"]
        rights = gallery[item]
        digest = sha256((plate_root / f"{item}.jpg.bin").read_bytes()).hexdigest()
        require(digest == rights["sha256"] and rights["license"] == "CC0", f"unverified {item}")
        plates[item] = [rights["object"], digest]
    require(len(plates) == 4, "plate repeated")
    library = source / "assets/record_library"
    rows = {row["id"]: row for row in json.loads((library / "records.json").read_text("utf-8"))}
    sides = {}
    for number in book["records"]["selection"]:
        row = rows[number]
        require(row["genre"] in ("blues", "jazz", "sonic"), "bank not enabled")
        require(int(row["date"][:4]) <= 1922 and row["artist"] and row["title"]
                and row["rights"] and row["scan"]["source"], f"incomplete credits {number}")
        sound = read_part(library / (row["genre"] + ".bank"), row)
        sleeve = read_part(library / "labels.bank", row["scan"])
        require(sleeve.startswith(b"\xff\xd8") and sound.startswith(b"OggS"), f"format {number}")
        rate = struct.unpack_from("<I", sound, sound.index(b"\x01vorbis") + 12)[0]
        end = struct.unpack_from("<Q", sound, sound.rindex(b"OggS") + 6)[0]
        require(abs(end / rate - row["seconds"]) < .01, f"length {number}")
        sides[number] = [row["title"], row["artist"], row["seconds"], row["rights"],
                         row["sha256"], row["scan"]["sha256"]]
    require(len(sides) == 4, "require four different records")
    atlases = {}
    for region in sorted(regions):
        require(region in atlas, f"missing artwork {region}")
        sheet, x, y, w, h = atlas[region]
        if sheet not in atlases:
            with (ROOT / f"assets/authoring/sharing_0102/{sheet}.png").open("rb") as art:
                header = art.read(24)
            require(header[:8] == b"\x89PNG\r\n\x1a\n" and header[12:16] == b"IHDR", f"not a PNG {sheet}")
            atlases[sheet] = struct.unpack(">II", header[16:24])
        width, height = atlases[sheet]
        require(0 <= x < x + w <= width and 0 <= y < y + h <= height, f"outside sheet {region}")
    return {"printed_pages_per_locale": pages, "plates": plates, "sides": sides,
            "atlas_regions": len(regions), "sheet_sizes": atlases,
            "manuscript_checked": bool(brief), "engine_checked": False}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--assets", type=Path, default=ROOT)
    parser.add_argument("--brief", type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(args.assets, args.brief), ensure_ascii=False, indent=2))

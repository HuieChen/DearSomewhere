"""Build an offline gallery from a successful tests/bookshop_album.gd capture."""
import argparse
import json
import re
import shutil
import struct
from pathlib import Path
from zipfile import ZipFile


def capture(source: Path) -> list[dict]:
    pages = json.loads((source / "index.json").read_text(encoding="utf-8"))
    log = (source / "log.txt").read_text(encoding="utf-8")
    if not re.search(rf"ALBUM_END {len(pages)} images \d+ checks \[\]", log):
        raise ValueError("A full error-free capture is required")
    return pages


def assemble(source: Path, dest: Path, revisit: Path | None = None, covers: Path | None = None, reframed: Path | None = None) -> None:
    pages = capture(source)
    folders = {p["id"]: source for p in pages}
    if revisit:
        extra = capture(revisit)
        at = next(i for i, page in enumerate(pages) if page["id"] == "notes") + 1
        pages[at:at] = extra
        folders.update({p["id"]: revisit for p in extra})
    if covers:
        extra = capture(covers)
        if len(extra) != 181 or any(not p["id"].startswith("jacket-") for p in extra):
            raise ValueError("Missing cover plates")
        if reframed:
            changes = {p["id"]: p for p in capture(reframed)}
            if not set(changes).issubset({p["id"] for p in extra}):
                raise ValueError("Unknown replacement cover")
            extra = [changes.get(p["id"], p) for p in extra]
        museum = Path(__file__).resolve().parents[1] / "assets/bookshop/plates/credits.json"
        credits = json.loads(museum.read_text(encoding="utf-8"))
        for page in extra:
            page["collection"] = credits[page["id"].removeprefix("jacket-")]["object"]
        pages.extend(extra)
        folders.update({p["id"]: covers for p in extra})
        if reframed:
            folders.update({key: reframed for key in changes})
    ids = [page["id"] for page in pages]
    if len(set(ids)) != len(ids) or not {"blind", "second", "returning"} <= set(ids):
        raise ValueError("Incomplete capture or duplicate page ID")
    root = dest / "Bookshop"
    images = root / "images"
    images.mkdir(parents=True, exist_ok=True)
    template = Path(__file__).resolve().parents[1] / "design/bookshop/album.html"
    data = json.dumps(pages, ensure_ascii=False).replace("<", r"\u003c")
    html = root / "index.html"
    html.write_text(template.read_text(encoding="utf-8").replace("__ALBUM_JSON__", data),
                    encoding="utf-8")
    zip_path = dest / "书店操作图册.zip"
    with ZipFile(zip_path, "w") as archive:
        archive.write(html, html.relative_to(dest))
        for name in ids:
            if not re.fullmatch(r"[\w-]+", name):
                raise ValueError(name)
            p = folders[name] / "images" / (name + ".png")
            with p.open("rb") as f:
                header = f.read(24)
            if (header[:8] != b"\x89PNG\r\n\x1a\n" or
                    struct.unpack(">II", header[16:24]) != (1600, 900)):
                raise ValueError(p)
            copy = images / p.name
            shutil.copyfile(p, copy)
            archive.write(copy, copy.relative_to(dest))
    with ZipFile(zip_path) as archive:
        if archive.testzip() is not None or len(archive.namelist()) != len(ids) + 1:
            raise ValueError("Archive verification failed")
    print(f"Verified {len(pages)} screenshots, {zip_path.stat().st_size} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("dest", type=Path)
    parser.add_argument("--revisit", type=Path, help="Optional separate capture of the saved notes")
    parser.add_argument("--covers", type=Path, help="Separate in-engine capture of every volume")
    parser.add_argument("--reframed", type=Path, help="Recapture of paintings with adjusted crop")
    args = parser.parse_args()
    assemble(args.source, args.dest, args.revisit, args.covers, args.reframed)

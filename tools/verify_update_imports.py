"""Preflight the self-contained imports in a Dear Somewhere update ZIP.

An unchanged resource can stay in the PCK. When replacing its import record
in the ZIP, ship its actual imported data alongside it. Even the same path in
the PCK could refer to an older version of the artwork.
"""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import zipfile


TARGET = re.compile(r'^\s*path(?:\.[\w.-]+)?\s*=\s*"res://([^"]+)"', re.MULTILINE)


def write_inventory(pack: zipfile.ZipFile, directory: Path) -> None:
    """Stage a verified update for tools/pack_runtime_inventory.gd."""
    directory = directory.resolve()
    directory.mkdir(parents=True, exist_ok=False)
    entries = []
    for info in pack.infolist():
        if info.is_dir():
            continue
        name = info.filename
        if ":" in name or "\\" in name or any(part in ("", ".", "..") for part in name.split("/")):
            raise ValueError(f"Invalid resource path {name!r}")
        # Keep packed resource names independent of Windows path rules.
        source = directory / f"{len(entries)}.bin"
        data = pack.read(info)
        source.write_bytes(data)
        entries.append({
            "path": "res://" + name,
            "source": source.as_posix(),
            "sha256": hashlib.sha256(data).hexdigest(),
        })
    manifest = {"entries": entries, "total_entries": len(entries)}
    (directory / "inventory.json").write_text(json.dumps(manifest), encoding="utf-8")


def verify(archive: Path, inventory: Path | None = None) -> int:
    with zipfile.ZipFile(archive) as pack:
        duplicates = [p for p, n in Counter(pack.namelist()).items() if n > 1]
        if duplicates:
            raise ValueError(f"Duplicate entries in {archive}: {duplicates}")
        bad = pack.testzip()
        if bad:
            raise ValueError(f"Failed CRC in {archive}: {bad}")
        entries = {entry.filename: entry.file_size for entry in pack.infolist()}
        missing = []
        checked = 0
        for meta in entries:
            if not meta.endswith(".import"):
                continue
            text = pack.read(meta).decode("utf-8-sig")
            for path in TARGET.findall(text):
                checked += 1
                if not entries.get(path):
                    missing.append(f"{meta} -> {path}")
        if missing:
            raise ValueError("Missing or empty imported data\n" + "\n".join(missing))
        if inventory is not None:
            write_inventory(pack, inventory)
        return checked


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--inventory", type=Path, help="New staging directory for a native PCK update")
    args = parser.parse_args()
    try:
        print(f"Verified {verify(args.archive, args.inventory)} import targets in {args.archive}")
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        parser.exit(1, f"{error}\n")

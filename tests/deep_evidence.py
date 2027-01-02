"""Independent checks for the counter, protected originals, and numeric keys.

python -B tests/deep_evidence.py [--inventory <external-directory>]
No engine, player profile, network, or output inside the project required.
"""
from collections import Counter
from itertools import permutations
from pathlib import Path
import argparse
import csv
import hashlib
import json
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
ORIGIN = "0665538cc47d8492258ef76866e5c4d4063b52cc"


def read(path):
    return (ROOT / path).read_text(encoding="utf-8-sig")


def data(path):
    return json.loads(read(path))


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def solve(puzzle):
    # Do not consult the stored solution while generating the possibilities.
    width = puzzle["size"]
    height, across = puzzle["box"]
    digits = range(1, width + 1)
    squares = [(x, y) for x in digits for y in digits]
    choices = []
    cover = Counter()
    for cage in puzzle["cages"]:
        cells = list(map(tuple, cage["cells"]))
        cover.update(cells)
        choices.append((cells, [v for v in permutations(digits, len(cells)) if sum(v) == cage["sum"]]))
    assert cover == Counter(squares)
    values = {(r, c): v for r, c, v in puzzle["givens"]}
    answers = []

    def options(pos):
        row, col = pos
        return set(digits).difference(
            val for (r, c), val in values.items()
            if r == row or c == col or
            ((row - 1) // height, (col - 1) // across) == ((r - 1) // height, (c - 1) // across)
        )

    def visit():
        missing = {p: options(p) for p in squares if p not in values}
        for cells, patterns in choices:
            left = [v for v in patterns if all(
                v[i] in missing[p] if p in missing else v[i] == values[p]
                for i, p in enumerate(cells))]
            if not left:
                return
            for i, p in enumerate(cells):
                if p in missing:
                    missing[p].intersection_update(v[i] for v in left)
        if not missing:
            answers.append([[values[r, c] for c in digits] for r in digits])
        else:
            cell = min(missing, key=lambda p: len(missing[p]))
            for value in missing[cell]:
                values[cell] = value
                visit()
                del values[cell]

    visit()
    return answers


def baseline(path):
    return subprocess.check_output(["git", "-C", str(ROOT), "show", ORIGIN + ":" + path])


def protect():
    locks = {}
    for rel in ("data/campaign/five_days.json", "data/campaign/inspection_pages.json",
                "data/campaign/attic_manuscripts.json", "data/campaign/grandma_photos.json",
                "data/dialogue/supplied_20261116.json", "data/sharing/letters.json",
                "scripts/campaign/grandma_notebook.gd", "scripts/campaign/heirloom_words.gd"):
        previous = baseline(rel)
        current = (ROOT / rel).read_bytes().replace(b"\r\n", b"\n")
        if rel == "data/sharing/letters.json":
            # Only the notice and replies specific to a posted card were added
            # or revised. Keep all original correspondence byte-locked.
            old = json.loads(previous)
            updated = json.loads(current)
            assert updated.pop("notice") != old.pop("notice")
            assert set(updated.pop("card_replies")) == {"C04", "C05", "C06", "C10", "Anne"}
            assert updated == old, rel
            assert digest(current) == "0e9635d71edcbc7d45344206192d5926ca38f0fb3784be6bc4edb991a3dc1366", rel
        else:
            assert current == previous.replace(b"\r\n", b"\n"), rel
        locks[rel] = digest(current)
    for name in ("sea_letters.json", "atelier/shore_mail.gd", "atelier/leaves.gd", "atelier/workbench.gd"):
        path = "modules/letter_office/" + name
        previous = baseline(path)
        assert read(path) == previous.decode("utf8").replace("\r\n","\n"), path
        locks[path] = digest(previous)
    for item in ("day_marks.gd", "sea_enclosure.gd"):
        assert not (ROOT / "modules/letter_office/atelier" / item).exists()
        assert item not in read("export_presets.cfg")
    # Outside the desk, the town's quickbar also opens replies.
    for path in ["scripts/rebuild/final_playable.gd", "scripts/campaign/campaign_paper.gd"]:
        assert "reply_medium" not in read(path)
    return locks


def text_inventory(folder):
    # JSON pointer + original hash for editorial review. Code strings may
    # include test IDs and resource paths. They are candidates, never edits.
    def items(value, path):
        if isinstance(value, dict):
            for key, child in value.items():
                yield from items(child, path + "/" + key.replace("~","~0").replace("/","~1"))
        elif isinstance(value, list):
            for i, child in enumerate(value):
                yield from items(child, path + "/" + str(i))
        elif isinstance(value, str):
            yield path, value

    out = folder / "text-inventory.csv"
    paths = sorted(p for root in ["data", "scripts", "modules", "assets/bookshop/library"]
                   for p in (ROOT / root).rglob("*") if p.suffix in (".gd", ".json"))
    total = 0
    with out.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["source", "position", "language_hint", "sha256", "review", "copy"])
        for p in paths:
            if p.suffix == ".json":
                rows = items(data(p), "")
            else:
                rows = ((str(n) + ":" + str(m.start()), m[1]) for n, line in enumerate(read(p).splitlines(), 1)
                        for m in re.finditer(r'"([^"\\]*(?:\\.[^"\\]*)*)"', line))
            for position, text in rows:
                is_zh = re.search("[一-鿿]", text)
                if not is_zh and not re.search("[a-zA-Z]{2} [a-zA-Z]{2}", text):
                    continue
                flag = "check cadence" if re.search(r"(?:[一-鿿]{1,4}。){3}", text) else "source protected"
                writer.writerow([p.relative_to(ROOT).as_posix(), position, "zh" if is_zh else "en?",
                                 digest(text.encode()), flag, text])
                total += 1
    print("candidate strings", total, out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--inventory", type=Path)
    args = parser.parse_args()
    problem = data("data/campaign/killer_sudoku.json")
    assert solve(problem) == [problem["solution"]]
    impossible = dict(problem, cages=[dict(problem["cages"][0], sum=2), *problem["cages"][1:]])
    assert not solve(impossible)
    originals = protect()
    print("one solution, impossible cage rejected", json.dumps(originals, indent=2))
    if args.inventory:
        args.inventory.mkdir(parents=True, exist_ok=True)
        text_inventory(args.inventory)

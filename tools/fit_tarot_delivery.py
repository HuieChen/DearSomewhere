"""Fit the follow-up after a card observation from editorial annotations.
Uses only local labels, never article text, user questions or player sessions.
Run with --check to verify the data shipped with the game.
"""
from collections import Counter, defaultdict
from pathlib import Path
import csv
import json
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools/tarot_reading_notes.tsv"
TARGET = ROOT / "data/tarot_table/delivery.json"
MODES = ("scene", "risk", "action")


def fit(rows):
    # Equalise multiple examples on the same page for a single position.
    votes = defaultdict(Counter)
    counts = Counter((r["url"], r["role"]) for r in rows)
    for row in rows:
        assert row["mode"] in MODES and row["note"] and row["author"]
        key = row["url"], row["role"]
        votes[key[1]][row["mode"]] += 1 / counts[key]
    # A single article or an exact tie shouldn't force an instruction.
    return {role: max(MODES, key=lambda m: (v[m], m == "scene"))
            if sum(v.values()) >= 1.99 and max(v.values()) > sum(v.values()) / 2 else "scene"
            for role, v in sorted(votes.items())}


def check_text(policy):
    data = json.loads(TARGET.with_name("observations.json").read_text("utf8"))
    roles = json.loads(TARGET.with_name("questions.json").read_text("utf8"))["roles"]
    assert set(policy) <= set(roles)
    assert set(data["meeting"]) == set(map(str, range(78)))
    assert set(map(str, range(36, 50))) <= set(data["detail"])
    for section in ("detail", "meeting", "examples"):
        for key, entry in data[section].items():
            assert key.split("/")[-1] in data["meeting"], key
            pairs = [entry] if section == "detail" else entry
            assert len(pairs) == (1 if section == "detail" else 2), key
            for pair in pairs:
                assert len(pair) == 2 and all(isinstance(t, str) and t.strip() for t in pair), key


if __name__ == "__main__":
    with SOURCE.open(encoding="utf8") as fp:
        rows = list(csv.DictReader(fp, delimiter="\t"))
    urls = set(r["url"] for r in rows)
    print(len(rows), "notes,", len(urls), "pages,", len({r["author"] for r in rows}), "bylines")
    policy = fit(rows)
    check_text(policy)
    text = json.dumps(policy, indent=2) + "\n"
    if "--check" in sys.argv:
        assert TARGET.read_text("utf8") == text, "re-run tools/fit_tarot_delivery.py"
    else:
        TARGET.write_text(text, encoding="utf8", newline="\n")
    print(text)

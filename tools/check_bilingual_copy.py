"""Check paired UI literals and the workshop and kitchen dictionaries.

This complements the in-engine locale checks. Computed strings, names, player
writing and words in artwork require separate review.
"""
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
DICTIONARIES = (
    "modules/restaurant/data/kitchen_en.json",
    "modules/letter_office/workshop_en.json",
    "modules/letter_office/studio/assets/languages.json",
)
QUOTED = r'"((?:\\.|[^"\\])*)"'
PAIR = re.compile(r"(?<!\w)(?:_tr|tr2|_t|L|words)\(\s*" + QUOTED + r"\s*,\s*" + QUOTED + r"\s*\)")
HAN = re.compile(r"[\u3400-\u9fff]")
SLOT = re.compile(r"%[0-9.]*[dsf]|\{\w+\}")


def check(zh: str, en: str, location: str) -> None:
    if not zh.strip() or not en.strip():
        raise ValueError(f"Missing text at {location}")
    if HAN.search(en):
        raise ValueError(f"Chinese in English at {location}: {en[:48]}")
    if sorted(SLOT.findall(zh)) != sorted(SLOT.findall(en)):
        raise ValueError(f"Different placeholders at {location}: {zh[:48]} / {en[:48]}")


def main() -> None:
    records = literals = 0
    for path in DICTIONARIES:
        for zh, en in json.loads((ROOT / path).read_text("utf8")).items():
            check(zh, en, f"{path} {zh[:30]}")
            records += 1
    for folder in ("scripts", "modules"):
        for path in sorted((ROOT / folder).rglob("*.gd")):
            source = path.read_text("utf8")
            for match in PAIR.finditer(source):
                line = source.count("\n", 0, match.start()) + 1
                check(*match.groups(), f"{path.relative_to(ROOT)}:{line}")
                literals += 1
    print(f"DICTIONARY_ENTRIES {records} INLINE_PAIRS {literals}")


if __name__ == "__main__":
    main()

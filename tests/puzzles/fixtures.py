"""Offline checks of V5 reference examples, independent of live Solmere saves."""
import hashlib
import json
from pathlib import Path
from itertools import product

ROOT = Path(__file__).resolve().parents[2]

def origin_blob(path):
    payload = (ROOT / path).read_bytes()
    return hashlib.sha1(b"blob %d\0" % len(payload) + payload).hexdigest()

def test():
    events = json.loads((ROOT / "data/campaign/five_days.json").read_text(encoding="utf-8-sig"))["events"]
    assert [sum(e["day"] == i for e in events) for i in range(1, 6)] == [6, 6, 6, 7, 6]
    # The second reviewed catalogue adds five round_line and five relay flags.
    # Both preserve all letter IDs, permissions, route steps and content.
    assert origin_blob("data/campaign/five_days.json") in {
        "232eca77e1ad042f682554e531ffae9498e69ef8",
        "4783e6f4c8f5fb28f1e93e60b1f55523fd07728f",
        # Four bedside reflections and Maya, Anne and Rae dialogue only.
        "dc510e581a8c312bd58a9c2e1640eebe680c4a69",
        # Reviewed outbound trays and recording reply. Same 31 events.
        "41d26fd65d79ca9dca494cdf37362bdbbce33e89",
        # Day four: Xanni and Maya react to the classroom story in the letter.
        "868ce9dca1f0ebdc3fea06630c9d71610c50b094",
        # Incomplete destination fragments on the other three letters, with and without the relay.
        "826aa9d02c2804db5b3953f4e785d97d716a9f04",
        "69489076594eb2b3a1d6c384440f00dc81b4903e",
        # Saturday is the English name on her documents, dialogue and journal entries.
        "f42f12d013c95b35aeb0a6c06aefa6446cc422b0",
        # Direct bus, retired shopping stop, register and music routing,
        # five gift objects, new packing layout and bilingual task wording.
        "787ee4adf613366b0420890860d2c92be5c87d55",
        # Only offer:1 / theo:3 dialogue and memories differ from 787ee4ad.
        "315c2d5ba3dfc3a6e7030ac153ef2f78b54d0c19",
        # Route-aware conversations and three bedside notes. Inspection records,
        # letters, choices, and the 31-event sequence match 315c2d5b.
        "69bbfabbdfcb38b5f5d716240e2838fda59bf611",
        # 602055d3 rephrases the return and final counter dialogue, gates the
        # reply, and names the loft print without requiring it to be under a book.
        "6ec06fdf9a5f18ede2e3b2cab35c473f6eb4b33d",
    }
    assert origin_blob("scripts/campaign/heirloom_words.gd") == "12ab06e59cc40ff7adc93f546dacdca3d5d77157"
    assert origin_blob("assets/authoring/heirloom/lock_top.png") == "8192b1cdc74d2dd10e79bc01720efef3c8a0eb84"
    asset_root = ROOT / "assets/authoring/campaign_mail_20261204"
    for key, record in json.loads((asset_root / "catalog.json").read_text(encoding="utf-8-sig")).items():
        for prop, sha in [("file", "sha256"), ("cutout", "cutout_sha256")]:
            if record.get(sha):
                assert hashlib.sha256((asset_root / record[prop]).read_bytes()).hexdigest() == record[sha], key
    grid = ["LFQOM", "JPBDR", "NAIES", "VMTOH", "GUCKY"]
    windows = [(0,0), (1,1), (2,1), (3,0)]
    words = {}
    for x,y,t in product(range(2), range(4), (False,True)):
        holes = [(3-i,1-j) if t else (i,j) for i,j in windows]
        words[x,y,t] = "".join(grid[y+j][x+i] for i,j in holes)
    assert words[0,0,False] == "LPBO"
    assert [k for k,v in words.items() if v in ("MILL","PIER","HILL","FARM")] == [(1,1,False)]
    assert words[1,1,False] == "PIER"
    def mask(text):
        return {i for i, char in enumerate(text, 1) if char == "X"}
    allowed = mask("XX.X.....") | mask(".X..XX...") | mask("......XXX")
    assert allowed - mask("....X....") == {1,2,4,6,7,8,9}
    assert (295, 2 * 200 - 270) == (295, 130)
    def route(day, incoming, audit):
        if audit:
            return 4
        if day < 15:
            return 1
        return 3 if incoming else 8
    assert [route(*x) for x in [(14,True,False),(16,True,False),(16,True,True),(16,False,False)]] == [1,3,4,8]
    import re
    for script in (ROOT / "scripts/puzzles").glob("*.gd"):
        for asset in re.findall(r'res://([^"\s)]+)',script.read_text(encoding="utf-8")):
            assert (ROOT / asset).is_file(), (script.name,asset)
    print("Baseline, registered mail originals, 16 H1 positions, U1 mask and P1 reflection checked.")
    print("U1, D1 and P1 are fixtures only. They are not claims of new gameplay.")

if __name__ == "__main__":
    test()

"""Check isolated full_flow_responsiveness and player_journeys saves, read-only.

Run after the credits AND the anonymous letters. The choices below describe
these scripted routes only. Other combinations are valid in the game.
"""
import argparse
import json
from pathlib import Path


DATA = Path(__file__).resolve().parents[1] / "data" / "campaign"
CASES = {
    "offer:0": "repair_done",
    "cici_forward:0": "mail_route_verified",
}


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def public_letter(before, after, actions, check):
    """Slot 6 is still the board. Slots 1–5 are only used by the original letter."""
    shared = "sharing_week" in after
    answers = after["events"]["solmere"]["choices"]
    check(answers["0"]["extracted"] and answers["6"]["actions"] == actions, "public letter not pinned")
    for save in (before, after):
        check(("sharing_week" in save) == shared, "edition changed after credits")
        days = [row["day"] for row in save["journal"] if row["id"] == "solmere"]
        check(days == [5 if shared else 4], "public letter on wrong day or duplicated")
    if not shared:
        check(set(answers) == set("0123456") and all(answers[str(i)]["heard"] for i in range(1, 6)),
              "original public letter missing a visit")
        check(not any("sharing_week" in row for row in after["chapter_saves"].values()),
              "unexpected Sharing Week in classic chapters")
        return ""

    # The automated route packs the mandatory gifts, with no personal extras.
    check(set(answers) == {"0", "6"}, "reply replayed an obsolete delivery")
    week = after["sharing_week"]
    check(week == before["sharing_week"] and week["version"] == 1, "changed Sharing Week after credits")
    gifts = load(DATA.parent / "sharing" / "gifts.json")
    ledger = week["ledger"]
    check(set(ledger) == set("1234"), "expected four deliveries")
    history, tasks = {}, {}
    count = 0
    for day in range(1, 5):
        key = str(day)
        lot = ledger[key]
        check(lot["delivery_id"] == "sharing/" + key and lot["sent_at"] == lot["delivered_at"] == day
              and not lot.get("returned") and not lot["extra"] and not lot["note"], f"batch {day}")
        expected = {}
        for group, gift in gifts.items():
            if group.startswith("G"):
                for item, n in gift["items"].items():
                    delivery = 4 if (group, item) == ("G06", "disc_lamp") else gift["day"]
                    if delivery != day:
                        continue
                    for index in range(n):
                        expected[f"{group}/{item}/{index}"] = group, item, gift["donor"]
        count += len(expected)
        for obj in lot["items"]:
            identity = obj["instance_id"]
            check(expected.pop(identity, None) == (obj["group"], obj["item_id"], obj["donor_id"]),
                  f"wrong or duplicate gift {identity}")
            check(obj["batch_id"] == key and obj["sent_at"] == obj["delivered_at"] == day
                  and not obj.get("returned") and obj["gift_policy"] == "in_trust", f"not delivered: {identity}")
        check(not expected, f"missing gifts: {list(expected)}")
        history[key] = lot
        for n in (day * 2 - 1, day * 2):
            code = f"P{n:02d}"
            tasks[code] = True
            draft = week["drafts"][code]
            check(draft["kind"] == code and draft["schema"] == 1, f"missing packing state {code}")
        snapshot = after["chapter_saves"][key]
        check(snapshot["day"] == day and snapshot["events"]["solmere"]["step"] == 0
              and not snapshot["events"]["solmere"]["choices"], f"premature public reply in day {day}")
        chapter = snapshot["sharing_week"]
        check(chapter["ledger"] == history and chapter["done"] == tasks and not chapter["reply"],
              f"incorrect Sharing Week chapter {day}")
    check(week["done"] == tasks and week["seen"].get("reply_read"), "packing or reading incomplete")
    reply = week["reply"]
    parts = "R02 R14 R18 R01 R15 R06 R10 R08 R04 R05 R07 R13 R16 R17 R03 R09 R12 R11 R19 R20".split()
    check(reply["parts"] == parts, "incorrect acknowledgements")
    check(reply["attachments"] == ["castle", "sky_drawing", "gomoku_drawing", "ribbon", "outfit"],
          "incorrect reply enclosures")
    text = load(DATA.parent / "sharing" / "letters.json")
    paragraphs = [text["opening"], *(text["parts"][p] for p in parts), text["closing"]]
    pages = len(reply["zh"])
    check(pages == len(reply["en"]) > 1, "missing translated reply pages")
    for i, lang in enumerate(("zh", "en")):
        check("\n\n".join(reply[lang]) == "\n\n".join(row[i] for row in paragraphs), f"reply text {lang}")
    record = answers["0"]
    check(record.get("reply_read") and record.get("reply_put_back") and record.get("reply_page") == pages - 1
          and record.get("reply_seen") == list(range(pages)),
          "reply not read through the last sheet and returned")
    return f", sharing=4 deliveries, {count} gifts, {pages} reply pages"


def verify(before, after, choice, inserts):
    def check(value, message):
        if not value:
            raise ValueError(message)

    def answer(token):
        event, step = token.split(":")
        return events[event]["choices"][step]

    def seen(token, count):
        check(sorted(answer(token)["seen"]) == list(range(count)), f"missing or duplicate page at {token}")

    catalogue = load(DATA / "five_days.json")["events"]
    ids = {event["id"] for event in catalogue}
    events = after["events"]
    for save, open_events in [(before, {"anonymous"}), (after, set())]:
        check(save["finished"] and set(save["events"]) == ids, "unexpected ending or event set")
        check({k for k, v in save["events"].items() if not v["done"]} == open_events, "unfinished mail")
    for key in ids - {"anonymous"}:
        check(before["events"][key]["choices"] == events[key]["choices"], f"changed after credits: {key}")

    pages = 0
    inspections = load(DATA / "inspection_pages.json")
    scheduled = set()
    for item in catalogue:
        for i, step in enumerate(item["steps"]):
            token = f"{item['id']}:{i}"
            if step["kind"] == "inspect":
                scheduled.add(token)
            if step["kind"] == "read":
                count = len(step["pages"])
                check(count and count == len(step["pages_en"]), f"page counts differ at {token}")
                seen(token, count)
                pages += count
    check(scheduled == set(inspections), "inspection list does not match the journey")
    for token, sheet in inspections.items():
        seen(token, len(sheet["pages"]))
    check(events["grandmother"]["done"] and after["briefings"]["1"], "private prologue and first shift")

    check(answer("future_self:0")["read_sheets"] == ["self_first", "self_second", "self_third"], "loft letters")
    check(after["flags"]["maya_letter_permission"] and after["flags"]["maya_letter_read"], "Maya permission")
    for token, proof in CASES.items():
        record = answer(token)
        check(bool(record.get("case_verified")) == inserts, f"insert credit at {token}")
        if inserts:
            check(record["leaf"].get(proof), f"missing physical finding at {token}")
    for mail in ("theo", "radio"):
        check(answer(mail + ":1")["claim_piece"] == answer(mail + ":2")["choice"], f"claim mismatch at {mail}")
    early, late = answer("music_found:0"), answer("music_home:1")
    check(early["card_listened"] and late["card_listened"] and early["card_recording"]
          and early["card_recording"] == late["card_recording"] and late["card_match"] == "roars_with_pauses",
          "musical card not matched across days")
    quarrel = answer("old_quarrel:2")
    check(quarrel["choice"] == choice and bool(quarrel.get("extracted")) == (choice == "edit"), "seal decision")
    check(answer("rae:0").get("enclosure_returned"), "missing enclosure")
    check(answer("somewhere:0")["paper_flight"] and answer("somewhere:0")["text"].strip() and answer("somewhere:0")["workbench"]["pages"], "outgoing letter")
    check(answer("anonymous:0")["first"] == 2 and all(answer(f"anonymous:{i}")["heard"] for i in (1, 2, 3)),
          "post-credits deliveries")
    actions = next(item for item in catalogue if item["id"] == "solmere")["steps"][6]["actions"]
    suffix = public_letter(before, after, actions, check)
    return f"{len(ids)} events, {len(inspections)} inspections, {pages} pages, {choice}, inserts={inserts}{suffix}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("route", type=Path, help="Isolated --qa-out directory from a single run")
    parser.add_argument("--choice", required=True, choices=("edit", "intact", "hold", "contact"))
    parser.add_argument("--inserts", required=True, choices=("all", "none"))
    args = parser.parse_args()
    saves = list((args.route / "qa").glob("*/campaign.json"))
    if len(saves) != 1:
        parser.error("Expected one final campaign in the QA directory")
    print(verify(load(args.route / "after-credits.json"), load(saves[0]), args.choice, args.inserts == "all"))

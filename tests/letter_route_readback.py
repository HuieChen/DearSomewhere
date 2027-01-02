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
RESIDENT_QUESTIONS = {
    "portfolio:0", "xanni:0", "food_application:2", "theo:4", "recipe:3", "war_letter:2",
    "cici_forward:2", "blank:2", "maya_fracture:1", "maya_private:0", "rae:2", "radio:3",
    "cover_letter:2", "performance:0",
}
# The single-card wording differs from the group acknowledgement in letters.json.
POSTCARD_REPLY = [
    "卡片也收到了。我们把一张小回卡放进了这封信。",
    "The card arrived too. We’ve tucked a little card of our own into this letter.",
]


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def public_letter(before, after, actions, check, *, inserts=True, ask_residents=None, clicks=None):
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

    # Use the actual follow-up choices, independently of Anne's old-letter decision.
    heard = {f"{event}:{step}" for event, record in after["events"].items()
             for step, response in record["choices"].items()
             if isinstance(response, dict) and response.get("stayed_to_talk")}
    if ask_residents is None:
        ask_residents = bool(heard)
    questions = RESIDENT_QUESTIONS if inserts else RESIDENT_QUESTIONS - {"cici_forward:2"}
    check(heard == (questions if ask_residents else set()), f"unexpected resident questions: {sorted(heard)}")
    check(set(answers) == {"0", "6"}, "reply replayed an obsolete delivery")
    week = after["sharing_week"]
    check(week == before["sharing_week"] and week["version"] == 1, "changed Sharing Week after credits")
    gifts = load(DATA.parent / "sharing" / "gifts.json")
    check(gifts["G08"]["items"] == {"board_game": 1}, "Arthur sends just the boxed board game")
    ledger = week["ledger"]
    check(set(ledger) == set("1234"), "expected four deliveries")
    history, tasks = {}, {}
    expected_clicks = []
    count = 0
    for day in range(1, 5):
        key = str(day)
        lot = ledger[key]
        card = ask_residents and day == 4
        check(lot["delivery_id"] == "sharing/" + key and lot["sent_at"] == lot["delivered_at"] == day
              and not lot.get("returned") and lot["extra"] == (["C04"] if card else []) and not lot["note"],
              f"batch {day}")
        check(lot["via"].get("C04") == ("Anne" if card else None), f"postcard courier on day {day}")
        expected = {}
        if card:
            expected["C04/art_card/0"] = ("C04", "art_card", "Anne")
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
            personal = obj["group"] == "C04"
            check(obj["batch_id"] == key and obj["sent_at"] == obj["delivered_at"] == day
                  and not obj.get("returned") and obj["gift_policy"] == ("give" if personal else "in_trust"),
                  f"not delivered: {identity}")
            if personal:
                check(obj["container_parent_id"] == "4/spare/activity", "postcard in wrong parcel")
        check(not expected, f"missing gifts: {list(expected)}")
        check(len(lot["items"]) == (14, 22, 15, 19)[day - 1] + int(card), f"incorrect delivery size on day {day}")
        history[key] = lot
        expected_clicks.append("SharingTray")
        if day == 1 and ask_residents:
            expected_clicks.append("KeepOrSendGift")
        order = [day * 2 - 1, day * 2]
        if ask_residents:
            order.reverse()
        for n in order:
            code = f"P{n:02d}"
            expected_clicks.append("Pack" + code)
            tasks[code] = True
            draft = week["drafts"][code]
            check(draft["kind"] == code and draft["schema"] == 1, f"missing packing state {code}")
        if card:
            expected_clicks.append("KeepOrSendGift")
        expected_clicks.append("SealSharingParcel")
        snapshot = after["chapter_saves"][key]
        check(snapshot["day"] == day and snapshot["events"]["solmere"]["step"] == 0
              and not snapshot["events"]["solmere"]["choices"], f"premature public reply in day {day}")
        chapter = snapshot["sharing_week"]
        check(chapter["ledger"] == history and chapter["done"] == tasks and not chapter["reply"],
              f"incorrect Sharing Week chapter {day}")
        carried = ask_residents and day < 4
        check(not chapter["packed"] and set(chapter["bag"]) == ({"C04"} if carried else set()),
              f"postcard inventory after day {day}")
        if carried:
            ticket = chapter["bag"]["C04"]
            check(ticket["instance_id"] == "anne/C04" and ticket["owner"] == "Anne" and ticket["source"] == "office"
                  and ticket["item_id"] == "C04" and ticket["donation_policy"] == "give"
                  and not ticket["container_parent_id"] and not ticket["is_story_locked"], "wrong office spare")
    if clicks is not None:
        controls = set(expected_clicks) | {"KeepOrSendGift"}
        check([button for button in clicks if button in controls] == expected_clicks, "wrong packing or postcard order")
    check(not week["bag"] and not week["packed"], "a sent gift remains in the bag")
    check(week["done"] == tasks and week["seen"].get("reply_read"), "packing or reading incomplete")
    reply = week["reply"]
    parts = "R02 R14 R18 R01 R15 R06 R10 R08 R04 R05 R07 R13 R16 R17 R03 R09 R12 R11 R19 R20".split()
    text = load(DATA.parent / "sharing" / "letters.json")
    paragraphs = [text["opening"], *(text["parts"][p] for p in parts)]
    enclosures = ["castle", "sky_drawing", "gomoku_drawing", "ribbon", "outfit"]
    if ask_residents:
        parts.append("R22")
        paragraphs.append(POSTCARD_REPLY)
        enclosures.append("return_card")
    paragraphs.append(text["closing"])
    check(reply["parts"] == parts, "incorrect acknowledgements")
    check(reply["attachments"] == enclosures, "incorrect reply enclosures")
    pages = len(reply["zh"])
    check(pages == len(reply["en"]) > 1, "missing translated reply pages")
    for i, lang in enumerate(("zh", "en")):
        check("\n\n".join(reply[lang]) == "\n\n".join(row[i] for row in paragraphs), f"reply text {lang}")
    record = answers["0"]
    check(record.get("reply_read") and record.get("reply_put_back") and record.get("reply_page") == pages - 1
          and record.get("reply_seen") == list(range(pages)),
          "reply not read through the last sheet and returned")
    return f", sharing=4 deliveries, {count} gifts, {pages} reply pages, questions={len(heard)}, C04={ask_residents}"


def verify(before, after, choice, inserts, *, ask_residents=None, clicks=None):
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
    suffix = public_letter(before, after, actions, check, inserts=inserts, ask_residents=ask_residents, clicks=clicks)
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
    after = load(saves[0])
    asked, recorded = None, None
    if "sharing_week" in after:
        # Timed runs keep the original command line and ordered GUI actions.
        # Ordinary save-only and pre-Sharing runs have no such requirement.
        started = args.route / "started.json"
        if started.is_file() and "args" in (metadata := load(started)):
            asked = "--qa-ask-residents" in metadata["args"]
        trace = args.route / "actions.json"
        if trace.is_file():
            recorded = [row[3] for row in load(trace) if row[2] == "click"]
    print(verify(load(args.route / "after-credits.json"), after, args.choice, args.inserts == "all",
                 ask_residents=asked, clicks=recorded))

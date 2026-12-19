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
    "maya_fracture:0": "rehearsal_archive_found",
}


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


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
        if token == "grandmother:1":
            check(answer(token).get("addressed_pickup"), "missing personal pickup")
        else:
            seen(token, len(sheet["pages"]))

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
    check(answer("somewhere:0")["paper_flight"] and answer("somewhere:0")["text"].strip(), "outgoing letter")
    check(answer("anonymous:0")["first"] == 2 and all(answer(f"anonymous:{i}")["heard"] for i in (1, 2, 3)),
          "post-credits deliveries")
    return f"{len(ids)} events, {len(inspections)} inspections, {pages} pages, {choice}, inserts={inserts}"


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

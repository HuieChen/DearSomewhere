"""Read one isolated five_day_playthrough checkpoint, never load a player profile.

This checks the specific baseline and optional collection routes in the QA
driver, not every valid free-play manifest. Don't export any correspondence.
"""
import argparse
from collections import Counter
import json
from pathlib import Path


# Independent expectation for the shipped five-day scenarios. Unlisted objects
# are used in the activity room, including the optional blank postcard.
SHELVES = {
    "reading_room": "reading_book bookmark fables novel food",
    "supply": "pads cups tampons socks hat towel toothbrush tissues",
    "pantry": "food_pack corn beans tomatoes",
    "kitchen": "fries bread",
    "workshop": "stickers memo sketchbook pencils pencil_case tape planner",
    "music": "disc_wave disc_orange disc_night disc_lamp",
}
DESTINATION = {item: room for room, things in SHELVES.items() for item in things.split()}


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def audit(state, gifts, on_round, card):
    check(state["finished"] and state["day"] == 5, "unfinished campaign")
    check(state["events"]["solmere"]["done"], "the reply was not posted")
    week = state["sharing_week"]
    check(week["seen"].get("reply_read"), "reply was not read")
    expected_stops = {"G03": "market", "G08": "chess_stall"} if on_round else {}
    check(week["offered"] == expected_stops, "wrong hand-off, or a visit inferred")
    if on_round:
        check(week["seen"].get("later_G18"), "deferred collection missing")
    check(not week["packed"] and not week["bag"], "duplicate copy in inventory")

    expected = {str(i): Counter() for i in range(1, 5)}
    for group, spec in gifts.items():
        if not group.startswith("G") and not (card and group == "C04"):
            continue
        for item, qty in spec["items"].items():
            # Only the lamplight sleeve stays at the office overnight.
            day = 4 if (group, item) == ("G06", "disc_lamp") or group == "C04" else spec["day"]
            for n in range(qty):
                expected[str(day)][f"{group}/{item}/{n}"] += 1

    ledger = week["ledger"]
    check(ledger.keys() == expected.keys(), "unexpected or missing shipment")
    for key, batch in ledger.items():
        day = int(key)
        check(batch["delivery_id"] == "sharing/" + key, "wrong mail run")
        check(batch["sent_at"] == batch["delivered_at"] == day, "batch not delivered")
        check(not batch.get("returned"), "returned parcel in the completed route")
        items = batch["items"]
        check(Counter(i["instance_id"] for i in items) == expected[key],
              f"duplicate, missing, or misplaced item on day {day}")
        routes = {}
        for item in items:
            group = item["group"]
            check(item["instance_id"].split("/")[:2] == [group, item["item_id"]], "changed item")
            check(gifts[group]["donor"] == item["donor_id"], "sender changed")
            check(DESTINATION.get(item["item_id"], "activity") == item["recipient_id"],
                  "wrong destination")
            check(item["gift_policy"] == ("give" if group == "C04" else "in_trust"),
                  "wrong owner")
            check(item["batch_id"] == key and item["sent_at"] == item["delivered_at"] == day
                  and not item.get("returned"), "item not delivered")
            routes[group] = "Anne" if group == "C04" else expected_stops.get(group, "office")
        check(routes == batch["via"], f"route on day {day}")
        check(batch["extra"] == (["C04"] if day == 4 and card else []), "wrong enclosure")

    reply = week["reply"]
    parts = [f"R{n:02}" for n in range(1, 21)] + (["R22"] if card else [])
    art = ["castle", "sky_drawing", "gomoku_drawing", "ribbon", "outfit"]
    check(Counter(reply["parts"]) == Counter(parts), "missing or unrelated paragraph")
    check(reply["attachments"] == art + (["return_card"] if card else []), "wrong drawings")
    check(len(reply["zh"]) == len(reply["en"]) > 1, "unpaired pages")
    return [len(ledger[day]["items"]) for day in expected], len(parts), len(reply["attachments"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkpoint", type=Path)
    parser.add_argument("--round", action="store_true", help="--qa-postal-intake used")
    parser.add_argument("--card", action="store_true", help="--qa-ask-residents used")
    args = parser.parse_args()
    catalogue = Path(__file__).resolve().parents[1] / "data/sharing/gifts.json"
    result = audit(json.loads(args.checkpoint.read_text("utf-8-sig")),
                   json.loads(catalogue.read_text("utf-8-sig")), args.round, args.card)
    print("SIGNED", result[0], "paragraphs", result[1], "enclosures", result[2])

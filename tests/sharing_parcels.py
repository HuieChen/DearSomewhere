"""Independent geometry audit of the GDScript parcel manifest.

Run with python -B tests/sharing_parcels.py from any directory. No project
imports, engine startup, saves or network access. For real input and the
game's own rule checks run the sibling GDScript suite in an isolated project.
"""

from collections import Counter
from itertools import permutations, product
from json import JSONDecoder
from pathlib import Path
from struct import unpack


RULES = (Path(__file__).resolve().parents[1] / "scripts/sharing/parcel_rules.gd").read_text("utf-8")


def read_table(name):
    body = RULES.split("const " + name + " := ", 1)[1]
    return JSONDecoder().raw_decode(body)[0]


BOXES = read_table("BOXES")
MANIFEST = read_table("MANIFEST")
SHAPES = read_table("SHAPES")
FORMS = read_table("FORMS")
INTERIORS = read_table("INTERIORS")
INSERTS = read_table("INSERTS")


def edge(record, pad):
    x, y, w, h = record
    px, py, pw, ph = pad
    return (
        (x + w == px or px + pw == x)
        and py <= y and py + ph >= y + h
    ) or (
        (y + h == py or py + ph == y)
        and px <= x and px + pw >= x + w
    )


def placements(floor, order, *, compact=(), sheathed=False, gift=False):
    width, height, lid, load = floor
    shapes = {}
    for key in order:
        if sheathed and key == "sword":
            continue
        face = key
        if key in compact:
            face = key + "_folded" if FORMS[key] == "folded" else "badge_case"
        shapes[key] = SHAPES[face]
    if gift:
        shapes["gift"] = (1, 2, 1, 1)
    if sum(item[3] for item in shapes.values()) + sheathed * SHAPES["sword"][3] > load:
        return
    if max(item[2] for item in shapes.values()) > lid:
        return
    possible = {}
    for key, (a, b, _, _) in shapes.items():
        possible[key] = []
        for w, h in sorted({(a, b), (b, a)}):
            for y, x in product(range(height - h + 1), range(width - w + 1)):
                mask = sum(
                    1 << (j * width + i)
                    for j, i in product(range(y, y + h), range(x, x + w))
                )
                possible[key].append(((x, y, w, h), mask))

    def visit(occupied, poses):
        if len(poses) == len(possible):
            if "record" in poses and "padding" in poses and not edge(poses["record"], poses["padding"]):
                return
            yield poses.copy()
            return
        key = tuple(possible)[len(poses)]
        for pose, mask in possible[key]:
            if occupied & mask:
                continue
            poses[key] = pose
            yield from visit(occupied | mask, poses)
            del poses[key]

    yield from visit(0, {})


def signature(pose):
    return tuple(sorted(pose.items()))


def check_batch(floor, ids, expected, **choices):
    sols = list(placements(floor, ids, **choices))
    unique = set(map(signature, sols))
    assert len(sols) == len(unique) == expected, (floor, ids, choices, len(sols), expected)
    other_order = placements(floor, list(reversed(ids)), **choices)
    assert unique == set(map(signature, other_order)), (floor, ids, choices)
    return sols


def print_floor(floor, solution):
    rows = [["."] * floor[0] for _ in range(floor[1])]
    for index, (x, y, w, h) in enumerate(solution.values()):
        for j, i in product(range(y, y + h), range(x, x + w)):
            assert rows[j][i] == "."
            rows[j][i] = "ABCDEFGHIJ"[index]
    return "/".join("".join(row) for row in rows)


def check_art():
    root = Path(__file__).resolve().parents[1]
    atlas = JSONDecoder().decode((root / "data/sharing/atlas.json").read_text("utf-8"))
    script = (root / "scripts/sharing/art.gd").read_text("utf-8")
    aliases = JSONDecoder().raw_decode(script.split("const ALIAS=", 1)[1].lstrip())[0]
    keys = {aliases.get(key, key) for key in SHAPES if key != "badge"}
    keys.update({"badge2", aliases["sword_sheathed"], "food_pack"})
    assert all(key in atlas for key in keys)
    assert aliases["record"] == "sleeve_lamp"
    for key in keys:
        name, x, y, width, height = atlas[key]
        with (root / "assets/authoring/sharing_0102" / (name + ".png")).open("rb") as source:
            header = source.read(26)
        assert header[12:16] == b"IHDR" and header[25] == 6, (key, "needs alpha")
        w, h = unpack(">II", header[16:24])
        assert 0 <= x < x + width <= w and 0 <= y < y + height <= h, key
        if key in ("badge_case", "towel_folded", "tote_folded", "padding"):
            assert width < height, key
        if key in ("sheath", "sheathed", "sword", "sword_base"):
            assert width > height, key
    print("Atlas crops in bounds", len(keys))


def main():
    check_art()
    assert set(BOXES) == set(MANIFEST) == {"P01", "P02", "P03", "P08"}
    assert FORMS == {"badge": "cased", "towel": "folded", "tote": "folded"}
    for item, holder in [("sword", "sheath"), ("badge", "badge_case")]:
        assert all(a <= b for a, b in zip(INSERTS[item], INTERIORS[holder], strict=True))
    for key in FORMS:
        second = SHAPES["badge_case" if key == "badge" else key + "_folded"]
        assert SHAPES[key][3] == second[3] and second[2] > SHAPES[key][2]
    assert len({k for group in MANIFEST.values() for k in group}) == 20
    assert all(set(SHAPES) >= set(group) for group in MANIFEST.values())

    reading = MANIFEST["P01"][:3]
    art = MANIFEST["P01"][3:]
    small, wide = BOXES["P01"].values()
    assert small[:2] == [3, 3] and wide[:2] == [4, 3]
    check_batch(small, reading, 0)
    check_batch(small, art, 0)
    reading_boxes = check_batch(wide, reading, 20)
    art_boxes = check_batch(small, art, 8, compact=["tote"])
    gifts = check_batch(wide, reading, 16, gift=True)
    gift_layouts = {signature({i: pos[i] for i in reading}) for pos in gifts}
    assert gift_layouts < set(map(signature, reading_boxes))
    print("P01", len(art_boxes) * len(reading_boxes), "layouts,", len(gift_layouts), "reading layouts accept an extra gift")
    print("   ", print_floor(small, art_boxes[0]), print_floor(wide, reading_boxes[0]))

    display = BOXES["P02"]["a"]
    assert display[:2] == [4, 2]
    check_batch(display, MANIFEST["P02"], 0)
    sheathed = check_batch(display, MANIFEST["P02"], 12, sheathed=True)
    print("P02", len(sheathed), "sheathed layouts", print_floor(display, sheathed[0]))

    goods = BOXES["P03"]["a"]
    assert goods[:2] == [4, 3]
    check_batch(goods, MANIFEST["P03"], 0)
    folded = check_batch(goods, MANIFEST["P03"], 128, compact=["towel"])
    check_batch([4, 3, 3, 12], MANIFEST["P03"], 0, compact=["towel"])
    check_batch([4, 3, 4, 6], MANIFEST["P03"], 0, compact=["towel"])
    print("P03", len(folded), "layouts", print_floor(goods, folded[0]))

    large, narrow = BOXES["P08"].values()
    music = MANIFEST["P08"][:2]
    activities = MANIFEST["P08"][2:]
    assert large[:2] == [4, 4] and narrow[:2] == [4, 3]
    thin = check_batch(narrow, music, 2)
    check_batch(narrow, activities, 0, compact=["badge"])
    check_batch(large, activities, 0)
    rolled = check_batch(large, activities, 16, compact=["badge"])
    print("P08", len(rolled) * len(thin), "layouts", print_floor(large, rolled[0]), print_floor(narrow, thin[0]))
    assert not edge((0, 0, 3, 3), (3, 1, 1, 3))
    assert edge((1, 0, 3, 3), (1, 3, 3, 1))
    assert not edge((0, 0, 3, 3), (3, 3, 1, 3))

    orders = Counter()
    for code, choices in (
        ("P01", ((small, art_boxes), (wide, reading_boxes))),
        ("P02", ((display, sheathed),)),
        ("P03", ((goods, folded),)),
        ("P08", ((large, rolled), (narrow, thin))),
    ):
        for floor, results in choices:
            for layout in results:
                for sequence in permutations(layout):
                    print_floor(floor, {key: layout[key] for key in sequence})
                    orders[code] += 1
    print("Collision-free insertion orders by carton", dict(orders))
    print("Geometric audit only. Run tests/sharing_parcels.gd for engine verdicts.")


if __name__ == "__main__":
    main()

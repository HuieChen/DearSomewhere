"""Read the shipping tables, enumerate the legal physical layouts independently.

Run with python -B tests/sharing_paper.py. This is not an engine/input test.
Use tests/sharing_paper.gd for SceneTree, pointer, keyboard and JSON behaviour.
"""
from __future__ import annotations

import ast
from collections import deque
from itertools import permutations, product
import json
from math import dist
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
CODE = ROOT / "scripts" / "sharing"
RULES = (CODE / "paper_rules.gd").read_text("utf8")
TABLE = (CODE / "paper_table.gd").read_text("utf8")


def table(name, source=RULES):
    text = re.search(rf"^const {name} := ([^\n]*(?:\n\t[^\n]*)*)", source, re.M)[1]
    if name == "STUBS":
        text = text.replace("LABEL", repr(table("LABEL")))
    if name == "HANDOFF":
        text = text.replace("LABEL", repr(table("LABEL")))
    return ast.literal_eval(text.replace("Vector2(", "(").replace("Rect2(", "(").strip())


def run_folds():
    folds, undo = table("FOLD"), table("UNFOLD")
    face, back = table("FACE"), table("BACK")
    starts = deque([("F", False, False)])
    seen, solved = set(), []
    while starts:
        state = starts.popleft()
        if state in seen:
            continue
        seen.add(state)
        fold, reverse, window = state
        # The reverse is mirrored on the table. The text itself stays upright.
        assert [bool(x) for x in face[fold]] == [bool(x) for x in back[fold][::-1]]
        expected = ["message", "address", "signed"]
        turned = ["repeat", "plain", "cat"]
        if fold != "F":
            assert undo[fold] == (fold[:-1] or "F")
            for wing in fold:
                index = {"L": 0, "R": 2}[wing]
                expected[1] = turned[2 - index]
                turned[2-index] = expected[index] = ""
        assert face[fold] == expected and back[fold] == turned
        visible = back[fold] if reverse else face[fold]
        if window and visible.count("") == 2 and visible[1] in {"address", "repeat"}:
            solved.append(state)
        starts.append((fold, reverse, not window))
        if not window:
            starts.append((fold, not reverse, window))
            if fold in undo:
                starts.append((undo[fold], reverse, window))
            if not reverse:
                for wing, target in folds[fold].items():
                    assert target == ("" if fold == "F" else fold) + wing
                    starts.append((target, reverse, window))
    assert len(seen) == 20 and solved == [("LR", False, True)]
    return dict(visible_states=len(seen), solved=solved)


def run_records():
    records, register = table("DISCS"), table("CATALOGUE")
    for name in ("JACKETS", "POCKETS", "RECORDS"):
        assert sorted(table(name, TABLE)) == [0, 1, 2]
    assert table("DISC_IDS", TABLE) == ["disc_wave", "disc_night", "disc_orange"]
    assert table("JACKET_IDS", TABLE) == ["sleeve_wave", "sleeve_orange", "sleeve_night"]
    assert [r[2] for r in records] == [12, 7, 7]
    physical, traced = [], []
    for a, b in product(permutations(range(3)), repeat=2):
        # a maps records to inner sleeves, b maps inner sleeves to outer jackets.
        links = [(records[i], register[a[i]], register[b[a[i]]]) for i in range(3)]
        if all(r[2] == p[2] == j[2] for r, p, j in links):
            physical.append((a, b))
            if all(r == p == j for r, p, j in links):
                traced.append((a, b))
    assert len(physical) == 4
    assert traced == [((0, 2, 1), (0, 1, 2))]
    # All orders which obey only the necessary record-before-sleeve ordering.
    actions = list(permutations("123abc"))
    walks = [o for o in actions if all(o.index(n) < o.index(p) for n, p in zip("123","acb"))]
    assert len(walks) == 90
    return dict(full_layouts=36, physically_fit=len(physical), traced=traced, insertion_orders=len(walks))


def run_slips(later=False):
    items = table("HANDOFF" if later else "OUTSIDE")
    slips = table("STUBS" if later else "DELIVERY")
    if later:
        assert len({s["ref"] for s in slips}) == 3
        assert items[2]["ref"] == table("LABEL") == slips[-1]["ref"]
        assert "ref" not in TABLE or "STUBS" in TABLE
    def possible(index, slip, proof):
        if later and index == 2 and not proof:
            return False
        return all(slips[slip][k] == v for k,v in items[index].items())
    outcomes = []
    for proof in (range(4) if later else [0]):
        for assignment in permutations(range(3)):
            if all(possible(i,s,proof) for i,s in enumerate(assignment)):
                outcomes.append((proof, assignment))
    assert outcomes == ([(p,(1,0,2)) for p in (1,2,3)] if later else [(0,(0,1,2))])
    partial = 0
    unlocked = [i for i in product(range(-1, 3), repeat=3)
                if len([x for x in i if x != -1]) == len(set(i) - {-1})]
    for current in unlocked:
        for source, target in product(range(3), range(-1,3)):
            after = list(current)
            if target >= 0 and target in current:
                after[current.index(target)] = current[source]
            after[source] = target
            assert tuple(after) in unlocked
            partial += 1
    assert len(unlocked) == 34 and partial == 408
    return dict(proof_and_assignment=outcomes, partial_rearrangements=partial)


def run_badges():
    cards, pins, safety, lengths = map(table, ("SPACING", "PIN_SPACE", "HEM", "TAIL"))
    centers, home, mx = map(table, ("CARD", "REST", "MAGNET"))
    assert cards == [96, 64, 64] and pins == [96, 64] and lengths == [280, 231]
    assert all(dist(i, j) > 2*mx for i,j in permutations(centers, 2))
    def holes(spacing):
        return [(-spacing / 2, -62), (spacing / 2, -62)]
    def fits(badge, card, turn):
        if abs(lengths[badge] - safety[card]) > 10:
            return False
        for x, y in holes(pins[badge]):
            for _ in range(turn):
                x,y = -y,x
            if min(dist((x,y),h) for h in holes(cards[card])) > 6:
                return False
        return True
    for tilt in range(4):
        half_width, half_height = (150,105) if tilt%2 else (105,150)
        for x, y in centers + home:
            assert x - half_width >= 0 and x + half_width <= 1500
            assert y - half_height >= 0 and y + half_height <= 680
    examined = 0
    aligned = []
    for rae,nao in product(range(3),repeat=2):
        for r,n,guard_angle in product(range(4),repeat=3):
            for face in product(range(2),repeat=2):
                for guard in range(3):
                    examined += 1
                    if rae == nao or any(face):
                        continue
                    if fits(0,rae,r) and fits(1,nao,n):
                        aligned.append((rae,nao,r,n,guard,guard_angle))
    assert len(aligned) == 12 and all(a[:4] == (0,1,0,0) for a in aligned)
    return dict(orientations=examined, aligned=len(aligned), pair=aligned[0][:2])


def art_alignment():
    entries = json.loads((ROOT / "data" / "sharing" / "atlas.json").read_text("utf8"))
    assert table("MATERIAL_IDS", TABLE) == ["wrapped_book", "folded_chart", "reading_cards"]
    keys = (table("DISC_IDS", TABLE) + table("JACKET_IDS", TABLE) +
            ["backing_a","backing_b","backing_c","pin_guard","inner_sleeve",
             "wrapped_book","folded_chart","reading_cards","window_envelope"])
    assert all(key in entries for key in keys)
    # The points are the measured metal tips in the original, not texture
    # proportions from a mock. Project through both the crop and the pose.
    fasteners = []
    for i, (key, y, x1, x2) in enumerate([("rosette_rae_back",255,670,894),
                                           ("rosette_nao_back",185,690,839)]):
        atlas, x, top, w, h = entries[key]
        assert atlas == ("rosettes", "nao_patch")[i]
        ox, oy, pw, ph = table("PRINT")[i]
        assert oy + ph == table("TAIL")[i]
        for end, target in zip((x1, x2), (-1,1)):
            pos = (ox + (end-x)*pw/w, oy + (y-top)*ph/h)
            intended = (105 + target * table("PIN_SPACE")[i]/2, 88)
            error = dist(pos,intended)
            assert error < 2.5, (key,pos,intended)
            fasteners.append(round(error, 3))
    panel = re.search(r'_cut\(window,"window_envelope",Rect2\((\d+),(\d+),(\d+),(\d+)\)\)',TABLE)
    x, y, w, h = map(int,panel.groups())
    assert w == h*3 and 2*x + w == 320 and 2*y+h == 246
    assert x < 42 and y < 86 and x+w > 42+236 and y+h > 86+74
    return dict(clasp_offset_px=fasteners, letter_window=[x,y,w,h])


def source_contract():
    for signal in ["hint","changed","cue"]:
        assert f"signal {signal}(" in TABLE
    for method in ["setup","snapshot","cancel_drag","explain","assist","ready_to_seal"]:
        assert f"func {method}(" in TABLE
    for function in ["valid", "move", "can_seal", "solution", "problem", "restore"]:
        assert f"static func {function}(" in RULES
    assert "draw_line(" not in TABLE and "draw_circle(" not in TABLE
    assert "FileAccess" not in TABLE and "AudioServer" not in TABLE
    assert "if event.canceled:" in TABLE and "event.button_mask & MOUSE_BUTTON_MASK_LEFT" in TABLE
    try:
        from gdtoolkit.parser import parser
    except ModuleNotFoundError:
        return "no_gdtoolkit"
    for code in [RULES, TABLE, Path(__file__).with_suffix(".gd").read_text("utf8")]:
        parser.parse(code)
    return "gdtoolkit_3_parsed"


if __name__ == "__main__":
    print(json.dumps({"engine":False, "source":source_contract(), "P04":run_folds(),
                      "P05":run_records(), "P06":run_slips(), "P06b":run_slips(True),
                      "P07":run_badges(), "art":art_alignment()}, indent=2))

extends RefCounted

## Only public items on this week's packing slips can be placed. The save contains
## poses, never dimensions, recipients, masses, a count, or a precomputed 'won'.
## Each box lists its clear floor, usable lid height and load limit, in desk units.
const BOXES := {
	"P01": {"a": [3, 3, 3, 9], "b": [4, 3, 3, 12]},
	"P02": {"a": [4, 2, 3, 9]},
	"P03": {"a": [4, 3, 4, 12]},
	"P08": {"a": [4, 4, 5, 16], "b": [4, 3, 5, 16]}
}
const MANIFEST := {
	"P01": ["reading_book", "reading_cards", "memo", "sketchbook", "tote", "art_card"],
	"P02": ["sword", "sheath", "sword_base", "sword_card"],
	"P03": ["pads", "pencil_case", "tissues", "towel", "toothbrush"],
	"P08": ["record", "padding", "reading_book", "board_game", "pouch", "badge"]
}
# Width, length, height, mass. Compact states keep their mass. A filled pouch
# already holds the loose accessories and cannot be crushed to fit the badge.
const SHAPES := {
	"reading_book": [2, 2, 2, 4],
	"reading_cards": [2, 2, 2, 2],
	"memo": [1, 2, 1, 1],
	"sketchbook": [2, 3, 2, 3],
	"tote": [2, 2, 1, 1],
	"tote_folded": [1, 2, 2, 1],
	"art_card": [1, 1, 1, 1],
	"sword": [4, 1, 1, 2],
	"sheath": [4, 1, 2, 1],
	"sword_base": [2, 1, 2, 3],
	"sword_card": [1, 1, 1, 1],
	"pads": [2, 2, 2, 2],
	"pencil_case": [1, 2, 2, 2],
	"tissues": [1, 1, 1, 1],
	"towel": [2, 2, 2, 2],
	"towel_folded": [1, 2, 4, 2],
	"toothbrush": [1, 3, 1, 1],
	"record": [3, 3, 2, 3],
	"padding": [1, 3, 2, 1],
	"board_game": [2, 2, 3, 4],
	"pouch": [2, 3, 3, 2],
	"badge": [2, 2, 1, 1],
	"badge_case": [1, 2, 3, 1]
}
const FORMS := {"tote": "folded", "towel": "folded", "badge": "cased"}
# Protected parts use measured length, width and depth, independent of the
# cardboard footprint. Only the blade enters the scabbard. In the fitted case
# the rigid mount stands on its long edge, with clearance for both ribbon tails.
const INTERIORS := {"sheath": [31, 7, 6], "badge_case": [19, 8, 24]}
const INSERTS := {"sword": [30, 5, 4], "badge": [18, 6, 20]}

static func fresh(kind: String) -> Dictionary:
	if not MANIFEST.has(kind):
		return {}
	var items := {}
	for id: String in MANIFEST[kind]:
		items[id] = {"parent": "tray", "x": 0, "y": 0, "turn": 0, "form": "plain"}
	return {"schema": 1, "kind": kind, "items": items}

static func art_id(id: String, pose: Dictionary) -> String:
	match pose.form:
		"folded": return id + "_folded"
		"cased": return "badge_case"
	return id

static func group(kind: String, id: String) -> String:
	match kind:
		"P01":
			return "reading" if id in ["reading_book", "reading_cards", "memo"] else "art"
		"P02": return "display"
		"P03": return "essentials"
		"P08": return "music" if id in ["record", "padding"] else "activities"
	return ""

static func size_of(id: String, pose: Dictionary) -> Vector2i:
	var spec: Array = SHAPES[art_id(id, pose)]
	return Vector2i(spec[1], spec[0]) if int(pose.turn) % 2 != 0 else Vector2i(spec[0], spec[1])

static func footprint(id: String, pose: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(int(pose.x), int(pose.y)), size_of(id, pose))

## The base floor keeps its original name in schema 1. Higher trays are
## addressed in the same parent field. No independent layer flag is saved.
static func layer_count(kind: String) -> int:
	match kind:
		"P01", "P08": return 2
		"P02": return 1
		"P03": return 3
	return 0

static func level(box: String) -> int:
	match box:
		"a", "b": return 1
		"a2", "b2": return 2
		"a3": return 3
	return 0

static func base_box(box: String) -> String:
	return box.left(1) if level(box) > 1 else box

static func parent_at(box: String, n: int) -> String:
	var base := base_box(box)
	if base not in ["a", "b"] or n < 1 or n > (3 if base == "a" else 2):
		return ""
	return base if n == 1 else base + str(n)

static func _has_floor(kind: String, box: String) -> bool:
	var n := level(box)
	return n > 0 and n <= layer_count(kind) and BOXES[kind].has(base_box(box))

static func floor_size(kind: String, box: String) -> Vector2i:
	if not _has_floor(kind, box):
		return Vector2i.ZERO
	var spec: Array = BOXES[kind][base_box(box)]
	return Vector2i(spec[0], spec[1])

## Each occupied tray takes as much room as its tallest item. The player
## can pack an upper tray first. Empty trays take no room under the lid.
static func used_height(data: Dictionary, box: String) -> int:
	if not _has_floor(data.get("kind", ""), box):
		return 0
	var base := base_box(box)
	var highest := Vector3i.ZERO
	for id: String in data.items:
		var pose: Dictionary = data.items[id]
		if base_box(pose.parent) != base:
			continue
		var i := level(pose.parent) - 1
		highest[i] = maxi(highest[i], int(SHAPES[art_id(id, pose)][2]))
	return highest.x + highest.y + highest.z

static func fits_inside(id: String, holder: String) -> bool:
	if not ((id == "sword" and holder == "sheath") or (id == "badge" and holder == "badge_case")):
		return false
	for axis in 3:
		if INSERTS[id][axis] > INTERIORS[holder][axis]:
			return false
	return true

static func _integer(value: Variant) -> bool:
	# JSON loads integer positions as floats. Reject fractional and very large
	# coordinates before narrowing them to Vector2i.
	return (value is int or value is float) and value >= 0 and value <= 4 and int(value) == value

static func _pose_valid(kind: String, id: String, pose: Variant) -> bool:
	if not (pose is Dictionary) or pose.size() != 5:
		return false
	if not (pose.get("form") is String and pose.get("parent") is String):
		return false
	if not _integer(pose.get("turn")) or pose.turn > 3:
		return false
	if not _integer(pose.get("x")) or not _integer(pose.get("y")):
		return false
	if pose.get("form") != "plain" and (not FORMS.has(id) or pose.get("form") != FORMS[id]):
		return false
	if pose.get("parent") == "tray" or (id == "sword" and pose.get("parent") == "sheath"):
		return pose.x == 0 and pose.y == 0
	return _has_floor(kind, pose.parent)

# Each floor has its own footprint but all floors share the label, load
# allowance and lid. Validate the physical limits even during a partial move.
static func _carton_issue(data: Dictionary, box: String, spec: Array, closing: bool) -> String:
	var floor_rect := Rect2i(0, 0, spec[0], spec[1])
	var occupied := {}
	var route := ""
	var mass := 0
	for id: String in MANIFEST[data.kind]:
		var pose: Dictionary = data.items[id]
		var parent: String = pose.parent
		if base_box(parent) != box:
			continue
		var rect := footprint(id, pose)
		if not floor_rect.encloses(rect):
			return "overhang"
		if not occupied.has(parent):
			occupied[parent] = []
		for other: Rect2i in occupied[parent]:
			if other.intersects(rect):
				return "overlap"
		occupied[parent].append(rect)
		mass += int(SHAPES[art_id(id, pose)][3])
		if id == "sheath" and data.items.sword.parent == "sheath":
			mass += int(SHAPES.sword[3])
		if closing and not route.is_empty() and route != group(data.kind, id):
			return "mixed"
		route = group(data.kind, id)
	if used_height(data, box) > spec[2]:
		return "lid"
	return "weight" if mass > spec[3] else ""

static func issue(kind: String, data: Dictionary, closing: bool = false) -> String:
	if not MANIFEST.has(kind) or data.size() != 3 or data.get("kind") != kind:
		return "manifest"
	if not _integer(data.get("schema")) or data.schema != 1:
		return "manifest"
	if not (data.get("items") is Dictionary) or data.items.size() != MANIFEST[kind].size():
		return "manifest"
	var items: Dictionary = data.items
	for id: String in MANIFEST[kind]:
		if not _pose_valid(kind, id, items.get(id)):
			return "manifest"
	if kind == "P02" and items.sword.parent == "sheath":
		if items.sword.turn != items.sheath.turn or not fits_inside("sword", "sheath"):
			return "mouth"
	if kind == "P08" and items.badge.form == "cased" and not fits_inside("badge", "badge_case"):
		return "case"
	# A physical obstruction is immediate. A mismatched batch isn't: freely
	# try either carton and shuffle the contents before committing the labels.
	var remaining := false
	for id: String in MANIFEST[kind]:
		if items[id].parent == "tray":
			remaining = true
	for box: String in BOXES[kind]:
		var obstacle := _carton_issue(data, box, BOXES[kind][box], closing)
		if not obstacle.is_empty():
			return obstacle
	if not closing:
		return ""
	if kind == "P02" and items.sword.parent == "a" and items.sheath.parent == "a":
		return "loose"
	if kind == "P08":
		if items.record.parent != "tray" and items.padding.parent != "tray":
			if items.record.parent != items.padding.parent or not supports_edge(footprint("record", items.record), footprint("padding", items.padding)):
				return "gap"
		if items.badge.parent != "tray" and items.badge.form != "cased":
			return "case"
	return "tray" if remaining else ""

static func supports_edge(record: Rect2i, pad: Rect2i) -> bool:
	var alongside := pad.end.x == record.position.x or record.end.x == pad.position.x
	var across := pad.end.y == record.position.y or record.end.y == pad.position.y
	return (alongside and record.position.y >= pad.position.y and record.end.y <= pad.end.y) or (across and record.position.x >= pad.position.x and record.end.x <= pad.end.x)

static func can_seal(kind: String, data: Dictionary) -> bool:
	return issue(kind, data, true).is_empty()

static func valid(kind: String, data: Dictionary) -> bool:
	return issue(kind, data).is_empty()

static func restore(kind: String, saved: Dictionary) -> Dictionary:
	if not valid(kind, saved):
		return {}
	var copy := saved.duplicate(true)
	copy.schema = int(copy.schema)
	for pose: Dictionary in copy.items.values():
		for field: String in ["x", "y", "turn"]:
			pose[field] = int(pose[field])
	return copy

static func _apply(data: Dictionary, id: String, pose: Dictionary) -> String:
	var trial := data.duplicate(true)
	trial.items[id] = pose
	if id == "sheath" and trial.items.sword.parent == "sheath":
		trial.items.sword.turn = pose.turn
	var obstacle := issue(trial.kind, trial)
	if obstacle.is_empty():
		data.items = trial.items
	return obstacle

# All commands are atomic. A rejected rotation, release or insertion leaves the
# previous orientation, container and coordinates intact, even on the tray.
static func place(data: Dictionary, id: String, box: String, cell: Vector2i, turn: int) -> String:
	if not data.items.has(id) or not (box == "tray" or _has_floor(data.kind, box)):
		return "manifest"
	var pose: Dictionary = data.items[id].duplicate()
	if pose.parent == "sheath":
		return "nested"
	if box != "tray":
		var floor_length := floor_size(data.kind, box)
		if cell.x < 0 or cell.y < 0 or cell.x >= floor_length.x or cell.y >= floor_length.y:
			return "overhang"
	pose.parent = box
	pose.x = cell.x if box != "tray" else 0
	pose.y = cell.y if box != "tray" else 0
	pose.turn = posmod(turn, 4)
	return _apply(data, id, pose)

static func change_form(data: Dictionary, id: String) -> String:
	if not data.items.has(id):
		return "manifest"
	if id in ["sword", "sheath"]:
		var blade: Dictionary = data.items.sword.duplicate()
		if blade.parent == "sheath":
			blade.parent = "tray"
		else:
			if blade.turn != data.items.sheath.turn or not fits_inside("sword", "sheath"):
				return "mouth"
			blade.parent = "sheath"
		blade.x = 0
		blade.y = 0
		return _apply(data, "sword", blade)
	if not FORMS.has(id):
		return "fixed"
	var pose: Dictionary = data.items[id].duplicate()
	pose.form = FORMS[id] if pose.form == "plain" else "plain"
	return _apply(data, id, pose)

# Seek a legal assignment using the physical dimensions rather than storing a
# table of accepted layouts. A batch may fail although its total area fits.
static func _pack_batch(data: Dictionary, ids: Array, box: String, index: int) -> bool:
	if index == ids.size():
		return true
	var extent := floor_size(data.kind, box)
	if index == 0:
		var area := 0
		for key: String in ids:
			area += size_of(key, data.items[key]).x * size_of(key, data.items[key]).y
		if area > extent.x * extent.y:
			return false
	var id: String = ids[index]
	var shape := size_of(id, data.items[id])
	var orientations := 1 if shape.x == shape.y else 2
	for turn in orientations:
		var dims := shape if turn == 0 else Vector2i(shape.y, shape.x)
		for y in range(1 + extent.y - dims.y):
			for x in range(1 + extent.x - dims.x):
				if not place(data, id, box, Vector2i(x, y), turn).is_empty():
					continue
				if _pack_batch(data, ids, box, index + 1):
					return true
				place(data, id, "tray", Vector2i.ZERO, 0)
	return false

static func solution(kind: String) -> Dictionary:
	if not MANIFEST.has(kind):
		return {}
	var data := fresh(kind)
	var groups := {}
	for id: String in MANIFEST[kind]:
		if FORMS.has(id) or id == "sword":
			if not change_form(data, id).is_empty():
				return {}
		if data.items[id].parent == "sheath":
			continue
		var destination := group(kind, id)
		if not groups.has(destination):
			groups[destination] = []
		groups[destination].append(id)
	var boxes: Array = BOXES[kind].keys()
	for attempt in boxes.size():
		var trial := data.duplicate(true)
		var success := true
		for i in groups.size():
			var ids: Array = groups.values()[i]
			if not _pack_batch(trial, ids, boxes[i], 0):
				success = false
				break
		if success and can_seal(kind, trial):
			return trial
		boxes.reverse()
	return {}

static func gift_gap(data: Dictionary) -> Dictionary:
	if not can_seal("P01", data):
		return {}
	# Never add an unused tier to a signed parcel. The 1-high card fits
	# within the headroom of any occupied tier. Prefer the book's own floor
	# and keep the old scan order and receipt for every flat packing.
	var book: String = data.items.reading_book.parent
	var gap := _gap_on_floor(data, book)
	if not gap.is_empty():
		return gap
	for id: String in MANIFEST.P01:
		var parent: String = data.items[id].parent
		if parent != book and base_box(parent) == base_box(book):
			return _gap_on_floor(data, parent)
	return {}

static func _gap_on_floor(data: Dictionary, box: String) -> Dictionary:
	var extent := floor_size("P01", box)
	for turn in 2:
		var dims := Vector2i(1, 2) if turn == 0 else Vector2i(2, 1)
		for y in range(1 + extent.y - dims.y):
			for x in range(1 + extent.x - dims.x):
				var gift := Rect2i(Vector2i(x, y), dims)
				var fits := true
				for id: String in MANIFEST.P01:
					var pose: Dictionary = data.items[id]
					if pose.parent == box and gift.intersects(footprint(id, pose)):
						fits = false
						break
				if fits:
					return {"parent": box, "x": x, "y": y, "turn": turn}
	return {}

extends SceneTree
## godot --headless --audio-driver Dummy --path <qa-project> -s res://tests/sharing_dispatch.gd
const Week := preload("res://scripts/sharing/week.gd")
const Rules := preload("res://scripts/sharing/parcel_rules.gd")
const Dispatch := preload("res://scripts/sharing/dispatch_plan.gd")
const Atlas := preload("res://data/sharing/atlas.json")
const DAILY := [0,14,22,15,19,0]
var passed := 0
var failed := 0
var measured := {}

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("DISPATCH_FAIL ", label)

func _initialize() -> void:
	var w := Week.fresh()
	var all := []
	for n in range(1,16):
		all.append("C%02d" % n)
	# A full tray before touching anything, then each actual completed pose.
	w.packed = all
	for day in range(1,6):
		_verify(w, day)
	for kind: String in Rules.BOXES:
		w.drafts[kind] = Rules.solution(kind)
		_check(Rules.can_seal(kind, w.drafts[kind]), kind + " original solution")
	for day in range(1,6):
		w.packed = []
		var plain := _verify(w, day)
		w.packed = all
		var full := _verify(w, day)
		_check(full.size() > plain.size(), "day %d adds boxes for fifteen extras" % day)
		var saved := w.duplicate(true)
		saved.ledger[str(day)] = {"items":Week._contents(w, day, all)}
		saved.packed = []
		saved = JSON.parse_string(JSON.stringify(saved))
		_check(Dispatch.plan(saved, day) == full, "day %d sealed receipt survives reload" % day)
	_layered(w)
	print("SHARING_DISPATCH passed=", passed, " failed=", failed)
	quit(0 if failed == 0 else 1)

func _verify(w: Dictionary, day: int) -> Array[Dictionary]:
	var wanted := {}
	for code: String in Week.groups(day) + w.packed:
		for row: Dictionary in Week.items(code, day):
			wanted[row.instance_id] = row.recipient_id
	_check(wanted.size() == DAILY[day] + w.packed.size(), "day %d expected ticket count" % day)
	var before := w.duplicate(true)
	var boxes := Dispatch.plan(w, day)
	_check(w == before and boxes == Dispatch.plan(w, day), "day %d repeat without editing save" % day)
	var meals := 0
	var prints := []
	for box: Dictionary in boxes:
		var room := Rect2(0, 0, box.width, box.depth)
		var used := 0
		var count := 0
		_check(box.layers.size() in [1,2,3], "one to three trays")
		for layer: Array in box.layers:
			var depth := 0
			var others: Array[Rect2] = []
			var disc := Rect2()
			var pad := Rect2()
			for item: Dictionary in layer:
				var id: String = item.id
				var rect: Rect2 = item.rect
				_check(Atlas.data.has(id) or id in ["cat","drawing","portrait","fries","bread"], "art " + id)
				_check(rect.has_area() and room.encloses(rect) and item.height > 0, "bounds " + id)
				_check(item.turn in [0,1] and int(item.angle / 90.0) % 2 == item.turn, "rotation " + id)
				for other: Rect2 in others:
					_check(not rect.intersects(other), "no collision " + id)
				others.append(rect)
				depth = maxi(depth, item.height)
				var size := rect.size if item.turn == 0 else Vector2(rect.size.y, rect.size.x)
				var extent := Vector3(size.x, size.y, item.height)
				_check(measured.get(id, extent) == extent, "same cm at all loads " + id)
				measured[id] = extent
				if not box.has("kind"):
					_check(box.shelf == item.shelf, "auto route " + id)
				var tickets: Array = item.inside.duplicate()
				if not item.instance.is_empty():
					tickets.append(item.instance)
				for ticket: String in tickets:
					_check(wanted.get(ticket) == item.shelf, "unique and correctly addressed " + ticket)
					wanted.erase(ticket)
					count += 1
				if id.begins_with("treat_"):
					prints.append(id)
				if id.begins_with("sleeve_"):
					disc = rect
				if id == "padding":
					pad = rect
				if id == "sheathed":
					_check(item.instance == "G01/sheath/0" and item.inside == ["G01/sword/0"], "one sheathed model")
				if id == "pouch":
					_check(item.inside.size() == 5, "five protected accessories")
				if item.instance in ["G04/badge2/0","C12/badge/0"]:
					_check(id == "badge_case", "closed badge case")
			if box.shelf == "music" and not layer.is_empty():
				_check(disc.has_area() and pad.has_area() and Rules.supports_edge(Rect2i(disc), Rect2i(pad)), "protected sleeve edge")
			used += depth
		_check(used <= box.height and count <= 8, "lid clearance and load " + box.shelf)
		if box.shelf == "kitchen":
			meals += 1
			_check(count == 1, "fresh serving on its own")
	_check(meals == (2 if day == 2 else 0), "two day-two kitchen parcels")
	if day == 2:
		prints.sort()
		_check(prints == ["treat_a","treat_b","treat_c","treat_d"], "distinct sealed snacks")
	_check(wanted.is_empty(), "day %d missing %s" % [day, wanted.keys()])
	return boxes

func _layered(w: Dictionary) -> void:
	# Only the selected tray may receive the pocket. Reversals must keep their
	# exact centre, box and orientation even when the floor below is empty.
	for id: String in ["reading_book","reading_cards","memo"]:
		w.drafts.P01.items[id].parent = "b2"
	w.drafts.P01.items.reading_book.turn = 2
	w.drafts.P03 = Rules.fresh("P03")
	for move: Array in [["tissues","a3",0,0,0], ["toothbrush","a2",0,0,2], ["towel","a",0,0,0],
			["pads","a",2,0,0], ["pencil_case","a",0,2,3]]:
		_check(Rules.place(w.drafts.P03, move[0], move[1], Vector2i(move[2],move[3]), move[4]).is_empty(), "place " + move[0])
	for id: String in ["record","padding","reading_book"]:
		w.drafts.P08.items[id].parent += "2"
	for code: String in ["C04","C05","C07"]:
		w.packed = [code]
		var slot := Rules.gift_gap(w.drafts.P01)
		_check(slot.get("parent") == "b2", "pocket belongs to occupied upper tray")
		var pocket := 0
		for box: Dictionary in _verify(w, 1):
			if box.get("kind") == "P01" and box.parent == "b":
				for item: Dictionary in box.layers[1]:
					if item.instance.begins_with(code + "/"):
						pocket += 1
		_check(pocket == 1, "one physical spare " + code)
	for day in [1,2,4]:
		for box: Dictionary in _verify(w, day):
			if not box.has("kind"):
				continue
			var data: Dictionary = w.drafts[box.kind]
			_check(Rules.can_seal(box.kind, data), "legal custom " + box.kind)
			for id: String in Rules.MANIFEST[box.kind]:
				var pose: Dictionary = data.items[id]
				if Rules.base_box(pose.parent) != box.parent:
					continue
				var cell := Rules.footprint(id, pose)
				var center := (Vector2(cell.position) + Vector2(cell.size) * 0.5) * float(Dispatch.PITCH[box.kind])
				var found := 0
				for item: Dictionary in box.layers[Rules.level(pose.parent)-1]:
					if item.rect.get_center() == center:
						found += 1
						_check(item.angle == posmod(pose.turn - int(id == "pouch"), 4) * 90, "kept exact angle " + id)
				_check(found == 1, "kept exact slot " + id)

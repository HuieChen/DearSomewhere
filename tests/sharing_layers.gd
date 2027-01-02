extends SceneTree
## Standalone parcel-rule regression. No windows, player files or audio needed.
## godot --headless --audio-driver Dummy --path <qa-project> -s res://tests/sharing_layers.gd

const Rules := preload("res://scripts/sharing/parcel_rules.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	_legacy()
	_reading()
	_supplies()
	_last_pair()
	print("SHARING_LAYERS passed=", passed, " failed=", failed)
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("LAYER_FAIL ", label)

func _put(data: Dictionary, id: String, box: String, x := 0, y := 0, turn := 0) -> void:
	var error := Rules.place(data, id, box, Vector2i(x, y), turn)
	_check(error.is_empty(), "%s %s into %s at %d,%d turn %d (%s)" % [data.kind, id, box, x, y, turn, error])

func _reject(data: Dictionary, id: String, box: String, at: Vector2i, expected: String) -> void:
	var before := data.duplicate(true)
	var error := Rules.place(data, id, box, at, 0)
	_check(error == expected and before == data, "%s %s %s expected %s got %s" % [data.kind, id, box, expected, error])

func _round_trip(data: Dictionary) -> void:
	var saved := Rules.restore(data.kind, JSON.parse_string(JSON.stringify(data)))
	_check(saved == data and Rules.can_seal(data.kind, saved), data.kind + " reopen and seal")
	_check(saved.get("schema") == 1 and saved.size() == 3, data.kind + " unchanged schema")
	for pose: Dictionary in saved.get("items", {}).values():
		_check(pose.size() == 5 and pose.has_all(["parent", "x", "y", "turn", "form"]), data.kind + " no extra pose fields")

func _legacy() -> void:
	var floors := {"P01": 2, "P02": 1, "P03": 3, "P08": 2}
	for kind: String in floors:
		_check(Rules.layer_count(kind) == floors[kind], kind + " tray count")
		var flat := Rules.solution(kind)
		_check(Rules.can_seal(kind, flat), kind + " original assist")
		if flat.is_empty():
			continue
		for pose: Dictionary in flat.items.values():
			_check(pose.parent in ["a", "b", "sheath"], kind + " assist still uses original floors")
		_round_trip(flat)
		for box: String in Rules.BOXES[kind]:
			for n in range(1, 1 + Rules.layer_count(kind)):
				var key := Rules.parent_at(box, n)
				_check(Rules.base_box(key) == box and Rules.level(key) == n, key + " address")
				_check(Rules.parent_at(key, 1) == box and Rules.floor_size(kind, key) == Rules.floor_size(kind, box), key + " same carton")
		var first: String = Rules.MANIFEST[kind][0]
		var invalid := ["", "a0", "a1", "a02", "a2 ", "a4", "b3", "tray2", "c2"]
		if kind != "P03":
			invalid.append("a3")
		if kind in ["P02", "P03"]:
			invalid.append("b2")
		if kind == "P02":
			invalid.append("a2")
		for key: String in invalid:
			_reject(flat, first, key, Vector2i.ZERO, "manifest")
			var bad := flat.duplicate(true)
			bad.items[first].parent = key
			_check(Rules.restore(kind, bad).is_empty() and Rules.floor_size(kind, key) == Vector2i.ZERO, kind + " reject forged floor " + key)
	_check(Rules.used_height(Rules.solution("P02"), "a") == 2, "sheathed sword occupies its holder")

func _reading() -> void:
	# Leave the original flat art carton untouched while enumerating the
	# reading carton. The two 2x2 items must sit against opposite edges.
	var source := Rules.solution("P01")
	if source.is_empty():
		return
	var flat_count := 0
	var gaps := 0
	for book_x: int in [0, 2]:
		for book_y in 2:
			for cards_y in 2:
				for memo_y: int in [0, 2]:
					for memo_x in 3:
						var sample := source.duplicate(true)
						sample.items.reading_book.x = book_x
						sample.items.reading_book.y = book_y
						sample.items.reading_cards.x = 2 - book_x
						sample.items.reading_cards.y = cards_y
						sample.items.memo.merge({"x": memo_x, "y": memo_y, "turn": 1}, true)
						if not Rules.can_seal("P01", sample):
							continue
						flat_count += 1
						var gap := Rules.gift_gap(sample)
						if not gap.is_empty():
							gaps += 1
							_check(gap.parent == "b" and gap.turn == 1 and gap.y in [0, 2], "flat card keeps original slot")
						for id: String in ["reading_book", "reading_cards", "memo"]:
							sample.items[id].parent = "b2"
						if not gap.is_empty():
							gap.parent = "b2"
						_check(Rules.can_seal("P01", sample) and Rules.gift_gap(sample) == gap, "same card location on upper floor")
	_check(flat_count == 20 and gaps == 16, "16 of 20 original reading layouts have a free slot")

	var data := Rules.fresh("P01")
	_put(data, "reading_book", "b2")
	_put(data, "reading_cards", "b2", 2)
	_put(data, "memo", "b", 0, 2, 1)
	_put(data, "tote", "a2")
	_put(data, "sketchbook", "a")
	_put(data, "art_card", "a", 2)
	_check(Rules.used_height(data, "a2") == 3 and Rules.used_height(data, "b") == 3, "two independent 2+1 stacks")
	_check(Rules.gift_gap(data) == {"parent":"b2", "x":0, "y":2, "turn":1}, "memo below does not block a card beside the books")
	_round_trip(data)
	var before := data.duplicate(true)
	_check(Rules.change_form(data, "tote") == "lid" and data == before, "folding makes the upper tray too tall")
	_reject(data, "reading_cards", "b", Vector2i(2, 0), "lid")
	# All real cartons have ample capacity for their assigned batches. Exercise
	# the exact load boundary on a local copy without changing the game tables.
	var limit: Array = Rules.BOXES.P01.b.duplicate()
	limit[3] = 6
	_check(Rules._carton_issue(data, "b", limit, false) == "weight", "combined load exceeds six")
	limit[3] = 7
	_check(Rules._carton_issue(data, "b", limit, true).is_empty(), "whole carton can weigh seven")
	var mixed := Rules.fresh("P01")
	_put(mixed, "art_card", "b2")
	_put(mixed, "reading_book", "b")
	_check(Rules.valid("P01", mixed) and Rules.issue("P01", mixed, true) == "mixed", "destination shared across floors")
	_check(Rules.gift_gap(mixed).is_empty(), "no card on an unresolved shipment")

func _supplies() -> void:
	var data := Rules.fresh("P03")
	_put(data, "tissues", "a3")
	_check(Rules.used_height(data, "a") == 1, "empty trays take no room")
	_put(data, "toothbrush", "a2")
	_reject(data, "tissues", "a2", Vector2i.ZERO, "overlap")
	_reject(data, "toothbrush", "a3", Vector2i(2, 1), "overhang")
	_put(data, "towel", "a")
	_put(data, "pads", "a", 2)
	_put(data, "pencil_case", "a", 0, 2, 1)
	_check(Rules.used_height(data, "a3") == 4, "unfolded towel below two thin trays")
	_round_trip(data)
	var before := data.duplicate(true)
	_check(Rules.change_form(data, "towel") == "lid" and data == before, "compressed towel cannot crush two upper trays")
	var bad := data.duplicate(true)
	bad.items.towel.form = "folded"
	_check(Rules.restore("P03", bad).is_empty(), "reject overheight save")
	_put(data, "tissues", "a2", 1)
	_check(Rules.used_height(data, "a") == 3 and Rules.can_seal("P03", data), "emptying top tray frees one unit")

func _last_pair() -> void:
	var data := Rules.fresh("P08")
	_put(data, "record", "a2")
	_put(data, "padding", "a", 3)
	_check(Rules.issue("P08", data, true) == "gap", "edge pad is on a different level")
	_put(data, "padding", "a2", 3)
	_put(data, "reading_book", "b2")
	_put(data, "pouch", "b")
	_put(data, "board_game", "b", 2)
	_check(Rules.change_form(data, "badge").is_empty(), "case the badge")
	_put(data, "badge", "b", 2, 2, 1)
	_check(Rules.used_height(data, "b") == 5 and Rules.used_height(data, "a") == 2, "3+2 activities fit opposite the protected disc")
	_round_trip(data)
	_reject(data, "board_game", "b2", Vector2i(2, 0), "lid")
	_put(data, "padding", "a2", 3, 1)
	_check(Rules.issue("P08", data, true) == "gap", "upper pad must cover the full edge")
	_put(data, "padding", "a2", 0, 3, 1)
	_check(Rules.can_seal("P08", data), "full edge protected after rotation")

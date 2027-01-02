extends SceneTree
## Standalone isolated QA. No production saves, host mouse automation or audio.
## Run with Godot -s res://tests/sharing_parcels.gd in a prepared QA project.

const Rules := preload("res://scripts/sharing/parcel_rules.gd")
const Table := preload("res://scripts/sharing/parcel_table.gd")
var failures: Array[String] = []
var passed := 0
var checked_gaps := 0
var desk: Table
var viewport: SubViewport
var history: Array[Dictionary] = []
var latest := ""
var english := false

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		print("PARCEL_FAIL ", message)
	else:
		passed += 1

func _run() -> void:
	for kind: String in Rules.MANIFEST:
		check(not Rules.can_seal(kind, {}), kind + " empty state")
		var solution := Rules.solution(kind)
		if not Rules.can_seal(kind, solution):
			check(false, kind + " no assist solution")
			continue
		check(Rules.can_seal(kind, JSON.parse_string(JSON.stringify(solution))), kind + " full restore")
		_count(kind, "a", solution)
		if Rules.BOXES[kind].has("b"):
			_count(kind, "b", solution)
		_bad_records(kind, solution)
	check(checked_gaps == 16, "exactly sixteen of twenty reading layouts accept a 1x2 gift")
	_obstacles()
	viewport = SubViewport.new()
	viewport.disable_3d = true
	viewport.size = Vector2i(1500, 780)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for locale: bool in [false, true]:
		english = locale
		await _check_rotation_clearance()
		await _reading()
		await _regrip()
		await _settle()
		await _turn_in_hand()
		await _scabbard_mouth()
		await _sword()
		await _essentials()
		await _last_boxes()
		_remove_desk()
	viewport.queue_free()
	await process_frame
	print("SHARING_PARCELS passed=", passed, " failed=", failures.size())
	quit(0 if failures.is_empty() else 1)

# Start with the other carton intact. Enumerate every upright or quarter-turn
# packing of this batch through the same placement and lid checks as the desk.
func _count(kind: String, box: String, solution: Dictionary) -> void:
	var state := solution.duplicate(true)
	var ids := []
	for id: String in Rules.MANIFEST[kind]:
		if state.items[id].parent == box:
			ids.append(id)
			Rules.place(state, id, "tray", Vector2i.ZERO, 0)
	var totals := _enumerate(state, box, ids, 0)
	var expected := {"P01a": 8, "P01b": 20, "P02a": 12, "P03a": 128, "P08a": 16, "P08b": 2}
	check(totals == expected[kind + box], "%s %s layouts %d" % [kind, box, totals])
	print("BOX ", kind, " ", box, " layouts=", totals)
	ids.reverse()
	var reverse_total := _enumerate(state, box, ids, 0, true)
	check(reverse_total == totals, kind + " reverse placement order")

func _enumerate(data: Dictionary, box: String, ids: Array, index: int, reverse_order := false) -> int:
	if index == ids.size():
		if not Rules.can_seal(data.kind, data):
			return 0
		if data.kind == "P01" and box == "b" and not reverse_order and not Rules.gift_gap(data).is_empty():
			checked_gaps += 1
		return 1
	var id: String = ids[index]
	var floor_size := Rules.floor_size(data.kind, box)
	var shape := Rules.size_of(id, data.items[id])
	var count := 0
	var orientations := 1 if shape.x == shape.y else 2
	for index_turn in orientations:
		var rotation := index_turn + (2 if reverse_order else 0)
		for y in floor_size.y:
			for x in floor_size.x:
				if Rules.place(data, id, box, Vector2i(x, y), rotation).is_empty():
					count += _enumerate(data, box, ids, index + 1, reverse_order)
					Rules.place(data, id, "tray", Vector2i.ZERO, 0)
	return count

func _bad_records(kind: String, solution: Dictionary) -> void:
	var id: String = Rules.MANIFEST[kind][0]
	var saved := solution.duplicate(true)
	saved.items[id].turn = 0.5
	check(not Rules.valid(kind, saved), kind + " reject fractional turn")
	saved = solution.duplicate(true)
	saved.items[id].parent = "private_letter"
	check(not Rules.valid(kind, saved), kind + " reject illegal container")
	saved = solution.duplicate(true)
	saved.items[id].form = "folded"
	check(not Rules.valid(kind, saved), kind + " reject imaginary compression")
	saved = solution.duplicate(true)
	saved.items[id].y = 90000
	check(not Rules.valid(kind, saved), kind + " reject off-table coordinates")
	saved = solution.duplicate(true)
	saved.items[id] = null
	check(not Rules.valid(kind, saved), kind + " reject incomplete pose")
	saved = solution.duplicate(true)
	saved.items.private_letter = saved.items[id].duplicate()
	check(not Rules.can_seal(kind, saved), kind + " reject added private item")
	saved = solution.duplicate(true)
	saved.items[id].content = "heirloom"
	check(not Rules.can_seal(kind, saved), kind + " reject hidden items")
	check(Rules.can_seal(kind, solution), kind + " corrupt copies did not mutate source")

func _obstacles() -> void:
	var book := Rules.fresh("P01")
	check(Rules.place(book, "reading_book", "a", Vector2i.ZERO, 0).is_empty(), "a book may be tried in either carton")
	var preserved := book.duplicate(true)
	for y in 2:
		for x in 2:
			check(Rules.place(book, "reading_cards", "a", Vector2i(x, y), 1) == "overlap", "two squares don't fit despite their area")
	check(preserved == book, "collision has no side effects")
	check(Rules.place(book, "art_card", "a", Vector2i(2, 0), 0).is_empty(), "labels do not magnetize placement")
	check(Rules.issue("P01", book, true) == "mixed", "destinations checked on sealing")
	var sword := Rules.fresh("P02")
	check(Rules.place(sword, "sheath", "a", Vector2i(0, 1), 0).is_empty(), "sheath goes in first")
	check(Rules.place(sword, "sword", "a", Vector2i.ZERO, 0).is_empty(), "separate rows possible")
	check(Rules.issue("P02", sword, true) == "loose", "exposed model feedback at confirmation")
	check(Rules.change_form(sword, "sword").is_empty(), "sheathe without duplicating")
	check(Rules.place(sword, "sword", "tray", Vector2i.ZERO, 0) == "nested", "must withdraw contained sword")
	check(Rules.place(sword, "sheath", "tray", Vector2i.ZERO, 3).is_empty() and sword.items.sword.turn == 3, "contained turn follows holder")
	check(Rules.change_form(sword, "sheath").is_empty() and sword.items.sword.parent == "tray", "withdrawal puts model back")
	check(Rules.place(sword, "sword", "tray", Vector2i.ZERO, 0).is_empty() and Rules.change_form(sword, "sword") == "mouth", "reject perpendicular insertion")
	check(not Rules.fits_inside("badge", "sheath") and not Rules.fits_inside("sword", "pouch"), "no cross-holder bypass")
	var goods := Rules.solution("P03")
	var previous := goods.duplicate(true)
	check(not Rules.change_form(goods, "towel").is_empty() and goods == previous, "cannot unfold through neighbouring goods")
	check(Rules.change_form(goods, "pads") == "fixed", "sealed pack cannot be opened")
	check(Rules.change_form(goods, "toothbrush") == "fixed", "rigid toothbrush cannot bend")
	var final := Rules.fresh("P08")
	check(Rules.place(final, "record", "a", Vector2i.ZERO, 1).is_empty(), "try record in larger box")
	check(Rules.place(final, "padding", "a", Vector2i(3, 1), 2).is_empty(), "short edge may be tried")
	check(Rules.issue("P08", final, true) == "gap", "short edge has a physical explanation")
	check(not Rules.supports_edge(Rect2i(0, 0, 3, 3), Rect2i(3, 1, 1, 3)), "partial pad edge")
	check(Rules.supports_edge(Rect2i(0, 0, 3, 3), Rect2i(0, 3, 3, 1)), "full horizontal pad")
	check(Rules.change_form(final, "pouch") == "fixed", "already occupied accessory pouch")
	check(Rules.change_form(final, "badge").is_empty() and final.items.badge.form == "cased", "badge is protected, never folded")

func _check_rotation_clearance() -> void:
	# Two quarter-turn parities span every bounding box. Check them together
	# so a turned piece can't intrude on a neighbour or the side bookmarks.
	for kind: String in Rules.MANIFEST:
		await _open(kind)
		var ids: Array = Rules.MANIFEST[kind]
		for mask in (1 << ids.size()):
			for i in ids.size():
				desk._data.items[ids[i]].turn = (mask >> i) & 1
			desk._sync()
			var occupied: Array[Rect2] = []
			for id: String in ids:
				var rect: Rect2 = desk._pieces[id].get_rect()
				var tag := "%s %d %s" % [kind, mask, id]
				check(Table.COUNTER.encloses(rect), "fits on counter " + tag)
				check(rect.size.is_equal_approx(Vector2(Rules.size_of(id, desk._data.items[id])) * desk._unit), "unchanged scale " + tag)
				for floor_rect: Rect2 in desk._boxes.values():
					check(not rect.intersects(floor_rect.grow(8)), "clear of carton " + tag)
					if kind=="P03":
						check(floor_rect.position.x-rect.end.x>=20, "hand room beside the lip "+tag)
						for side: Button in desk._tabs.values():
							check(Table.COUNTER.encloses(side.get_rect()), "whole tab visible "+tag)
				for tab: Button in desk._tabs.values():
					check(not tab.get_rect().intersects(rect), "clear of bookmark " + tag)
				for peer: Rect2 in occupied:
					check(not rect.intersects(peer), "rotation clearance " + tag)
				occupied.append(rect)
		_remove_desk()

func _remove_desk() -> void:
	if is_instance_valid(desk):
		viewport.remove_child(desk)
		desk.free()
	history.clear()

func _open(kind: String, saved: Dictionary = {}) -> void:
	_remove_desk()
	latest = ""
	desk = Table.new()
	desk.size = Vector2(1500, 780)
	viewport.add_child(desk)
	desk.changed.connect(_record)
	desk.hint.connect(_hint)
	desk.setup(kind, english, saved)
	await process_frame
	check(latest != "", kind + " announces packing condition")
	check(desk.size == Vector2(1500, 780), kind + " desk scoped")
	for box: String in desk._boxes:
		var floor_rect: Rect2 = desk._boxes[box]
		check(floor_rect.size == Vector2(Rules.floor_size(kind, box)) * desk._unit, kind + " packing pitch matches floor")
	for id: String in desk._visible_ids():
		var item: Control = desk.get_node("Parcel_" + id)
		check(item.get("flat") != null and item.visible, kind + " original texture " + id)
		check(Rect2(Vector2.ZERO, desk.size).encloses(item.get_rect()), kind + " bounds " + id)
		check(desk._hit(item.get_rect().get_center()) == id, kind + " reachable center " + id)
		check(item.get("selected") == (id == desk._active), kind + " single backing " + id)
		for other: String in desk._visible_ids():
			if id != other:
				check(not item.get_rect().intersects(desk.get_node("Parcel_" + other).get_rect()), kind + " no overlap " + id + " " + other)
	_check_slips()

func _check_slips() -> void:
	check(not desk.has_node("PackingKeys") and not desk.has_node("DonationLabel"), "no duplicate tickets")
	for slip: Label in [desk.get_node("ParcelSelected")] + desk._tags.values():
		var font := slip.get_theme_font("font")
		var point := slip.get_theme_font_size("font_size")
		var margin := slip.get_theme_stylebox("normal").get_minimum_size()
		for line: String in slip.text.split("\n"):
			check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x <= slip.size.x - margin.x, "slip fits " + line)
		check(slip.position.y + slip.size.y <= desk.size.y, "caption within table " + str(slip.name))

func _scabbard_mouth() -> void:
	for turn in 4:
		var state := Rules.fresh("P02")
		for id: String in ["sword", "sheath"]:
			Rules.place(state, id, "tray", Vector2i.ZERO, turn)
		await _open("P02", state)
		var holder: Control = desk.get_node("Parcel_sheath")
		var axis := Vector2.RIGHT.rotated(turn * PI * 0.5)
		var run := maxf(holder.size.x, holder.size.y)
		var center := holder.get_rect().get_center()
		var rim := center - axis * run * 0.23
		var gap := center - axis * run * 0.45
		var tip := center + axis * run * 0.42
		check(desk._hit(gap).is_empty() and not desk._near_mouth(gap), "empty hilt room stays empty %d" % turn)
		check(desk._hit(tip) == "sheath" and not desk._near_mouth(tip), "closed end is not the mouth %d" % turn)
		check(desk._hit(rim) == "sheath" and desk._near_mouth(rim), "gold rim accepts model %d" % turn)
		_drag("sword", rim)
		check(desk.snapshot().items.sword.parent == "sheath" and history.size() == 1, "join at visible rim %d" % turn)
	var packed := Rules.fresh("P02")
	Rules.place(packed, "sword", "a", Vector2i.ZERO, 0)
	await _open("P02", packed)
	_drag("sword", _center("Parcel_sheath") + Vector2.RIGHT * desk._unit * 1.66)
	check(desk.snapshot() == packed and history.is_empty(), "closed end does not remove model from its box")
	check(latest == Table.OBSTACLES.mouth[int(english)], "closed end explains alignment")

func _record(state: Dictionary) -> void:
	check(Rules.valid(state.kind, state), "notify only valid poses")
	history.append(state)

func _hint(zh: String, en: String) -> void:
	latest = en if english else zh

func _center(path: String) -> Vector2:
	var node: Control = desk.get_node(path)
	return node.get_rect().get_center()

func _point(box: String, x: float, y: float) -> Vector2:
	var floor_rect: Rect2 = desk._boxes[box]
	return floor_rect.position + Vector2(x, y) * desk._unit

func _click(at: Vector2, down: bool, right := false, canceled := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	event.pressed = down
	event.canceled = canceled
	if down:
		event.button_mask = MOUSE_BUTTON_MASK_RIGHT if right else MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(event, true)

func _move(at: Vector2, down := true) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	if down:
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(motion, true)

func _drag(id: String, to: Vector2) -> void:
	_click(_center("Parcel_" + id), true)
	_move(to)
	_click(to, false)

func _wheel(at: Vector2, up: bool) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.pressed = down
		viewport.push_input(event, true)

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		viewport.push_input(event, true)

func _action(path: String) -> void:
	var at := _center(path)
	_move(at, false)
	_click(at, true)
	_click(at, false)

func _reading() -> void:
	await _open("P01")
	var start := desk.snapshot()
	var blank := _center("Parcel_reading_cards") + Vector2.DOWN * desk._unit * .88
	_click(blank, true)
	_click(blank, false)
	check(not desk._aiming and desk._active == "reading_book", "blank beside cards does not take a package")
	var origin := _center("Parcel_reading_book")
	var target := _point("a", 1, 1)
	for how in ["right", "focus", "lost", "canceled", "escape"]:
		_click(origin, true)
		_move(target)
		match how:
			"right":
				_click(target, true, true)
				_click(target, false, true)
			"focus": desk.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			"lost": _move(target, false)
			"escape": _key(KEY_ESCAPE)
		_click(target, false, false, how == "canceled")
		check(desk.snapshot() == start and history.is_empty(), "cancellation " + how)
		await create_timer(0.17).timeout
	_drag("reading_book", target)
	check(desk.snapshot().items.reading_book.parent == "a" and history.size() == 1, "drag and auto-register")
	var middle := desk.snapshot()
	_drag("reading_cards", target)
	check(desk.snapshot() == middle and history.size() == 1, "blocked release restores exact state")
	check(latest == ("It won’t fit here." if english else "这个空隙放不下"), "localized rejection")
	await _open("P01", JSON.parse_string(JSON.stringify(middle)))
	check(desk.snapshot() == middle, "mid-pack restore")
	_action("ParcelBack")
	check(desk.snapshot().items.reading_book.parent == "tray", "take back action")
	desk.assist()
	check(desk.ready_to_seal(), "first assisted seal")
	var stable := desk.snapshot()
	stable.items.tote.x = 21
	check(desk.ready_to_seal(), "snapshot has no live aliases")
	await _open("P01", middle)
	check(desk.snapshot() == middle and not desk.ready_to_seal(), "outer undo restores exact tray")
	await _open("P01", {})
	check(desk.snapshot() == start, "outer reset restores loose set")

func _regrip() -> void:
	await _open("P01")
	var book = desk._pieces.reading_book
	var mark := Vector2(0.10, -0.11)
	var start: Vector2 = book.on_table(book.base * mark)
	var end := _point("a", 1.2, 0.78)
	_click(start, true)
	_move(end)
	check(end.distance_to(book.on_table(book.base * mark)) < 0.1, "same spot stays under the hand while carrying a book")
	var carried: Vector2 = book.size
	_click(end, false, false, true)
	# Re-grab on the very first frame of the return, before it settles.
	var again := end + Vector2(7, 0)
	_click(end, true)
	_move(again)
	check(desk._dragging and carried.distance_to(book.size) < 1.0, "rebound catch preserves visible scale")
	check(again.distance_to(book.on_table(book.base * mark)) < 0.1, "rebound catch preserves the grip")
	_click(again, false)
	check(history.size() == 1 and desk.snapshot().items.reading_book.parent == "a", "only the second release packs")

func _settle() -> void:
	await _open("P01")
	_click(desk._pieces.reading_book.on_table(Vector2.ZERO), true)
	_move(_point("a", 1, 1))
	var seam := _point("a", 1.5, 1)
	_move(seam + Vector2(4, 0))
	check(desk._cell == Vector2i.ZERO, "slight hand movement keeps the same preview")
	_move(seam + Vector2(11, 0))
	check(desk._cell == Vector2i.RIGHT, "a deliberate nudge reaches the next column")
	_move(seam - Vector2(3, 0))
	_click(seam - Vector2(3, 0), false)
	check(history.size() == 1 and desk.snapshot().items.reading_book.x == 1, "release takes the visible preview")
	await _open("P01", desk.snapshot())
	_click(desk._pieces.art_card.on_table(Vector2.ZERO), true)
	_move(_point("a", 1.5, 0.5))
	var clear := _point("a", 1, 0.5) - Vector2(4, 0)
	_move(clear)
	_click(clear, false)
	var placed := desk.snapshot()
	check(history.size() == 1 and placed.items.art_card.parent == "a" and placed.items.art_card.x == 0 and placed.items.reading_book.x == 1, "an obstructed preview never sticks or displaces a neighbour")
	await _open("P01", placed)
	var card = desk._pieces.art_card
	var edge: Vector2 = card.on_table(Vector2(card.print_rect().position.x - 5, 0))
	check(desk._hit(edge) == "art_card", "packed print is reachable along its narrow edge")

func _turn_in_hand() -> void:
	await _open("P01")
	var before := desk.snapshot()
	var memo = desk._pieces.memo
	var mark := Vector2(0.0, 0.12)
	var grip: Vector2 = memo.on_table(memo.base * mark)
	_click(grip, true)
	_key(KEY_R)
	check(desk._dragging and desk._turn == 1 and grip.distance_to(memo.on_table(memo.base * mark)) < 0.1, "turn about the held point before the first motion")
	_wheel(grip, false)
	check(desk._turn == 0 and desk.snapshot() == before and history.is_empty(), "reverse wheel undoes the held turn without a write")
	_wheel(grip, true)
	_key(KEY_ESCAPE)
	_click(grip, false)
	check(desk.snapshot() == before and history.is_empty(), "turn and withdraw before setting down")
	await _open("P01")
	_action("PackingBox_b")
	_click(desk._pieces.memo.on_table(Vector2.ZERO), true)
	_wheel(_center("Parcel_memo"), true)
	_click(_point("b", 1, 2.5), false)
	var pose: Dictionary = desk.snapshot().items.memo
	check(history.size() == 1 and pose.turn == 1 and pose.parent == "b" and pose.x == 0 and pose.y == 2, "wheel then release without motion commits one horizontal placement")

func _sword() -> void:
	await _open("P02")
	_drag("sword", _center("Parcel_sheath"))
	check(desk.snapshot().items.sword.parent == "sheath" and not desk.get_node("Parcel_sword").visible, "join before boxing")
	_action("ParcelChange")
	check(desk.snapshot().items.sword.parent == "tray", "pull model out without duplicating it")
	await _open("P02")
	_drag("sheath", _point("a", 2, 0.5))
	await create_timer(0.18).timeout
	_drag("sword", _point("a", 2, 0.5))
	check(desk.snapshot().items.sword.parent == "sheath" and desk.snapshot().items.sheath.parent == "a", "join after boxing")
	_drag("sword_base", _point("a", 1, 1.5))
	_drag("sword_card", _point("a", 3.5, 1.5))
	check(desk.ready_to_seal(), "offset card is a valid alternate solution")
	var saved := desk.snapshot()
	await _open("P02", JSON.parse_string(JSON.stringify(saved)))
	check(not desk.get_node("Parcel_sword").visible and desk.ready_to_seal(), "parent-child relation survives close")
	desk.assist()
	check(history.is_empty() and desk.snapshot() == saved, "help leaves valid alternate packing intact")

func _essentials() -> void:
	await _open("P03")
	check(desk._hit(_center("Parcel_towel") + Vector2.DOWN * desk._unit * .88).is_empty(), "blank below towel is not cloth")
	check(not desk.has_node("FoodAlreadyPacked") and desk._boxes.size() == 1, "food is already sealed and cannot be mixed in")
	check(not desk._pieces.has("treat_a") and Rules.MANIFEST.P03.size() == 5, "only unpacked supplies on desk")
	var towel := _center("Parcel_towel")
	_click(towel, true)
	_click(towel, false)
	_action("ParcelChange")
	check(desk.snapshot().items.towel.form == "folded", "folding uses actual form")
	_key(KEY_R)
	_key(KEY_ENTER)
	_check_slips()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	var placed := desk.snapshot()
	check(placed.items.towel.turn == 1 and placed.items.towel.parent == "a" and placed.items.towel.y == 1, "keyboard placement")
	_key(KEY_ENTER)
	_key(KEY_RIGHT)
	_key(KEY_R)
	_key(KEY_ESCAPE)
	check(desk.snapshot() == placed, "cancel keyboard turn")
	_key(KEY_BACKSPACE)
	check(desk.snapshot().items.towel.parent == "tray", "keyboard retrieval")
	desk.assist()
	check(desk.ready_to_seal(), "all essentials fit")

func _last_boxes() -> void:
	await _open("P08")
	var pouch_center := _center("Parcel_pouch")
	for direction: int in [-1, 1]:
		check(desk._hit(pouch_center + Vector2.DOWN * direction * 60) == "pouch", "long edge of upright pouch")
	_key(KEY_ENTER)
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	check(desk.snapshot().items.record.parent == "b", "keyboard crosses cartons")
	_drag("padding", _point("b", 3.5, 1.5))
	_action("PackingBox_a")
	_drag("reading_book", _point("a", 3, 3))
	_drag("board_game", _point("a", 1, 3))
	_drag("pouch", _point("a", 1.5, 1))
	check(desk.snapshot().items.pouch.parent == "tray", "a long pouch cannot pass through the game box")
	await create_timer(0.18).timeout
	_action("ParcelRotate")
	_drag("pouch", _point("a", 1.5, 1))
	var mount := _center("Parcel_badge")
	_click(mount, true)
	_click(mount, false)
	_key(KEY_F)
	_drag("badge", _point("a", 3.5, 1))
	check(desk.ready_to_seal(), "rotated pouch plus protected badge and full-height padding")
	var complete := desk.snapshot()
	_key(KEY_F)
	check(desk.snapshot() == complete, "unboxing would overhang and stays undoable")
	await _open("P08", complete)
	check(desk.ready_to_seal(), "last carton reload")
	var horizontal := _center("Parcel_pouch")
	check(desk._hit(horizontal + Vector2.RIGHT * desk._unit * 1.23) == "pouch", "long edge of rotated pouch")

extends "res://tests/sharing_parcels.gd"

## Isolated table input, both languages. Pass -- --qa-out=<directory> in a
## graphical run for the loose and packed views of each of the four slips.
var output := ""
var captures := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):
			output = arg.trim_prefix("--qa-out=")
	if not output.is_empty():
		if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
			push_error("Captures need a graphical viewport and a writable --qa-out directory.")
			quit(2)
			return
	_layers_run.call_deferred()

func _layers_run() -> void:
	viewport = SubViewport.new()
	viewport.disable_3d = true
	viewport.size = Vector2i(1500, 780)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for locale: bool in [false, true]:
		english = locale
		await _two_cartons()
		await _single_floor()
		await _three_floors()
		await _empty_bottom()
		await _record_sleeve()
		_remove_desk()
	if not output.is_empty():
		check(captures == 16, "two pictures per slip per language")
	viewport.queue_free()
	await process_frame
	print("SHARING_LAYER_INPUT passed=", passed, " failed=", failures.size(), " captures=", captures)
	quit(0 if failures.is_empty() else 1)

func _picture(stage: String) -> void:
	if output.is_empty():
		return
	_move(Vector2(18, 562), false)
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var name := "%s-%s-%s.png" % ["en" if english else "zh", desk._kind, stage]
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty() or image.get_size() != viewport.size:
		check(false, name + " missing viewport image")
		return
	var result := image.save_png(output.path_join(name))
	check(result == OK, name + " captured")
	if result == OK:
		captures += 1

func _check_open_carton(box: String) -> void:
	check(desk.get("_open_box") == box, box + " is the open carton")
	for key: String in desk._boxes:
		var carton := desk.get_node_or_null("Carton_" + key) as Control
		check(carton != null and carton.is_visible_in_tree() == (key == box), key + " floor visibility")
	for parent: String in desk._tabs:
		check(desk._tabs[parent].is_visible_in_tree() == (Rules.base_box(parent) == box), parent + " insert visibility")
	var items: Dictionary = desk.snapshot().items
	for id: String in items:
		var parent: String = items[id].parent
		if parent != "tray" and Rules.base_box(parent) != box:
			check(not desk._pieces[id].is_visible_in_tree() and id not in desk._visible_ids(), id + " in closed carton is not selectable")

func _switch_carton(box: String) -> void:
	var saved := desk.snapshot()
	var count := history.size()
	_action("PackingBox_" + box)
	_check_open_carton(box)
	check(history.size() == count and desk.snapshot() == saved, "switching cartons leaves both layouts intact")

func _tab(parent: String) -> void:
	var saved := desk.snapshot()
	var count := history.size()
	check(desk._tabs[parent].is_visible_in_tree(), parent + " insert can be clicked")
	_action("PackingLayer_" + parent)
	check(desk._layers[Rules.base_box(parent)] == Rules.level(parent), parent + " tab switches the view")
	check(desk._tabs[parent].get_meta("selected", false), parent + " tab shows selection")
	check(history.size() == count and desk.snapshot() == saved, "changing layers is not a packing step")

func _pack(id: String, parent: String, x: int, y: int) -> void:
	check(desk.get("_open_box") == Rules.base_box(parent) and desk._pieces[id].is_visible_in_tree(), id + " can be moved into the open carton")
	var count := history.size()
	var pose: Dictionary = desk.snapshot().items[id]
	var dims := Vector2(Rules.size_of(id, pose)) * 0.5
	var to := _point(Rules.base_box(parent), x + dims.x, y + dims.y)
	_drag(id, to)
	var now: Dictionary = desk.snapshot().items[id]
	check(history.size() == count + 1 and now.parent == parent and now.x == x and now.y == y, id + " placed on " + parent)

func _reopen() -> void:
	var packed := desk.snapshot()
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(packed))
	await _open(packed.kind, decoded)
	check(desk.snapshot() == packed and history.is_empty(), packed.kind + " exact poses after JSON reload")
	check(desk.ready_to_seal(), packed.kind + " still ready after reload")

func _two_cartons() -> void:
	await _open("P01")
	_check_open_carton("a")
	await _picture("loose")
	_pack("sketchbook", "a", 0, 0)
	_pack("art_card", "a", 2, 2)
	_tab("a2")
	var hidden := _point("a", 1, 1.5)
	check(not desk._pieces.sketchbook.visible and desk._pieces.reading_book.visible, "switching layers keeps loose goods accessible")
	_click(hidden, true)
	check(not desk._pressed and desk._hit(hidden).is_empty(), "a hidden book cannot be picked up")
	_move(_point("a", 2, 1.5))
	_click(_point("a", 2, 1.5), false)
	check(history.size() == 2, "no change from trying to move a hidden piece")
	_pack("tote", "a2", 0, 0)
	await create_timer(0.18).timeout
	var previous := _center("Parcel_tote")
	_switch_carton("b")
	_click(previous, true)
	check(not desk._pressed and desk._hit(previous).is_empty(), "closed A does not capture a press at the tote's old position")
	var blank := _point("b", 2, 1.5)
	_move(blank)
	_click(blank, false)
	check(history.size() == 3 and desk.snapshot().items.tote.parent == "a2", "dragging across empty B cannot unpack A")
	_pack("reading_book", "b", 0, 0)
	_pack("reading_cards", "b", 2, 0)
	_action("Parcel_memo")
	_key(KEY_ENTER)
	_key(KEY_2)
	check(desk._keyboard and desk._target_box == "b" and desk._layers.b == 2, "keyboard targets the open carton and changes its layer")
	_key(KEY_ESCAPE)
	check(not desk._keyboard and desk._layers.a == 2 and desk._layers.b == 1 and history.size() == 5, "keyboard withdrawal restores both views")
	_key(KEY_ENTER)
	_key(KEY_2)
	_key(KEY_ENTER)
	check(history.size() == 6 and desk.snapshot().items.memo.parent == "b2" and desk.ready_to_seal(), "keyboard places the last item once")
	check(desk._tabs.b2.tooltip_text.contains(Table.NAMES.memo[int(english)]), "upper tab lists its actual contents")
	# Both cartons are looking at layer two. The closed carton's layer-one
	# tab must not intercept the same screen position in the open carton.
	await create_timer(0.18).timeout
	await _carry_over("memo", "b")
	check(desk._layers.a == 2 and desk._layers.b == 1, "only the visible insert receives hover")
	_key(KEY_ESCAPE)
	_click(_center("PackingLayer_b"), false)
	check(desk._layers.b == 2 and history.size() == 6 and desk.ready_to_seal(), "withdrawing over B preserves the packed memo")
	_tab("b")
	_switch_carton("a")
	check(desk._layers.a == 2 and desk._pieces.tote.visible, "A reopens on its last viewed insert")
	_tab("a")
	await _picture("packed")
	await _reopen()
	_switch_carton("b")
	_tab("b2")
	check(desk._pieces.memo.visible and not desk._pieces.reading_cards.visible, "reopened upper floor accessible")
	_switch_carton("a")

func _single_floor() -> void:
	await _open("P02")
	await _picture("loose")
	check(desk._tabs.is_empty(), "one floor needs no switch")
	_key(KEY_2)
	_pack("sheath", "a", 0, 0)
	await create_timer(0.18).timeout
	_drag("sword", _point("a", 2, 0.5))
	_pack("sword_base", "a", 0, 1)
	_pack("sword_card", "a", 3, 1)
	check(history.size() == 4 and desk.snapshot().items.sword.parent == "sheath" and desk.ready_to_seal(), "single floor and inserted model")
	await _picture("packed")
	await _reopen()

func _carry_over(id: String, parent: String) -> void:
	var saved := desk.snapshot()
	var count := history.size()
	var tab := _center("PackingLayer_" + parent)
	_click(_center("Parcel_" + id), true)
	_move(tab)
	check(desk._layers[Rules.base_box(parent)] != Rules.level(parent), "passing a tab does not switch immediately")
	await create_timer(0.36).timeout
	check(desk._layers[Rules.base_box(parent)] == Rules.level(parent) and desk._dragging and desk._pieces[id].visible, id + " stays in hand over " + parent)
	check(desk.snapshot() == saved and history.size() == count, "holding over a tab does not store a partial move")

func _three_floors() -> void:
	await _open("P03")
	await _picture("loose")
	_pack("pads", "a", 0, 0)
	_pack("towel", "a", 2, 0)
	_action("Parcel_pencil_case")
	_key(KEY_R)
	await create_timer(0.18).timeout
	_pack("pencil_case", "a", 0, 2)
	var middle := _point("a", 0.5, 1.5)
	_click(_center("Parcel_tissues"), true)
	_move(_center("PackingLayer_a3"))
	_move(middle)
	await create_timer(0.35).timeout
	check(desk._layers.a == 1, "a quick pass over the tab never turns into a late switch")
	_key(KEY_ESCAPE)
	_click(middle, false)
	await create_timer(0.17).timeout
	await _carry_over("tissues", "a2")
	_move(middle)
	_click(middle, false)
	check(history.size() == 5 and desk.snapshot().items.tissues.parent == "a2", "second layer drop recorded once")
	var saved := desk.snapshot()
	# Press the number while still holding a packed piece, before the first
	# mouse motion. A visible preview alone does not mean the hand kept it.
	await create_timer(0.18).timeout
	_click(_center("Parcel_tissues"), true)
	_key(KEY_3)
	var across := _point("a", 2.5, 1.5)
	_move(across)
	check(desk._layers.a == 3 and desk._dragging and desk._pieces.tissues.is_visible_in_tree(), "number before first motion keeps the item visible")
	check(across.distance_to(_center("Parcel_tissues")) < 5.0 and desk._preview.visible, "held tissues and the new layer preview follow the pointer")
	_key(KEY_ESCAPE)
	_click(across, false)
	check(desk._layers.a == 2 and history.size() == 5 and desk.snapshot() == saved, "early number switch can still be withdrawn")
	for reason: String in ["right", "focus", "canceled"]:
		await create_timer(0.18).timeout
		await _carry_over("tissues", "a3")
		_move(middle)
		if reason == "right":
			_click(middle, true, true)
			_click(middle, false, true)
		elif reason == "focus":
			desk.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		_click(middle, false, false, reason == "canceled")
		check(desk._layers.a == 2 and desk._pieces.tissues.visible and not desk._dragging, reason + " restores the original floor")
		check(history.size() == 5 and desk.snapshot() == saved, reason + " cannot commit through a late release")
	await _carry_over("toothbrush", "a3")
	var top := _point("a", 0.5, 1.5)
	_move(top)
	_click(top, false)
	check(history.size() == 6 and desk.snapshot().items.toothbrush.parent == "a3" and desk.ready_to_seal(), "three layers packed by dragging")
	check(Rules.used_height(desk.snapshot(), "a") == 4, "two plus one plus one exactly reaches the lid")
	_tab("a")
	saved = desk.snapshot()
	_action("Parcel_towel")
	_action("ParcelChange")
	check(desk.snapshot() == saved and history.size() == 6 and latest == Table.OBSTACLES.lid[int(english)], "a taller fold would hit the lid and is refused")
	_key(KEY_ESCAPE)
	await _picture("packed")
	await _reopen()
	_tab("a3")
	check(desk._hit(top) == "toothbrush" and not desk._pieces.tissues.visible, "only the upper object receives input after reload")

func _empty_bottom() -> void:
	# All items on one upper insert is a valid save with no default-floor selection.
	await _open("P03")
	_tab("a2")
	_pack("pads", "a2", 0, 0)
	_pack("toothbrush", "a2", 3, 0)
	_action("Parcel_towel")
	_key(KEY_F)
	_action("Parcel_pencil_case")
	_key(KEY_R)
	await create_timer(0.25).timeout
	_pack("towel", "a2", 2, 0)
	_pack("pencil_case", "a2", 0, 2)
	_pack("tissues", "a2", 2, 2)
	check(desk.ready_to_seal() and Rules.used_height(desk.snapshot(), "a") == 4, "only the middle layer is occupied")
	await _reopen()
	check(desk._layers.a == 2 and desk._pieces.tissues.visible, "reopen at the first occupied layer")
	_tab("a")
	check(desk._visible_ids().is_empty() and desk._active.is_empty() and not desk._rotate.visible, "no action on a hidden selection")
	_key(KEY_BACKSPACE)
	_key(KEY_2)
	check(desk._layers.a == 2 and history.is_empty() and desk.ready_to_seal(), "number keys recover from an empty layer without unpacking")
	_action("Parcel_tissues")
	_key(KEY_BACKSPACE)
	check(history.size() == 1 and desk.snapshot().items.tissues.parent == "tray", "retrieval from a save with an empty bottom")

func _record_sleeve() -> void:
	await _open("P08")
	_check_open_carton("a")
	await _picture("loose")
	_pack("record", "a", 0, 0)
	_tab("a2")
	_pack("padding", "a2", 3, 0)
	_switch_carton("b")
	_pack("board_game", "b", 0, 0)
	_pack("pouch", "b", 2, 0)
	_action("Parcel_badge")
	_key(KEY_F)
	_key(KEY_R)
	await create_timer(0.25).timeout
	_pack("badge", "b", 0, 2)
	_tab("b2")
	_pack("reading_book", "b2", 0, 0)
	check(not desk.ready_to_seal() and Rules.issue("P08", desk.snapshot(), true) == "gap", "padding above the record does not protect the sleeve")
	_switch_carton("a")
	check(desk._layers.a == 2 and desk._pieces.padding.visible, "padding is visible again before the transfer")
	var count := history.size()
	await _carry_over("padding", "a")
	var edge := _point("a", 3.5, 1.5)
	_move(edge)
	_click(edge, false)
	check(history.size() == count + 1 and desk.snapshot().items.padding.parent == "a" and desk.ready_to_seal(), "same edge on the record's own layer permits sealing")
	_check_open_carton("a")
	await _picture("packed")
	await _reopen()

extends RefCounted

# The fresh trays on the normal route. A one-name move clicks a visible control,
# two names drag between controls, and a carton uses a centre in grid units.
# No state edits or assist fallback. The same actions run in both languages.
const MOVES := {
	"P01": [
		["Parcel_reading_book", "b", 1, 1], ["Parcel_reading_cards", "b", 3, 1],
		["Parcel_memo"], ["ParcelRotate"], ["Parcel_memo", "b", 1, 2.5],
		["Parcel_sketchbook", "a", 1, 1.5],
		["Parcel_tote"], ["ParcelChange"], ["Parcel_tote", "a", 2.5, 1],
		["Parcel_art_card", "a", 2.5, 2.5]
	],
	"P02": [
		["Parcel_sheath", "a", 2, 0.5], ["Parcel_sword", "Parcel_sheath"],
		["Parcel_sword_base", "a", 1, 1.5], ["Parcel_sword_card", "a", 3.5, 1.5]
	],
	"P03": [
		["Parcel_toothbrush", "a", 0.5, 1.5], ["Parcel_pads", "a", 2, 1],
		["Parcel_pencil_case", "a", 3.5, 1], ["Parcel_towel"], ["ParcelChange"],
		["ParcelRotate"], ["Parcel_towel", "a", 2, 2.5], ["Parcel_tissues", "a", 3.5, 2.5]
	],
	"P04": [["Panel0", "Panel1"], ["FoldRight"], ["TryWindow"]],
	"P05": [
		["Disc0", "Inner0"], ["Inner0", "Jacket0"], ["Disc1", "Inner2"],
		["Inner2", "Jacket2"], ["Disc2", "Inner1"], ["Inner1", "Jacket1"]
	],
	"P06": [["Item0", "Slip0"], ["Item1", "Slip1"], ["Item2", "Slip2"], ["CheckSlips"]],
	"P06b": [
		["Item0", "Slip1"], ["Item1", "Slip0"], ["Item2", "Slip2"],
		["ReadCopy"], ["ReadCopy"], ["CheckSlips"]
	],
	"P07": [["Pin0", "Backing0"], ["Pin1", "Backing1"], ["Pin2", "Backing1"]],
	"P08": [
		["Parcel_record", "b", 1.5, 1.5], ["Parcel_padding", "b", 3.5, 1.5],
		["Parcel_reading_book", "a", 3, 3], ["Parcel_board_game", "a", 1, 3],
		["Parcel_pouch"], ["ParcelRotate"], ["Parcel_pouch", "a", 1.5, 1],
		["Parcel_badge"], ["ParcelChange"], ["Parcel_badge", "a", 3.5, 1]
	]
}

static func _motion(point: Vector2, delta: Vector2, held: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = delta
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event)

static func _button(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	Input.parse_input_event(event)

static func _gesture(tree: SceneTree, start: Vector2, finish: Vector2) -> void:
	var origin := tree.root.get_final_transform() * start
	var destination := tree.root.get_final_transform() * finish
	_motion(origin, Vector2.ZERO, false)
	await tree.process_frame
	_button(origin, true)
	await tree.process_frame
	if origin != destination:
		for i in range(1, 7):
			_motion(origin.lerp(destination, i / 6.0), (destination - origin) / 6.0, true)
			await tree.process_frame
	_button(destination, false)
	await tree.create_timer(0.27).timeout

static func _visible(table: Control, key: String) -> Control:
	var item := table.find_child(key, true, false) as Control
	if not is_instance_valid(item) or not item.is_visible_in_tree() or (item is BaseButton and item.disabled):
		print("SHARING_INPUT_UNAVAILABLE ", key)
		return null
	return item

static func solve(table: Control, id: String) -> bool:
	if not is_instance_valid(table) or not table.is_inside_tree() or not MOVES.has(id):
		return false
	var tree := table.get_tree()
	await tree.create_timer(0.26).timeout
	for move: Array in MOVES[id]:
		if not is_instance_valid(table) or not table.is_visible_in_tree():
			return false
		# The paper desk rebuilds its controls after each move.
		var source := _visible(table, move[0])
		if source == null:
			return false
		var start := source.get_global_transform_with_canvas() * (source.size * 0.5)
		var finish := start
		if move.size() == 2:
			var target := _visible(table, move[1])
			if target == null:
				return false
			finish = target.get_global_transform_with_canvas() * (target.size * 0.5)
		elif move.size() == 4:
			var box: Rect2 = table.get("_boxes")[move[1]]
			var point := box.position + Vector2(move[2], move[3]) * float(table.get("_unit"))
			finish = table.get_global_transform_with_canvas() * point
		await _gesture(tree, start, finish)
	if not is_instance_valid(table) or not table.call("ready_to_seal"):
		print("SHARING_INPUT_INCOMPLETE ", id, " ", table.call("snapshot") if is_instance_valid(table) else null)
		return false
	return true

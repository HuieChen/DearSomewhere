extends SceneTree
## Isolated bag body. The host records button presses, never opening a player
## document, inventory file or save. Uses the regular three-column geometry.
const Item = preload("res://scripts/ui/bag_object_item.gd")
const Bag = preload("res://scripts/ui/bag_item_view.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://scripts/sharing/art.gd")
const GOODS := [
	["bookmark","书签","Bookmark"],["reading_book","闲书","Book"],["pencil_case","笔盒","Pencil case"],
	["food_pack","食品包","Food pack"],["shell","贝壳","Shell"],["star","星星","Star"],
	["towel","毛巾","Towel"],["card","卡片","Card"]]

class Host extends Control:
	var modal: Control
	var sound: Node
	var busy := false
	var _modal_dismissing_id := 0
	var english := false
	var turns := 0
	func _tr(zh: String, en: String) -> String:
		return en if english else zh
	func play(kind: String) -> void:
		if kind == "paper": turns += 1

var host: Host
var rows: Item.Rows
var slots: Array[Button] = []
var opened: Array[int] = []
var selected := -1
var locale := ""
var out := ""
var checks := 0
var errors := 0

func _initialize() -> void:
	var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
	if not ("isolated" in directory or "-qa" in directory or "/qa/" in directory) or AudioServer.get_driver_name() != "Dummy":
		push_error("Isolated QA userdata and Dummy audio required")
		quit(2)
		return
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--qa-out="): out = option.trim_prefix("--qa-out=")
		if option.begins_with("--lang="): locale = option.trim_prefix("--lang=")
	if locale not in ["", "zh", "en"] or (not out.is_empty() and (not out.is_absolute_path() or out.contains("://") or DirAccess.make_dir_recursive_absolute(out) != OK)):
		quit(2)
		return
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(message)

func _select(index: int) -> void:
	selected = index
	for i in slots.size():
		slots[i].mark_selected(i == selected)

func _build(en: bool) -> void:
	host = Host.new()
	host.english = en
	host.sound = host
	host.size = Vector2(1600, 900)
	root.add_child(host)
	host.modal = Control.new()
	UI.place(host.modal, host, Rect2(0, 0, 1600, 900))
	var paper := Bag.open_bag_surface(host.modal)
	rows = Item.Rows.new()
	rows.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rows.follow_focus = false
	rows.mouse_filter = Control.MOUSE_FILTER_STOP
	var rail := rows.get_v_scroll_bar()
	rail.custom_minimum_size.x = 7
	rail.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb := StyleBoxFlat.new()
		thumb.bg_color = Color("a17d4d", .42 if state == "grabber" else .7)
		thumb.set_corner_radius_all(3)
		thumb.content_margin_left = 3
		thumb.content_margin_right = 3
		rail.add_theme_stylebox_override(state, thumb)
	UI.place(rows, paper, Rect2(399, 381, 510, 190))
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.custom_minimum_size.y = 190
	rows.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 28)
	center.add_child(grid)
	for i in GOODS.size():
		var data: Array = GOODS[i]
		var slot := Item.new()
		slot.custom_minimum_size = Vector2(151, 162)
		slot.focus_mode = Control.FOCUS_ALL
		slot.accessibility_name = host._tr(data[1], data[2])
		grid.add_child(slot)
		slots.append(slot)
		var image := TextureRect.new()
		image.texture = Art.texture(data[0])
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		UI.place(image, slot, Rect2(12, 12, 127, 86))
		slot.attach_art(image)
		var caption := UI.label(slot, slot.accessibility_name, Rect2(4, 100, 143, 62), 21, Color("624c37"))
		caption.name = "ObjectCaption"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.pressed.connect(func(): opened.append(i))
		slot.focus_entered.connect(_select.bind(i))
	rows.bind_rows(host, grid)
	await _settle()

func _settle() -> void:
	for i in 3: await process_frame

func _point(item: Control) -> Vector2:
	return item.get_global_transform_with_canvas() * (item.size * .5)

func _button(point: Vector2, down: bool, index := MOUSE_BUTTON_LEFT, cancel := false) -> void:
	var evt := InputEventMouseButton.new()
	evt.button_index = index
	evt.position = point
	evt.global_position = point
	evt.pressed = down
	evt.button_mask = MOUSE_BUTTON_MASK_LEFT if down and index == MOUSE_BUTTON_LEFT else 0
	evt.canceled = cancel
	root.push_input(evt, true)

func _move(point: Vector2, held: bool) -> void:
	var evt := InputEventMouseMotion.new()
	evt.position = point
	evt.global_position = point
	evt.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(evt, true)

func _key(code: Key) -> void:
	for down in [true,false]:
		var evt := InputEventKey.new()
		evt.keycode = code
		evt.pressed = down
		root.push_input(evt, true)
		await process_frame
	await _settle()

func _press(item: Control, offset: Vector2, mode := "") -> void:
	var start := _point(item)
	var end := start + rows.get_global_transform_with_canvas().basis_xform(offset)
	_move(start, false)
	await process_frame
	_button(start, true)
	await process_frame
	if mode != "flick":
		_move(end, true)
		await process_frame
	match mode:
		"lost":
			_move(end, false)
		"focus":
			rows.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		"reverse":
			end = start
			_move(end, true)
		"track":
			check(rows.scroll_vertical > 0 and rows.scroll_vertical < 190, "moves with the hand before release")
	_button(end, false, MOUSE_BUTTON_LEFT, mode == "cancel")
	await _settle()

func _expect(index: int, message: String) -> void:
	var row := floori(float(index) / 3)
	check(slots[index].has_focus() and rows.current == index and selected == index, message + " focus & preview")
	check(rows.page.text == "%d / 3" % (row + 1) and rows.previous.disabled == (row == 0) and rows.following.disabled == (row == 2), message + " navigation")
	check(rows.get_global_rect().grow(1).encloses(slots[index].get_global_rect()), message + " complete object")

func _exercise(en: bool) -> void:
	slots.clear()
	opened.clear()
	await _build(en)
	var rail := rows.get_v_scroll_bar()
	check(rail.is_visible_in_tree() and rail.page < rail.max_value, "overflow is visible")
	check(rows.following.accessibility_name == ("Next row of items" if en else "下一排物品"), "localized prompt")
	await _press(slots[2], Vector2(6, 2))
	check(opened == [2], "ordinary click survives slight horizontal movement")
	_expect(2, "initial")
	await _press(slots[2], Vector2(0, 64))
	_expect(2, "top clamp")
	await _press(slots[2], Vector2(65, 4))
	_expect(2, "sideways pull")
	for mode: String in ["reverse", "lost", "focus", "cancel"]:
		await _press(slots[2], Vector2(3, -58), mode)
		_expect(2, mode)
		check(opened == [2] and rows.scroll_vertical == 0, mode + " no stale click or displacement")
	check(host.turns == 0, "no page sound for abandoned pulls")
	await _press(slots[2], Vector2(5, -65), "track")
	_expect(5, "one row up")
	await _press(slots[5], Vector2(0, -66), "flick")
	_expect(7, "release before a motion frame")
	await _press(slots[7], Vector2(0, -72))
	_expect(7, "bottom clamp")
	check(host.turns == 2 and opened == [2], "exactly two changes and no item opened during drags")
	var end_row := slots[6].get_global_rect().merge(slots[7].get_global_rect())
	check(absf(end_row.get_center().x - rows.get_global_rect().get_center().x) < 2, "last row centered with the rail")
	if not out.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(out.path_join("rows-" + ("en" if en else "zh") + ".png")) == OK, "bag capture")
	await _press(slots[7], Vector2(0, 64))
	_expect(5, "restore column through the short row")
	await _key(KEY_PAGEUP)
	_expect(2, "PageUp")
	var point := _point(slots[2])
	_button(point, true, MOUSE_BUTTON_WHEEL_DOWN)
	_button(point, false, MOUSE_BUTTON_WHEEL_DOWN)
	await _settle()
	_expect(5, "wheel")
	await _press(rows.previous, Vector2.ZERO)
	_expect(2, "arrow")
	check(opened == [2], "navigation never opens an item")
	await _press(slots[2], Vector2.ZERO)
	check(opened == [2, 2], "first tap after navigation opens exactly once")
	await _key(KEY_ENTER)
	check(opened == [2, 2, 2], "keyboard activation still works")
	host.queue_free()
	await process_frame

func _run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for en: bool in [false, true]:
		if locale.is_empty() or en == (locale == "en"):
			await _exercise(en)
	print("SHARING_ROWS checks=", checks, " failures=", errors)
	quit(1 if errors else 0)

extends Control
## A reading copy is independent of the parcel. Navigating it never awards an
## item or confirms a delivery. The owner persists snapshots in sharing_week.
signal closed
signal changed(data: Dictionary)
signal cue(kind: String)

const UI = preload("res://scripts/ui/paper_ui.gd")
const Bind = preload("res://scripts/bookshop/binding_art.gd")
const Leaf = preload("res://scripts/bookshop/turn_leaf.gd")
const Plates = preload("res://scripts/bookshop/plates.gd")
const Kitchen = preload("res://modules/restaurant/domain/recipe_method.gd")
const Art = preload("res://scripts/sharing/art.gd")
const Print = preload("res://scripts/sharing/library_print.gd")
const Register = preload("res://scripts/sharing/library_records.gd")
const COLLECTION = preload("res://data/sharing/library.json")
const CANVAS := Rect2(0, 0, 1600, 900)
const CLOTH := {"fables": "32514f", "food": "8e4a30", "fashion": "903d63"}
const FOOD := {
	"corn": preload("res://modules/restaurant/assets/prepared_food/corn.png"),
	"egg": preload("res://modules/restaurant/assets/prepared_food/egg.png"),
	"tomato": preload("res://modules/restaurant/assets/prepared_food/tomato.png"),
	"salt": preload("res://modules/restaurant/assets/prepared_food/salt.png"),
	"bread": preload("res://modules/restaurant/assets/prepared_food/bread.png"),
	"butter": preload("res://modules/restaurant/assets/prepared_food/butter.png"),
	"noodles": preload("res://modules/restaurant/assets/prepared_food/noodles.png"),
	"mushroom": preload("res://modules/restaurant/assets/prepared_food/mushroom.png"),
	"potato": preload("res://modules/restaurant/assets/prepared_food/potato.png"),
	"onion": preload("res://modules/restaurant/assets/prepared_food/onion.png")
}
var book := ""
var en := false
var page := 0
var mark := -1
var large := false
var last := 0
var data: Dictionary = {}
var accent: Color
var sheet: Control
var bar: Control
var register: Register
var lift: Leaf
var proof: Control
var previous_focus: Control
var closing := false
var grip: Dictionary = {}
var pending := -1
var settling := false
var landing := 0

func setup(host: Control, english: bool, key: String, saved: Dictionary) -> void:
	name = "SharingReader"
	mouse_filter = MOUSE_FILTER_STOP
	set_meta("owns_interaction_feedback", true)
	size = CANVAS.size
	en = english
	book = key
	var catalogue = COLLECTION.data
	if not catalogue is Dictionary or not catalogue.has(key):
		var page_error := UI.paper_leaf(self, Rect2(460, 360, 680, 180))
		Print.ink(page_error, _t("这册书暂时没法打开。", "This copy could not be opened."), Rect2(40, 42, 600, 90), 27, Print.INK, true)
		UI.tool_close(self, Vector2(1100, 310), request_close)
		return
	data = catalogue[key]
	if book == "records":
		register = Register.new()
		register.changed.connect(_record_changed)
		register.cue.connect(_sound)
		register.closed.connect(_done)
		UI.place(register, self, CANVAS)
		register.setup(host, en, data.selection, saved)
		return
	accent = Color(CLOTH[key])
	last = data.entries.size() + 1
	page = clampi(int(saved.get("page", 0)), 0, last)
	mark = clampi(int(saved.get("mark", -1)), -1, last)
	large = bool(saved.get("large", false))
	sheet = _spread(page)
	bar = Control.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(bar, self, CANVAS)
	var x := UI.tool_close(bar, Vector2(1487, 44), request_close)
	x.name = "CloseVolume"
	x.accessibility_name = _t("合上书", "Close book")
	Print.key(bar, "Contents", "", Rect2(15, 88, 122, 54), _jump.bind(0))
	Print.key(bar, "Bookmark", "", Rect2(15, 166, 122, 54), _bookmark)
	Print.key(bar, "Ribbon", "", Rect2(15, 228, 122, 54), _go_mark)
	Print.key(bar, "SwitchLanguage", "", Rect2(1463, 155, 122, 54), _language)
	Print.key(bar, "LargerPrint", "", Rect2(1463, 221, 122, 54), _larger)
	Print.key(bar, "Prev", "◀", Rect2(15, 722, 122, 75), turn.bind(-1))
	Print.key(bar, "Next", "▶", Rect2(1463, 722, 122, 75), turn.bind(1))
	_refresh()
	get_window().size_changed.connect(_cancel_grip)
	cue.emit("journal_cover")

func _t(zh: String, english: String) -> String:
	return english if en else zh

func _local(pair: Array) -> String:
	return str(pair[int(en)])

func _sound(kind: String) -> void:
	cue.emit(kind)

func _record_changed(state: Dictionary) -> void:
	changed.emit(state)

func snapshot() -> Dictionary:
	if is_instance_valid(register):
		return register.snapshot()
	return {"page": page, "mark": mark, "large": large}

func _save() -> void:
	changed.emit(snapshot())

func _refresh() -> void:
	bar.get_node("Prev").disabled = page <= 0
	bar.get_node("Next").disabled = page >= last
	bar.get_node("Prev").accessibility_name = _t("上一页", "Previous spread")
	bar.get_node("Next").accessibility_name = _t("下一页", "Next spread")
	var labels := {
		"Contents": _t("目录", "Contents"),
		"Bookmark": _t("取书签", "Unmark") if page == mark else _t("夹书签", "Mark"),
		"Ribbon": _t("第 %d 页", "Page %d") % (1 + 2 * mark),
		"SwitchLanguage": _t("English", "中文"),
		"LargerPrint": _t("原大小", "Smaller") if large else _t("放大", "Larger")
	}
	for id: String in labels:
		var b := bar.get_node(id) as Button
		b.text = labels[id]
		b.accessibility_name = b.text
		UI.fit_action(b, 23, 17)
	bar.get_node("Contents").disabled = page == 0
	bar.get_node("Ribbon").visible = mark >= 0 and mark != page

func _go_mark() -> void:
	if mark >= 0:
		_jump(mark)

func _bookmark() -> void:
	if is_instance_valid(lift) or closing:
		return
	mark = -1 if mark == page else page
	_redraw()
	cue.emit("letter_fold")
	_save()

func _language() -> void:
	if is_instance_valid(lift) or closing:
		return
	en = not en
	_redraw()
	cue.emit("journal_turn")

func _larger() -> void:
	if is_instance_valid(lift) or closing:
		return
	large = not large
	_redraw()
	_save()

func _redraw() -> void:
	sheet.hide()
	sheet.queue_free()
	sheet = _spread(page)
	move_child(bar, -1)
	_refresh()

func _spread(number: int) -> Control:
	var spread := Control.new()
	spread.name = "Spread%d" % number
	UI.place(spread, self, CANVAS)
	var stock := Bind.new()
	stock.bind("sharing_" + book, _local(data.title), 1912 if book == "fables" else 0, false, en)
	stock.case_color = accent
	stock.accent = accent
	if book == "fashion":
		stock.kind = Bind.Kind.ORBIT
		stock.paper = Color("fff2f0")
	elif book == "food":
		stock.kind = Bind.Kind.PASTURE
	UI.place(stock, spread, CANVAS)
	stock.apply_stock(stock, number, false)
	var running: String = _local(data.by)
	if number == 0:
		running = _t("目录", "Contents")
	elif number == last:
		running = _t("来源与图像许可", "Sources and image credits")
	for side in 2:
		var cx := 480 + 640 * side
		Print.ink(spread, _local(data.title) if side == 0 else running, Rect2(cx - 197, 78, 394, 47), 22, accent, true, null, 15)
		# Keep folios outside the centre ornament on the existing book stock.
		var folio_x := cx + (-207 if side == 0 else 207)
		Print.ink(spread, str(number * 2 + side + 1), Rect2(folio_x - 34, 774, 68, 39), 21, accent, true)
	if number == 0:
		_contents(spread)
	elif number == last:
		_colophon(spread)
	else:
		match book:
			"fables":
				_story(spread, data.entries[number - 1])
			"fashion":
				_looks(spread, data.entries[number - 1], number)
			"food":
				_dish(spread, _recipe(data.entries[number - 1]))
	if number == mark:
		var tab := UI.paper_leaf(spread, Rect2(1320, 33, 102, 61), Color("ffc9a5"))
		tab.name = "TuckedMark"
		Print.ink(tab, _t("书签", "Saved"), Rect2(5, 8, 92, 45), 22, accent, true)
	return spread

func _recipe(entry: Dictionary) -> Dictionary:
	if entry.get("source", "") != "kitchen_tomato_noodles":
		return entry
	var result := entry.duplicate(true)
	var zh := Kitchen.starter("zh")
	var english := Kitchen.starter("en")
	result.title = [zh.title, english.title]
	# The reading copy gives quantities and a fuller method for the same serving.
	result.ingredients = []
	for line: String in entry.ingredients:
		result.ingredients.append(line.replace("{ml}", str(int(zh.dish.water_ml))))
	return result

func _contents(panel: Control) -> void:
	var title := _local(data.title)
	var pic := Art.texture(book)
	_figure(panel, pic, Rect2(287, 157, 386, 305), title)
	Print.ink(panel, title, Rect2(224, 467, 512, 119), 39 if large else 35, accent, true)
	Print.ink(panel, _local(data.by), Rect2(240, 586, 480, 49), 28, Print.INK, true)
	Print.ink(panel, _local(data.opening), Rect2(224, 637, 512, 114), 28 if large else 25, Print.INK, true)
	var spacing := 73 if last > 5 else 92
	var start := 182 if last > 5 else 207
	for i in range(1, last + 1):
		var title_line := _t("来源与图像许可", "Sources and image credits")
		if i < last:
			var entry: Dictionary = data.entries[i - 1]
			title_line = _local(_recipe(entry).title) if book == "food" else _local(entry.title)
		var row := Print.key(panel, "Chapter%d" % i, title_line,
			Rect2(860, start + (i - 1) * spacing, 448, 62), _jump.bind(i), true)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_font_override("font", Print.Editions.FACE)
		row.add_theme_color_override("font_color", accent)
		UI.fit_action(row, 30 if large else 26)
		Print.ink(panel, "%02d" % (2 * i + 1), Rect2(1310, row.position.y, 62, 62), 24, accent, true)

func _story(panel: Control, entry: Dictionary) -> void:
	var pt := 34 if large else 28
	var left := _local(entry.left)
	var right := _local(entry.right)
	if large:
		left = left.replace("\n\n", "\n")
		right = right.replace("\n\n", "\n")
	Print.ink(panel, _local(entry.title), Rect2(226, 162, 508, 99), 36 if large else 33, accent, true)
	Print.ink(panel, left, Rect2(226, 267, 508, 455), pt, Print.INK, false, null, 23, 6)
	var image := Plates.load_plate(entry.plate)
	_figure(panel, image, Rect2(899, 162, 442, 127 if large else 195), Plates.caption(entry.plate))
	var y := 306 if large else 374
	Print.ink(panel, right, Rect2(865, y, 510, 727 - y), pt, Print.INK, false, null, 22, 6)

func _looks(panel: Control, entry: Dictionary, n: int) -> void:
	var name_ink := Print.hand("Rae", en)
	for side in 2:
		var cx := 480 + side * 640
		var group: Array = entry.looks[side]
		var title_line := _local(entry.left if side == 0 else entry.right)
		Print.ink(panel, title_line, Rect2(cx - 246, 151, 492, 84), 34 if large else 30, accent, true)
		var main := 298 if large else 272
		var layout := [
			Rect2(cx - main * .5 - 64, 249, main, main),
			Rect2(cx + 71, 390, 165, 165),
			Rect2(cx + 87, 241, 127, 127)
		]
		if n == 1 or n == 6:
			# Only the garment or the shoes change between the two pages.
			layout[0] = Rect2(cx - 237, 254, 292, 283)
			layout[1] = Rect2(cx + 71, 366, 182, 184)
			layout[2] = Rect2(cx + 96, 230, 115, 112)
		if n == 2 and side == 1:
			layout[0] = Rect2(cx - 228, 245, 216, 138)
			layout[1] = Rect2(cx + 8, 297, 206, 198)
			layout[2] = Rect2(cx - 210, 392, 202, 138)
		if n == 4 and side == 1:
			layout[0] = Rect2(cx - 248, 225, 238, 335)
			layout[1] = Rect2(cx + 4, 233, 235, 286)
		if n == 5 and side == 1:
			layout[1] = Rect2(cx + 36, 351, 205, 215)
		for i in group.size():
			var id: String = group[i]
			var item := Art.texture(id)
			var pair := ""
			if i == 0 and n in [1, 6]: pair = str(entry.looks[1 - side][0])
			elif id in ["rosette_rae", "rosette_nao"]: pair = id + "_back"
			_figure(panel, item, layout[i], title_line, [-6.0, 7.0, 3.0][i], id, pair)
	Print.ink(panel, _local(entry.title), Rect2(223, 553, 514, 49), 32 if large else 28, accent, true)
	Print.ink(panel, _local(entry.caption), Rect2(229, 607, 502, 141), 28 if large else 25, Print.INK, false, null, 19, 3)
	var note_parent := panel
	var note_at := Rect2(867, 567, 506, 178)
	if n == 2:
		# One physical insert in Rae's copy. It stays on this spread only.
		note_parent = UI.paper_leaf(panel, Rect2(865, 569, 509, 146), Color("ffddda"))
		note_parent.name = "RaeInsert"
		note_parent.rotation_degrees = -2
		# Rae folded the loose pink slip, not the printed artwork beneath it.
		var fold := Polygon2D.new()
		fold.name = "FoldCorner"
		fold.polygon = PackedVector2Array([Vector2(469, 6), Vector2(502, 40), Vector2(467, 37)])
		fold.vertex_colors = PackedColorArray([Color("fff1db"), Color("ecc6aa"), Color("faddc5")])
		note_parent.add_child(fold)
		var crease := Line2D.new()
		crease.width = 1.8
		crease.default_color = Color("9c45536d")
		crease.points = PackedVector2Array([Vector2(469, 6), Vector2(467, 37), Vector2(502, 40)])
		fold.add_child(crease)
		note_at = Rect2(26, 12, 457, 122)
	Print.ink(note_parent, _local(entry.note), note_at, 30 if large else 27, accent, true, name_ink, 19, 3)

func _dish(panel: Control, entry: Dictionary) -> void:
	var chef := Print.hand("chef", en)
	var title_line := _local(entry.title)
	Print.ink(panel, title_line, Rect2(222, 142, 516, 89), 41 if large else 35, accent, true, chef)
	var count := int(entry.servings)
	var timing := _t("%d 人份　·　约 %d 分钟", "Serves %d   ·   about %d min") % [count, int(entry.minutes)]
	Print.ink(panel, timing, Rect2(238, 237, 484, 43), 27 if large else 24, accent, true)
	for i in 2:
		_figure(panel, FOOD[entry.drawings[i]], Rect2(245 + i * 208, 291 + i * 51, 247, 210), title_line, -7.0 if i == 0 else 8.0)
	Print.ink(panel, _local(entry.ingredients), Rect2(222, 558, 516, 174), 30 if large else 26, Print.INK, true, null, 20, 5)
	var steps := _local(entry.method).split("\n", false)
	var available := 390.0 if entry.has("note") else 578.0
	var heights: Array[float] = []
	var pt := 31 if large else 26
	var pen := Print.Editions.FACE
	var space := 16.0
	# Share the type size across all three steps. A long middle step takes
	# more lines without squeezing the last one into the margin note.
	while true:
		heights.clear()
		for step in steps:
			var extent := pen.get_multiline_string_size(step, HORIZONTAL_ALIGNMENT_LEFT, 458, pt, -1, Print.BREAKS)
			heights.append(ceilf(extent.y) + 4 * ceili(extent.y / pen.get_height(pt)) + 5)
		if pt <= 18 or heights.reduce(func(total, h): return total + h, 0.0) + space * (steps.size() - 1) <= available:
			break
		pt -= 1
	var y := 141.0
	for i in steps.size():
		Print.ink(panel, str(i + 1), Rect2(856, y, 40, pen.get_height(pt) + 4), pt, accent, true, chef)
		var body := Print.ink(panel, steps[i], Rect2(902, y, 465, heights[i]), pt, Print.INK, false, pen, pt)
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		body.name = "RecipeStep%d" % (i + 1)
		y += heights[i] + space
	if entry.has("note"):
		var slip := UI.paper_leaf(panel, Rect2(868, 547, 506, 165))
		slip.name = "SaltInMargin"
		slip.rotation_degrees = -1.8
		Print.ink(slip, _local(entry.note), Rect2(28, 14, 450, 137), 33 if large else 30, accent, true, chef)

func _colophon(panel: Control) -> void:
	Print.ink(panel, _local(data.credits), Rect2(229, 177, 502, 535), 31 if large else 27, Print.INK)
	if book == "fables":
		Print.ink(panel, _t("克利夫兰艺术博物馆 · CC0", "The Cleveland Museum of Art · CC0"), Rect2(852, 166, 530, 74), 26, accent, true)
		for i in data.entries.size():
			var work := Plates.info(data.entries[i].plate)
			var artist := str(work.credit).get_slice(" (", 0)
			var id := str(work.object).get_file()
			Print.ink(panel, "%s\n%s  ·  %s" % [work.artwork, artist, id], Rect2(869, 244 + 119 * i, 508, 115), 24 if large else 22, Print.INK, false, null, 18)
	elif book == "fashion":
		_figure(panel, Art.texture("rosette_rae"), Rect2(875, 234, 294, 322), _t("彩带徽章", "Ribbon brooch"), -5)
		_figure(panel, Art.texture("rosette_nao"), Rect2(1136, 366, 221, 243), _t("紫色徽章", "Violet brooch"), 9)
		Print.ink(panel, "Dear Somewhere  ·  Sharing Week", Rect2(869, 630, 502, 80), 25, accent, true)
	else:
		_figure(panel, FOOD.bread, Rect2(919, 249, 308, 284), _t("面包", "Bread"), -6)
		_figure(panel, FOOD.butter, Rect2(1154, 431, 154, 134), _t("黄油", "Butter"), 8)
		Print.ink(panel, _local(data.by), Rect2(862, 605, 516, 61), 35, accent, true, Print.hand("chef", en))

func _figure(parent: Control, pic: Texture2D, at: Rect2, caption: String, tilt := 0.0, item := "", other := "") -> void:
	if not pic:
		return
	var picture := Print.art(parent, pic, at, tilt)
	var enlarge := Print.key(parent, "View" + str(picture.get_index()), "", at, _enlarge.bind(pic, caption, item, other), true)
	enlarge.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	enlarge.tooltip_text = _t("放大", "Enlarge")
	enlarge.accessibility_name = enlarge.tooltip_text + " · " + caption
	enlarge.pivot_offset = at.size * .5
	enlarge.rotation_degrees = tilt

func _enlarge(pic: Texture2D, caption: String, item := "", other := "") -> void:
	if is_instance_valid(lift) or is_instance_valid(proof) or closing:
		return
	previous_focus = get_viewport().gui_get_focus_owner()
	bar.process_mode = PROCESS_MODE_DISABLED
	sheet.process_mode = PROCESS_MODE_DISABLED
	proof = Control.new()
	proof.name = "Detail"
	UI.place(proof, self, CANVAS)
	var shade := ColorRect.new()
	shade.color = Color("211917d9")
	UI.place(shade, proof, CANVAS)
	var stock := UI.paper_leaf(proof, Rect2(237, 33, 1126, 833))
	Print.key(stock, "BackToPage", "", Rect2(0, 0, 1126, 833), _lower, true).accessibility_name = _t("回到书页", "Back to the page")
	if other.is_empty():
		Print.art(stock, pic, Rect2(57, 42, 1012, 620))
		Print.ink(stock, caption, Rect2(63, 671, 1000, 128), 26, Print.INK, true)
	else:
		var pin := item.begins_with("rosette")
		var at := Rect2(264, 53, 603, 579) if pin else Rect2(104, 68, 499, 536)
		var piece := Print.art(stock, pic, at, -4.0)
		piece.name = "Sample"
		piece.set_meta("look", item)
		var tee := item.ends_with("_top")
		if not pin:
			Print.art(stock, Art.texture("shorts" if tee else "skirt"), Rect2(631, 305, 341, 331), 5)
			Print.art(stock, Art.texture("hair_stars" if tee else "sling_bag"), Rect2(707, 75, 223, 212), 6)
		var change := _t("换袖色", "Swap sleeves") if tee else _t("换双鞋", "Try the other pair")
		if pin: change = _t("看背扣", "See the pin")
		var flip := Print.key(stock, "SwapSample", change, Rect2(387, 677, 355, 72), _swap_sample.bind(piece, item, other))
		flip.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	UI.tool_close(proof, Vector2(1338, 45), _lower).grab_focus()

func _swap_sample(piece: TextureRect, item: String, other: String) -> void:
	# A reader can compare one change at a time without marking Rae's book.
	var second: bool = piece.get_meta("look") == item
	var id := other if second else item
	piece.texture = Art.texture(id)
	piece.set_meta("look", id)
	if item.begins_with("rosette"):
		var flip: Button = piece.get_parent().get_node("SwapSample")
		flip.text = _t("看正面", "See the front") if second else _t("看背扣", "See the pin")
		flip.accessibility_name = flip.text
		cue.emit("pin_clasp")
	else:
		cue.emit("paper_touch")

func _lower() -> void:
	if is_instance_valid(proof):
		proof.hide()
		proof.queue_free()
		proof = null
		bar.process_mode = PROCESS_MODE_INHERIT
		sheet.process_mode = PROCESS_MODE_INHERIT
		if is_instance_valid(previous_focus):
			previous_focus.grab_focus()

func turn(step: int) -> void:
	if closing or not is_instance_valid(sheet) or is_instance_valid(proof):
		return
	if is_instance_valid(lift):
		if settling:
			pending = clampi(landing + step, 0, last)
		return
	_jump(page + step)

func _jump(number: int) -> void:
	if closing or number == page or number < 0 or number > last or is_instance_valid(lift) or is_instance_valid(proof):
		return
	_start_leaf(number)
	_settle(true)

func _start_leaf(number: int) -> void:
	var target := _spread(number)
	lift = Leaf.new()
	add_child(lift)
	lift.begin(sheet, target, {"page": number}, signi(number - page))
	move_child(bar, -1)

func _settle(advance: bool) -> void:
	if not is_instance_valid(lift) or settling:
		return
	settling = true
	# A cancelled turn falls back onto the original spread. Another press
	# during that return is relative to the page that will actually land.
	landing = int(lift.pending.page) if advance else page
	lift.release(advance, _settled.bind(advance))

func _settled(advance: bool) -> void:
	if closing or not is_instance_valid(lift):
		return
	settling = false
	if advance:
		page = int(lift.pending.page)
		sheet = lift.incoming
	lift.finish(sheet)
	lift = null
	move_child(bar, -1)
	_refresh()
	if advance:
		cue.emit("journal_turn")
		_save()
	var next := pending
	pending = -1
	if next >= 0 and next != page:
		_jump(next)

func _cancel_grip() -> void:
	if not grip.is_empty():
		grip.clear()
		_settle(false)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_grip()

func _input(event: InputEvent) -> void:
	if closing or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		request_close()
		return
	if is_instance_valid(register) or not is_instance_valid(sheet):
		return
	if is_instance_valid(proof):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			get_viewport().set_input_as_handled()
			_lower()
		return
	if not grip.is_empty():
		if event is InputEventMouseMotion:
			get_viewport().set_input_as_handled()
			if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
				_cancel_grip()
			else:
				_follow(get_global_transform_with_canvas().affine_inverse() * event.position)
			return
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			get_viewport().set_input_as_handled()
			if event.canceled or event.button_index == MOUSE_BUTTON_RIGHT or event.pressed:
				_cancel_grip()
				return
			var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			_follow(p)
			var start: Vector2 = grip.from
			var dx := (start.x - p.x) * int(grip.dir)
			var accepted := dx >= 115.0 and float(grip.peak) - dx < 24.0
			accepted = accepted or (start.distance_to(p) < 10.0 and not is_instance_valid(lift))
			var dir := int(grip.dir)
			grip.clear()
			if is_instance_valid(lift):
				_settle(accepted)
			elif accepted:
				turn(dir)
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not event.canceled and not is_instance_valid(lift):
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		var edge := -1 if Rect2(159, 145, 57, 598).has_point(at) else (1 if Rect2(1384, 145, 57, 598).has_point(at) else 0)
		if edge and page + edge >= 0 and page + edge <= last:
			grip = {"from": at, "dir": edge, "peak": 0.0}
			get_viewport().set_input_as_handled()
			return
	var step := UI.paper_step(event, self)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT: step = -1
			KEY_RIGHT: step = 1
			KEY_HOME:
				get_viewport().set_input_as_handled()
				_jump(0)
				return
			KEY_END:
				get_viewport().set_input_as_handled()
				_jump(last)
				return
	if step:
		get_viewport().set_input_as_handled()
		turn(step)

func _follow(at: Vector2) -> void:
	var start: Vector2 = grip.from
	var distance := (start.x - at.x) * int(grip.dir)
	grip.peak = maxf(float(grip.peak), distance)
	if distance > 9 and not is_instance_valid(lift):
		_start_leaf(page + int(grip.dir))
	if is_instance_valid(lift):
		lift.follow(maxf(0, distance), at.y - start.y)

func request_close() -> void:
	if closing:
		return
	if is_instance_valid(proof):
		_lower()
		return
	if not grip.is_empty():
		_cancel_grip()
		return
	closing = true
	if is_instance_valid(register):
		register.request_close()
		return
	cue.emit("journal_cover")
	_done()

func _done() -> void:
	closing = true
	closed.emit()

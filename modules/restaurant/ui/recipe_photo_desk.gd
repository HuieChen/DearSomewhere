extends Control
## The photograph stays fixed under the ink. Only the original PNG and
## normalized strokes are stored, so erasing never damages a player's plate.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Paper = preload("res://modules/restaurant/ui/paper_surface.gd")
const Ink = preload("res://modules/restaurant/ui/paper_ink.gd")
const Action = preload("res://modules/restaurant/ui/paper_action.gd")
const Canvas = preload("res://modules/restaurant/ui/poster_canvas.gd")
const FRAME := Rect2(320, 150, 960, 536)
const COLORS := ["443735", "ab493b", "47745b", "3b698a", "d48c23", "fff0cd"]
const WIDTHS := [5.0, 8.0, 19.0]
var game
var canvas
var en := false
var tools: Array[Button] = []

func tr2(zh: String, english: String) -> String:
	return english if en else zh

func build(owner_game, data: Dictionary) -> void:
	game = owner_game
	en = game.context.get("locale", "zh") == "en"
	var paper := Paper.new()
	UI.place(paper, self, Rect2(282, 46, 1036, 803))
	paper.draw.connect(func():
		var bounds := Rect2(FRAME.position - paper.position, FRAME.size)
		paper.draw_rect(bounds.grow(3), Color("9b7546"), false, 1.8, true))
	UI.place(Paper.new(), self, Rect2(28, 161, 229, 516))
	UI.place(Paper.new(), self, Rect2(1340, 161, 229, 516))
	var title := LineEdit.new()
	title.name = "PaperTitle"
	title.max_length = 60
	title.placeholder_text = tr2("菜名", "Dish name")
	title.text = str(data.get("title", ""))
	Ink.style(title, 34)
	UI.place(title, self, Rect2(325, 76, 607, 57))
	game._title_input = title
	var author := LineEdit.new()
	author.name = "PaperSignature"
	author.max_length = 40
	author.text = str(data.get("author", game.context.get("display_name", "Anne")))
	author.placeholder_text = tr2("署名", "Your name")
	author.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Ink.style(author, 27)
	UI.place(author, self, Rect2(960, 80, 310, 50))
	game._author_input = author
	if not game._recipe_photo.is_empty():
		var image := Image.new()
		if image.load_png_from_buffer(Marshalls.base64_to_raw(game._recipe_photo)) == OK:
			var photo := TextureRect.new()
			photo.name = "OriginalDishPhoto"
			photo.texture = ImageTexture.create_from_image(image)
			photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			photo.mouse_filter = MOUSE_FILTER_IGNORE
			UI.place(photo, self, FRAME)
	canvas = Canvas.new()
	canvas.name = "DishInk"
	canvas.locale = "en" if en else "zh"
	canvas.draw_paper = false
	canvas.ink = Color(COLORS[0])
	canvas.mode = "draw"
	canvas.brush_width = WIDTHS[0]
	canvas.eraser_radius = 22.0
	canvas.mouse_default_cursor_shape = CURSOR_CROSS
	UI.place(canvas, self, FRAME)
	canvas.custom_minimum_size = Vector2.ZERO
	if data.has("poster"): canvas.import_data(data.poster)
	canvas.draw.connect(draw_tip)
	canvas.mouse_exited.connect(canvas.queue_redraw)
	canvas.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseMotion: canvas.queue_redraw())
	game._recipe_canvas = canvas
	var notes := TextEdit.new()
	notes.name = "PaperNotes"
	notes.text = str(data.get("notes", ""))
	notes.placeholder_text = tr2("写下做法……", "Write your recipe…")
	Ink.style(notes, 25)
	notes.scroll_fit_content_height = false
	notes.text_changed.connect(func():
		if notes.text.length() > 2000: notes.text = notes.text.left(2000))
	UI.place(notes, self, Rect2(326, 703, 930, 82))
	game._notes_input = notes
	var status := Label.new()
	status.name = "RecipeSaveStatus"
	status.add_theme_font_override("font", Ink.font())
	status.add_theme_font_size_override("font_size", 22)
	status.add_theme_color_override("font_color", Color("973b28"))
	status.clip_text = true
	UI.place(status, self, Rect2(328, 788, 941, 45))
	game._editor_status = status
	for i in 3:
		var words: String = ["Ink", "Pencil", "Marker"][i] if en else ["墨笔", "铅笔", "粗笔"][i]
		var tool := tool_button("Brush%d" % i, words, Rect2(48, 199 + 104 * i, 183, 83), choose.bind(i))
		tool.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tool.draw.connect(brush_sample.bind(tool, i))
		tools.append(tool)
	tools.append(tool_button("Eraser", tr2("橡皮擦", "Eraser"), Rect2(48, 539, 183, 76), choose.bind(3)))
	for i in COLORS.size():
		var swatch := Button.new()
		swatch.name = "RecipeInk%d" % i
		swatch.accessibility_name = (["Ink", "Rust", "Leaf", "Blue", "Ochre", "Cream"] if en else ["深墨", "砖红", "草绿", "海蓝", "姜黄", "奶白"])[i]
		swatch.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			swatch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		swatch.draw.connect(ink_sample.bind(swatch, i))
		swatch.pressed.connect(color_selected.bind(i))
		UI.place(swatch, self, Rect2(1368 + (i % 2) * 91, 196 + floori(i / 2.0) * 89, 82, 82))
		tools.append(swatch)
	tool_button("UndoInk", tr2("撤销", "Undo"), Rect2(1361, 477, 184, 70), canvas.undo)
	tool_button("RedoInk", tr2("重做", "Redo"), Rect2(1361, 563, 184, 70), canvas.redo)
	tool_button("FileRecipe", tr2("收进菜谱", "Save page"), Rect2(1340, 712, 232, 85), save, true)
	tool_button("BackToBook", tr2("翻回菜谱", "Back to book"), Rect2(27, 712, 233, 85), game._show_cookbook, true)
	if not game.context.get("host_handles_escape", false):
		tool_button("CloseRecipe", "×", Rect2(1465, 40, 75, 66), game._close_modal, true)
	refresh()

func tool_button(id: String, words: String, area: Rect2, action: Callable, standalone := false) -> Button:
	var tool := Button.new()
	tool.name = id
	tool.text = words
	tool.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	Action.style(tool, not standalone, id == "FileRecipe")
	tool.add_theme_font_size_override("font_size", 28)
	tool.add_theme_constant_override("outline_size", 1)
	tool.add_theme_color_override("font_outline_color", Action.INK)
	UI.place(tool, self, area)
	tool.pivot_offset = area.size * .5
	tool.mouse_entered.connect(func(): tool.scale = Vector2.ONE * 1.05)
	tool.mouse_exited.connect(func(): tool.scale = Vector2.ONE)
	tool.pressed.connect(action)
	return tool

func brush_sample(tool: Button, index: int) -> void:
	var pen: Color = Color("775541") if canvas.mode == "erase" else canvas.ink
	if pen.get_luminance() > .75: pen = Color("af9460")
	var points := PackedVector2Array([Vector2(12, 49), Vector2(29, 37), Vector2(44, 40), Vector2(58, 30)])
	if index == 1:
		for offset in [-3, 0, 3]:
			tool.draw_polyline(Transform2D(0, Vector2(0, offset)) * points, Color(pen, .72), 1.6, true)
	else:
		tool.draw_polyline(points, pen, WIDTHS[index], true)

func ink_sample(swatch: Button, index: int) -> void:
	var selected: bool = Color(COLORS[index]) == canvas.ink
	var center := swatch.size * .5
	var radius := 31.0 if not swatch.is_hovered() else 35.0
	swatch.draw_circle(center + Vector2(1, 3), radius + 1, Color("734b353f"), true, -1, true)
	swatch.draw_circle(center, radius, Color(COLORS[index]), true, -1, true)
	if selected or swatch.has_focus():
		swatch.draw_arc(center, radius + 5, 0, TAU, 48, Action.INK, 3.0, true)

func choose(index: int) -> void:
	if index == 3:
		canvas.mode = "erase"
	else:
		canvas.mode = "draw"
		canvas.brush_kind = ["ink", "pencil", "marker"][index]
		canvas.brush_width = WIDTHS[index]
	refresh()

func color_selected(index: int) -> void:
	canvas.ink = Color(COLORS[index])
	canvas.mode = "draw"
	refresh()

func refresh() -> void:
	for i in tools.size():
		if i < 4:
			var active: bool = canvas.mode == "erase" if i == 3 else canvas.mode == "draw" and canvas.brush_kind == ["ink", "pencil", "marker"][i]
			tools[i].add_theme_stylebox_override("normal", UI.label_stock(Color("edc280"), Vector2(9, 4)) if active else StyleBoxEmpty.new())
		tools[i].queue_redraw()
	canvas.changed.emit()
	canvas.queue_redraw()

func save() -> void:
	if game._author_input.text.strip_edges().is_empty():
		game._editor_status.text = tr2("请留下署名。", "Sign this page before saving.")
		return
	var from_plate: bool = game._active_recipe_draft_key.begins_with("plate_")
	var original: String = game._recipe_photo
	game._save_recipe()
	if from_plate and game._modal_kind == "cookbook" and game._recipe_selected.has("id"):
		game.set_meta(&"drawn_truck_plate", {
			"revision":game._plating_revision, "photo":original, "id":game._recipe_selected.id})

func draw_tip() -> void:
	var tip: Vector2 = canvas.get_local_mouse_position()
	if not Rect2(Vector2.ZERO, canvas.size).has_point(tip): return
	var erase: bool = canvas.mode == "erase"
	var radius: float = canvas.eraser_radius if erase else canvas.brush_width * .5
	if not erase: canvas.draw_circle(tip, radius, canvas.ink, true, -1, true)
	canvas.draw_arc(tip, radius + 1.5, 0, TAU, 32, Color("fff9e7"), 1.8, true)
	canvas.draw_arc(tip, radius + 3.0, 0, TAU, 32, Color("573623"), 1.5, true)


extends Control
## Each guest's plate is archived under the active campaign save. Imported
## pages have their own shelf, even when both players signed as Anne.
const Repository = preload("res://modules/restaurant/storage/recipe_repository.gd")
const Method = preload("res://modules/restaurant/domain/recipe_method.gd")
const Ink = preload("res://modules/restaurant/ui/paper_ink.gd")
const Action = preload("res://modules/restaurant/ui/paper_action.gd")
const Canvas = preload("res://modules/restaurant/ui/poster_canvas.gd")
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const EDIT_SIZE := Vector2(960, 536)
const INK := Color("55392e")
const GREEN := Color("386451")
const PENDING := &"unsaved_truck_recipes"

static func shared_shelf(repository):
	return Repository.new(repository.storage_path.get_basename() + "_received.json")

static func recipe_dish(snapshot: Dictionary, day: int) -> Dictionary:
	# Never serialize live RIDs, instance IDs, pointers or a customer's dialogue.
	# Keep the actual measured portions and serving vessel, including cold food.
	var ingredients := []
	for part in snapshot.get("ingredients", []):
		if part is String:
			ingredients.append(part)
			continue
		var keep := {}
		for key in ["id", "ingredient_id", "cut", "garnish", "heat", "softness", "mass_kg", "volume_ml", "amount_ml"]:
			if part.has(key): keep[key] = part[key]
		ingredients.append(keep)
	var result := {"ingredients":ingredients, "truck_day":day}
	for key in ["water_ml", "burnt", "raw_count", "cut_count"]:
		if snapshot.has(key): result[key] = snapshot[key]
	var plating: Dictionary = snapshot.get("presentation", {})
	result["presentation"] = {"vessel":str(plating.get("vessel", "plate")), "broth_ml":float(plating.get("broth_ml", 0))}
	if ingredients.size() > Repository.MAX_DISH_INGREDIENTS:
		result.ingredients = Method.targets({"dish":result})
	return result

static func dish_title(game, snapshot: Dictionary) -> String:
	var title: String = game._prepared_name(snapshot)
	if title.is_empty(): title = game._dish_names(snapshot)
	return title.left(60).strip_edges()

static func remember(game, snapshot: Dictionary) -> bool:
	if snapshot.get("ingredients", []).is_empty(): return false
	# Saving a sketch from the plate and immediately serving that very
	# same arrangement must not append a second, unsigned copy.
	var drawn: Dictionary = game.get_meta(&"drawn_truck_plate", {})
	if not drawn.is_empty():
		game.remove_meta(&"drawn_truck_plate")
		if drawn.revision == game._plating_revision and drawn.photo == game._photo:
			for recipe in game.repository.load_recipes():
				if recipe.id == drawn.id:
					game._recipe_selected = recipe
					return true
	var record := {
		"title":dish_title(game, snapshot),
		"author":str(game.context.get("display_name", "Anne")).left(40),
		"dish":recipe_dish(snapshot, int(game.context.get("campaign_day", 1))),
		"thumbnail":game._photo,
	}
	var pending: Array = game.get_meta(PENDING, [])
	pending.append(record)
	game.set_meta(PENDING, pending)
	return retry(game)

static func retry(game) -> bool:
	var pending: Array = game.get_meta(PENDING, [])
	while not pending.is_empty():
		if not game.repository.save_recipe(pending.front()): return false
		pending.pop_front()
		game._recipe_selected = game.repository.load_recipes().back()
	if game.has_meta(PENDING): game.remove_meta(PENDING)
	return true

static func _mount(game, kind: String) -> Control:
	game._open_modal(kind, "", 1600)
	game.modal_body.get_child(0).hide()
	game._show_dish_counter(0)
	var desk := Control.new()
	desk.name = "RecipeBook" if kind == "cookbook" else "RecipeDrawing"
	desk.custom_minimum_size = Vector2(1600, 900)
	game.modal_body.add_child(desk)
	game.world.audio.play_effect("paper", .65)
	return desk

static func open(game) -> void:
	var desk := _mount(game, "cookbook")
	var book = load("res://modules/restaurant/ui/recipe_book.gd").new()
	book.game = game
	book.shared = shared_shelf(game.repository)
	UI.place(book, desk, Rect2(0, 0, 1600, 900))
	book.read_shelf(false, str(game._recipe_selected.get("id", "")))

static func draw_dish(game, snapshot: Dictionary, photo: String) -> void:
	var data := {
		"title":dish_title(game, snapshot),
		"author":str(game.context.get("display_name", "Anne")),
		"dish":recipe_dish(snapshot, int(game.context.get("campaign_day", 1))),
		"thumbnail":photo
	}
	edit(game, data, "plate_" + photo.sha256_text())

static func edit(game, record: Dictionary, draft_key: String) -> void:
	var desk := _mount(game, "recipe_editor")
	game._active_recipe_draft_key = draft_key
	game._editing_recipe_id = str(record.get("id", ""))
	var data: Dictionary = game._recipe_drafts.get(draft_key, record)
	game._recipe_dish = data.get("dish", {"ingredients":[]}).duplicate(true)
	game._recipe_photo = str(data.get("thumbnail", ""))
	var tools := preload("res://modules/restaurant/ui/recipe_photo_desk.gd").new()
	UI.place(tools, desk, Rect2(0, 0, 1600, 900))
	tools.build(game, data)

static func button(parent: Node, id: String, caption: String, box: Rect2, callback: Callable, primary := false) -> Button:
	var tab := Button.new()
	tab.name = id
	tab.text = caption
	tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Action.style(tab, not primary, primary)
	tab.add_theme_font_size_override("font_size", 26)
	tab.pressed.connect(callback)
	UI.place(tab, parent, box)
	tab.pivot_offset = box.size * .5
	tab.mouse_entered.connect(func():
		if not tab.disabled: tab.scale = Vector2.ONE * 1.045)
	tab.mouse_exited.connect(func(): tab.scale = Vector2.ONE)
	tab.button_down.connect(func(): tab.scale = Vector2.ONE * .97)
	tab.button_up.connect(func(): tab.scale = Vector2.ONE)
	return tab

var game
var shared
var received := false
var records: Array = []
var page := 0
var status: Label
var leaves: Control
var active_dialog: FileDialog

func tr2(zh: String, en: String) -> String:
	return en if game.context.get("locale", "zh") == "en" else zh

func _ready() -> void:
	# The truck is parsed on a worker even if nobody opens the book.
	# Load its cover and paper finish on the scene thread, on first use.
	var binding := TextureRect.new()
	binding.name = "RecipeBinding"
	binding.texture = load("res://assets/bookshop/binding.png")
	binding.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	binding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finish := ShaderMaterial.new()
	finish.shader = load("res://scripts/bookshop/stationery.gdshader")
	finish.set_shader_parameter("fibre", preload("res://scripts/ui/paper_fibre.gd").MASK)
	binding.material = finish
	UI.place(binding, self, Rect2(149, 25, 1302, 854))
	if not game.context.get("host_handles_escape", false):
		button(self, "CloseBook", "×", Rect2(1452, 28, 64, 62), game._close_modal, true)
	if game.has_meta(PENDING): retry(game)

func read_shelf(other: bool, preferred := "") -> void:
	received = other
	var shelf = shared if received else game.repository
	records = shelf.load_recipes()
	records.reverse()
	page = 0
	for i in records.size():
		if records[i].id == preferred: page = i
	render()
	if not shelf.get_last_error().is_empty() and not game.has_meta(PENDING):
		status.text = tr2("菜谱读取有误，原文件已保留。", "Check the book file. The original was kept.")

func label_at(words: String, box: Rect2, px: int, ink := INK) -> Label:
	var line := Label.new()
	line.text = words
	line.add_theme_font_override("font", Ink.font())
	line.add_theme_font_size_override("font_size", px)
	line.add_theme_color_override("font_color", ink)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.clip_text = true
	UI.place(line, leaves, box)
	return line

func render() -> void:
	if is_instance_valid(leaves):
		remove_child(leaves)
		leaves.queue_free()
	leaves = Control.new()
	leaves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(leaves, self, Rect2(0, 0, 1600, 900))
	var mine := button(leaves, "MyRecipes", tr2("我的菜谱", "My recipes"), Rect2(242, 114, 197, 58), change.bind(false), not received)
	var others := button(leaves, "OtherRecipes", tr2("收到的菜谱", "From friends"), Rect2(456, 114, 235, 58), change.bind(true), received)
	mine.disabled = not received
	others.disabled = received
	status = label_at("", Rect2(852, 575, 480, 72), 23, GREEN)
	status.name = "BookStatus"
	button(leaves, "ImportRecipe", tr2("导入菜谱", "Import page"), Rect2(1090, 661, 250, 58), exchange.bind(false))
	if game.has_meta(PENDING) and not received:
		status.text = tr2("有菜还没存好。", "Some plates are still unsaved.")
		button(leaves, "RetryRecipe", tr2("重试", "Retry"), Rect2(1172, 580, 143, 52), save_pending)
		status.size.x = 300
	if records.is_empty():
		empty_page()
		return
	var record: Dictionary = records[page]
	if not received: game._recipe_selected = record
	show_record(record)
	var previous := button(leaves, "PreviousRecipe", tr2("上一页", "Previous"), Rect2(234, 662, 160, 56), turn.bind(-1))
	var following := button(leaves, "NextRecipe", tr2("下一页", "Next"), Rect2(560, 662, 151, 56), turn.bind(1))
	previous.disabled = page == 0
	following.disabled = page + 1 == records.size()
	label_at("%d / %d" % [page + 1, records.size()], Rect2(394, 662, 166, 56), 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not received:
		button(leaves, "ExportRecipe", tr2("导出这一页", "Export page"), Rect2(836, 661, 241, 58), exchange.bind(true))
		button(leaves, "DrawRecipe", tr2("画这道菜", "Draw this dish"), Rect2(847, 497, 251, 61), draw_page.bind(record), true)
	button(leaves, "NewRecipe", tr2("新画一页", "New page"), Rect2(1111, 497, 218, 61), blank_page)

func save_pending() -> void:
	if retry(game): read_shelf(false)
	else: status.text = tr2("存储失败，请检查空间。", "Check free space.")

func empty_page() -> void:
	var sample := TextureRect.new()
	sample.texture = Sprites.food("tomato")
	sample.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sample.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.place(sample, leaves, Rect2(337, 271, 247, 235))
	label_at(tr2("收到的菜谱", "From friends") if received else tr2("厨房手记", "Kitchen notebook"), Rect2(850, 177, 470, 84), 41)
	var words := tr2("选一份朋友导出的菜谱文件，就能翻看对方的画和做法。", "Open a recipe file from a friend to see their drawing and notes.") if received else tr2("每次出餐，照片和用料都会收在这里。", "Each dish you serve leaves a photo and its ingredients here.")
	label_at(words, Rect2(850, 269, 455, 145), 28)
	if not received: button(leaves, "NewRecipe", tr2("新画一页", "Draw a page"), Rect2(850, 456, 235, 62), blank_page, true)

func show_record(record: Dictionary) -> void:
	var title := str(record.title)
	var title_line := label_at(title, Rect2(240, 179, 487, 108), 34 if title.length() < 24 else 23)
	title_line.name = "RecipeName"
	title_line.max_lines_visible = 3
	var poster: Dictionary = record.get("poster", {})
	var sheet := poster.has("recipe_sheet")
	var frame := Rect2(238, 289, 495, 276)
	var photo := str(record.get("thumbnail", ""))
	if not photo.is_empty() and not sheet:
		var image := Image.new()
		if image.load_png_from_buffer(Marshalls.base64_to_raw(photo)) == OK:
			var picture := TextureRect.new()
			picture.name = "RecipePhoto"
			picture.texture = ImageTexture.create_from_image(image)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UI.place(picture, leaves, frame)
	if not poster.is_empty():
		var ink := Canvas.new()
		ink.editable = false
		ink.draw_paper = false
		ink.locale = str(game.context.get("locale", "zh"))
		leaves.add_child(ink)
		ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ink.focus_mode = Control.FOCUS_NONE
		ink.custom_minimum_size = Vector2.ZERO
		ink.size = Vector2(560, 760) if sheet else EDIT_SIZE
		ink.position = Vector2(372, 285) if sheet else frame.position
		ink.scale = Vector2.ONE * (.4 if sheet else frame.size.x / EDIT_SIZE.x)
		ink.import_data(poster)
	label_at(str(record.author), Rect2(243, 595, 460, 62), 25, GREEN)
	var data: Dictionary = record.dish
	var day = data.get("truck_day")
	var heading := tr2("用料", "Ingredients")
	if (day is int or day is float) and int(day) in [1, 2, 3, 4, 5]:
		heading += tr2("   ·   第 %d 天", "   ·   Day %d") % int(day)
	label_at(heading, Rect2(852, 117, 477, 60), 33, GREEN)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.place(scroll, leaves, Rect2(850, 197, 492, 269))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 11)
	scroll.add_child(list)
	var amounts := {}
	for part in data.ingredients:
		var item: Dictionary = {"id":part} if part is String else part
		var id := str(item.get("id", item.get("ingredient_id", "")))
		if not amounts.has(id): amounts[id] = {"mass":0.0, "volume":0.0, "cut":false}
		var portion: Dictionary = amounts[id]
		var mass = item.get("mass_kg", 0)
		var volume = item.get("volume_ml", item.get("amount_ml", 0))
		if mass is float or mass is int: portion.mass += mass
		if volume is float or volume is int: portion.volume += volume
		if item.get("cut", false) is bool and item.get("cut", false): portion.cut = true
	for id: String in amounts:
		var portion: Dictionary = amounts[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 17)
		list.add_child(row)
		var food := TextureRect.new()
		food.texture = Sprites.food(id)
		food.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		food.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		food.custom_minimum_size = Vector2(56, 52)
		row.add_child(food)
		var words: String = game.ingredient_label(id)
		if portion.cut: words += tr2(" · 切块", " · cut")
		if portion.volume > 0: words += "   %d ml" % roundi(portion.volume)
		elif portion.mass > 0: words += "   %d g" % roundi(portion.mass * 1000)
		ingredient_line(row, words)
	if data.get("water_ml", 0) > 0: ingredient_line(list, tr2("汤汁  %d ml", "Broth  %d ml") % roundi(data.water_ml))
	if not str(record.notes).strip_edges().is_empty(): ingredient_line(list, str(record.notes))

func ingredient_line(parent: Control, words: String) -> void:
	var line := Label.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override("font", Ink.font())
	line.add_theme_font_size_override("font_size", 26)
	line.add_theme_color_override("font_color", INK)
	line.text = words
	parent.add_child(line)

func change(other: bool) -> void:
	game.world.audio.play_effect("paper", .5)
	read_shelf(other)

func turn(direction: int) -> void:
	if page + direction < 0 or page + direction >= records.size(): return
	page += direction
	game.world.audio.play_effect("paper", .55)
	render()
	leaves.position.x = direction * 12
	leaves.modulate.a = .48
	var animation := create_tween().set_parallel()
	animation.tween_property(leaves, "position:x", 0.0, .13)
	animation.tween_property(leaves, "modulate:a", 1.0, .13)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_instance_valid(active_dialog): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		turn(-1 if event.keycode == KEY_LEFT else 1)
		get_viewport().set_input_as_handled()

func blank_page() -> void:
	edit(game, {}, "truck_blank")

func draw_page(record: Dictionary) -> void:
	if record.get("poster", {}).has("recipe_sheet"):
		game._show_recipe_editor(record, true)
		return
	edit(game, record, str(record.id))

func exchange(exporting: bool) -> void:
	if is_instance_valid(active_dialog): return
	var dialog := FileDialog.new()
	active_dialog = dialog
	dialog.title = tr2("导出当前菜谱", "Export this recipe") if exporting else tr2("选择朋友的菜谱", "Open a friend's recipe")
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.json ; " + tr2("菜谱", "Recipe")])
	if exporting: dialog.current_file = "recipe.json"
	add_child(dialog)
	dialog.file_selected.connect(func(path: String):
		if exporting:
			if path.get_extension().is_empty(): path += ".json"
			var ok: bool = path.get_extension().to_lower() == "json" and not shared._is_storage_path(path) and game.repository.export_recipe_to(str(records[page].id), path) == OK
			status.text = (tr2("这一页已导出。", "Page exported.") if ok else tr2("请选择新的 JSON 文件。", "Choose a new JSON file."))
		else:
			var result: Dictionary = shared.import_from(path)
			if result.error.is_empty():
				read_shelf(true)
				status.text = tr2("收到 %d 页。", "%d pages added.") % int(result.added) if result.added > 0 else tr2("已经收过了。", "Already in this book.")
			else:
				status.text = tr2("无法读取这份菜谱。", "Cannot read this recipe file.")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(.82)

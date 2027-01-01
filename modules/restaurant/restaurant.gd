extends Node2D

signal shift_completed(result: Dictionary)
signal exit_requested
signal recipe_published(record: Dictionary)
signal poster_published(data: Dictionary)

const Session = preload("res://modules/restaurant/domain/kitchen_session.gd")
const Repository = preload("res://modules/restaurant/storage/recipe_repository.gd")
const Archive = preload("res://modules/restaurant/storage/kitchen_archive.gd")
const KitchenWorld = preload("res://modules/restaurant/world/kitchen_world.gd")
const PosterCanvas = preload("res://modules/restaurant/ui/poster_canvas.gd")
const PosterStore = preload("res://modules/restaurant/ui/poster_store.gd")
const MoodIcon = preload("res://modules/restaurant/ui/mood_icon.gd")
const RecipeMethod = preload("res://modules/restaurant/domain/recipe_method.gd")
const PaperAction = preload("res://modules/restaurant/ui/paper_action.gd")
const RecipeVignette = preload("res://modules/restaurant/ui/recipe_vignette.gd")
const PaperInk = preload("res://modules/restaurant/ui/paper_ink.gd")
const GuestRequests = preload("res://modules/restaurant/domain/guest_requests.gd")
const PaperPanel = preload("res://modules/restaurant/ui/paper_panel_style.gd")
const PaperPresentation = preload("res://scripts/ui/paper_presentation.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Talk = preload("res://scripts/rebuild/scene_dialogue.gd")
const CREAM: = UI.INK
const MUTED: = Color("7b7060")
const ACCENT := PaperAction.ACCENT
const DARK: = Color("382e25")

var session = Session.new()
var repository
var achievements
var _achievement_toast: CanvasLayer
var poster_store
var world
var context: Dictionary = {}
var session_id: String = ""
var layer: CanvasLayer
var hud: Control
var modal: Control
var modal_panel: PanelContainer
var modal_body: VBoxContainer
var clock_label: Label
var instruction_bar: Panel
var footer_caption := ""
var hint_label: Label
var _hud_elapsed := 0.0
var _fire_buttons: Dictionary = {}
var _stove_knob: Control
var pan_closeup: Control
var board_closeup: Control
var prep: Node
var service: Node
var _board_stock := false
var _previous_stock := {}
var _pan_view_button: Button
var _season_button: Button
var _before_seasoning: Dictionary = {}
var _cut_to_dish: Tween
var _paused_camera: Control
var _stove_caption: Label
var _clear_action: Button
var _truck_cleanup: Control
var _recipe_action: Button
var _serve_action: Button
var _order_paper: Control
var _guest_note_control: Control
var customer_label: Label
var customer_mood_icon: Control
var heat_guide: Control
var toast_label: Label
var toast_time: float = 0.0
var _toast_for_held := false
var last_customer: String = ""
var last_model_notice: String = ""
var _result_emitted: bool = false
var _settlement_save_problem := ""
var _exit_emitted := false
var _exit_error: Label
var truck_room: Control
var _saved_mouse_mode: int
var _started: bool = false
var _modal_kind: String = ""
var _pantry_category: String = "all"
var _pantry_search: String = ""
var _pantry_grid: GridContainer
var _last_dish: Dictionary = {}
var _pending_serve_result: Dictionary = {}
var _pending_serve_letter := -1
var _recipe_pages: Array[Dictionary] = []
var _recipe_page_index := 0
var _recipe_turning := false
var _photo: String = ""
var _poster_data: Dictionary = {}
var _poster_canvas
var _recipe_canvas
var _recipe_dish: Dictionary = {}
var _plating_canvas: Control
var _plating_revision: = 0
var _plating_photo_revision: = -1
var _plating_photo_pending := false
var _photo_is_plating: = false
var _recipe_photo: String = ""
var _editing_recipe_id: String = ""
var _recipe_drafts: Dictionary = {}
var _active_recipe_draft_key := ""
var _editor_status: Label
var _title_input: LineEdit
var _author_input: LineEdit
var _notes_input: TextEdit
var _recipe_selected: Dictionary = {}
var _letters: Array = []
const LETTER_PATH := "user://100_restaurant_letters.json"
var _food_by_physics: Dictionary = {}
var storage_display
var _stock: Dictionary = {}
var _stock_bodies: Dictionary = {}
var _recipe_stand
var recipe_guide = RecipeMethod.new()
var _guide_bar: PanelContainer
var _guide_text: Label
var _guide_timer := 0.0
const TruckRecipeBook = preload("res://modules/restaurant/ui/recipe_book.gd")
var _first_orders: Array[Dictionary] = []
var _first_dish_hint := ""
var _hover_caption := ""

func configure(entry_context: Dictionary) -> void :
	assert ( not is_inside_tree(), "Configure before adding the minigame to the scene tree.")
	context = entry_context.duplicate(true)

func _ready() -> void :
	_saved_mouse_mode = Input.mouse_mode
	session_id = "%s-%s" % [Time.get_ticks_usec(), randi()]
	session.setup()
	if bool(context.get("food_truck",false)) and not context.has("npc_profiles"):
		session.customers = preload("res://modules/restaurant/domain/truck_guests.gd").profiles(session.customers, int(context.get("campaign_day", 1)), str(context.get("locale", "zh")) == "en")
	if str(context.get("locale","zh"))=="en":
		for ingredient:Dictionary in session.ingredients:
			ingredient.name=str(ingredient.id).replace("_"," ").capitalize()
		for guest: Dictionary in session.customers:
			for field: String in ["name","quote","today_story","past_story","habit","role","leave_quote","schedule"]:
				if guest.has(field): guest[field] = _word(str(guest[field]))
	if context.get("food_truck", false):
		session.guest_goal = 3
	else:
		session.duration = clampf(float(context.get("shift_seconds", 720.0)), 30.0, 3600.0)
	if context.has("npc_profiles"):
		session.set_customers(context["npc_profiles"])
	if context.get("food_truck",false) and context.get("first_dish",false):
		_first_orders = GuestRequests.first_orders(session.customers, context.get("locale","zh")=="en")
	repository = Repository.new(str(context.get("repository_path", "user://after_hours_kitchen/cookbook.json")))
	achievements = preload("res://modules/restaurant/storage/kitchen_achievements.gd").new(repository.storage_path.get_base_dir()+"/achievements.json")
	session.set_menu_recipes(repository.load_recipes())
	_load_letters()
	poster_store = PosterStore.new(repository.storage_path.get_basename() + "_poster.json")
	_poster_data = poster_store.load_poster()
	if not _poster_data.is_empty():
		session.apply_poster(_poster_data.get("tags", []))
	world = KitchenWorld.new()
	if bool(context.get("food_truck",false)):
		world.backdrop_script = preload("res://modules/restaurant/world/food_truck_backdrop.gd")
		world.backdrop_context = context
		var surface:=CanvasLayer.new()
		surface.name="CounterProjection"
		surface.layer=0
		surface.transform=preload("res://modules/restaurant/ui/worktop_view.gd").VIEW
		add_child(surface)
		surface.add_child(world)
	else:
		add_child(world)
	if context.has("audio_bus"):
		_route_audio(world,str(context.audio_bus))
	if not _poster_data.is_empty():
		world.set_poster(_poster_data)
	world.interaction.connect(_interact)
	world.focus_changed.connect(_focus)
	world.held_changed.connect( func(title: String):
		if is_instance_valid(truck_room):
			truck_room.refresh()
			if is_instance_valid(_season_button): _season_button.visible = not world._held_is_sauce_bottle()
		if is_instance_valid(storage_display):
			storage_display.set_carried_slot(str(world._held.get_meta("id")) if is_instance_valid(world._held) else "")
		if not title.is_empty() and not session.first_dish_pending:
			_notify("手中：" + title + "。松手或点击台面放下。", true)
		elif _toast_for_held:
			# Releasing a grip ends its instruction in either language. A newer
			# message about the meal, heat or stock must survive that release.
			_toast_for_held = false
			toast_time = 0
			toast_label.visible = false
		if is_instance_valid(truck_room):_first_dish_hint=_first_dish_step()
		_sync_footer())
	if world.has_signal("food_entered_pan"):
		world.food_entered_pan.connect(_food_entered)
	if world.has_signal("food_removed_from_pan"):
		world.food_removed_from_pan.connect(_food_removed)
	_build_ui()
	if context.get("food_truck",false):
		truck_room=preload("res://modules/restaurant/ui/truck_interior.gd").new()
		truck_room.kitchen=self
		var room_layer:=CanvasLayer.new()
		room_layer.name="TruckRoomLayer"
		room_layer.layer=-2
		add_child(room_layer)
		room_layer.add_child(truck_room)
		pan_closeup = preload("res://modules/restaurant/ui/pan_closeup.gd").new()
		pan_closeup.game = self
		layer.add_child(pan_closeup)
		layer.move_child(pan_closeup, modal.get_index())
		var spices := _dock_button(pan_closeup, _season_label(), _season_action, 194)
		spices.name = "SeasonFromPan"
		spices.position = Vector2(43,111)
		board_closeup = preload("res://modules/restaurant/ui/board_closeup.gd").new()
		board_closeup.game = self
		layer.add_child(board_closeup)
		layer.move_child(board_closeup,modal.get_index())
		# Keep the same shift paper visible over both cooking cameras.
		# The pause, photo and guest panels must still cover it.
		var note: Control = hud.get_node("ShiftNote")
		note.reparent(layer,false)
		layer.move_child(note,modal.get_index())
		prep = preload("res://modules/restaurant/ui/prep_transfer.gd").new()
		prep.game = self
		prep.english = pan_closeup.english
		add_child(prep)
		prep.install(board_closeup)
		prep.install(pan_closeup)
		var board_btn := _dock_button(hud,"Chop" if pan_closeup.english else "案板切菜",_look_at_board,149,25)
		board_btn.name = "LookAtBoard"
		board_btn.position = Vector2(33,22)
		world._backdrop.hide()
		_order_paper.hide()
		_started = true
		if context.get("counter_service",false):
			# Mount the guest counter directly. reveal() belongs to the free
			# worktop and would enable its HUD, grabs and storage controls.
			world.hide()
			hud.hide()
			note.hide()
			service = preload("res://modules/restaurant/ui/counter_service.gd").new()
			service.game = self
			add_child(service)
			# A camera change can happen between two 50 ms clock updates.
			for camera in [board_closeup,pan_closeup]:
				camera.visibility_changed.connect(_sync_shift_note)
		else:
			truck_room.reveal()
			truck_room.introduce_storage()
		_update_hud()
		_sync_footer()
	else:
		world.set_controls_enabled(false)
		_show_intro()

func _sync_shift_note() -> void:
	if not is_instance_valid(service) or not is_inside_tree() or not is_instance_valid(layer): return
	var note := layer.get_node_or_null("ShiftNote") as Control
	if note and is_instance_valid(board_closeup) and is_instance_valid(pan_closeup):
		note.visible = board_closeup.visible or pan_closeup.visible

func set_truck_storage_view(open:bool, refrigerator := false) -> void:
	# Only the refrigerator door swings into the foreground. The uncovered
	# part of the counter keeps its live tools, food, rack and running water.
	if open and refrigerator:
		truck_room.fridge.reparent(layer,false)
		layer.move_child(truck_room.fridge,modal.get_index())
		for tab in [truck_room.back,truck_room.stock_entry,truck_room.stock_name]:
			tab.reparent(truck_room.fridge,false)
	elif open:
		# Above world and HUD, below the order/pause paper.
		if truck_room.get_parent()!=layer:truck_room.reparent(layer,false);layer.move_child(truck_room,modal.get_index())
	else:
		if truck_room.fridge.get_parent()==layer:
			truck_room.fridge.reparent(truck_room,false)
			for tab in [truck_room.back,truck_room.stock_entry,truck_room.stock_name]:
				tab.reparent(truck_room,false)
		if truck_room.get_parent()==layer:truck_room.reparent(get_node("TruckRoomLayer"),false)
		get_node("TruckRoomLayer").layer=-2
	hud.visible=not open
	world.visible=not open or refrigerator
	world._backdrop.hide()

func _exit_tree() -> void :
	Input.mouse_mode = _saved_mouse_mode

func _process(delta: float) -> void :

	if world.simulation_running:
		session.heat_contact = world.pan.on_stove()
		session.water_ml = world.pan.water_ml
		session.water_heat = world.pan.water_heat
		for item in session.dish:
			var food = _food_by_physics.get(int(item.get("physics_id", 0)))
			if is_instance_valid(food):
				item["off_heat"] = food.get_meta("plated", false) or not world.pan.contains_food(food)
				world.synchronize_body_state(food, item)
		var waiting: Dictionary = session.current_customer
		session.tick(delta)
		if is_instance_valid(service) and not waiting.is_empty() and session.current_customer.is_empty():
			service.expired(waiting)
	if session.phase == "closed" and not _result_emitted:
		_settle()
	_hud_elapsed += delta
	if _hud_elapsed >= 0.05:
		_update_hud()
		_hud_elapsed = 0.0
	if toast_time > 0:
		toast_time = maxf(0.0, toast_time - delta)
	_sync_footer()
	if session.last_notice != last_model_notice:
		last_model_notice = session.last_notice
		if session.phase == "service":
			_notify(last_model_notice)
	var customer_id: String = str(session.current_customer.get("id", ""))
	if customer_id != last_customer and not (is_instance_valid(service) and service.phase=="feedback"):
		last_customer = customer_id
		world.set_customer(session.current_customer)
		if is_instance_valid(truck_room): truck_room.refresh_guest()
	world.set_cooking(session.heating)
	world.set_heat_level(session.heat_level)
	world.set_dish(session.dish, session.ingredients)
	if is_instance_valid(service) and service.phase=="feedback" and not _pending_serve_result.is_empty():
		world.plate_presentation = _pending_serve_result.dish.presentation
	else:
		world.plate_presentation = session.presentation
	_guide_timer -= delta
	if _guide_timer <= 0:
		_guide_timer = 0.15
		_update_recipe_guide()

func _unhandled_input(event: InputEvent) -> void :
	if is_instance_valid(service):
		if not modal.visible and event is InputEventKey and event.pressed and not event.echo and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
			if event.keycode==KEY_J and service.phase=="ready":
				_show_cookbook()
				get_viewport().set_input_as_handled()
			elif event.keycode==KEY_SPACE and service.phase=="pan" and pan_closeup.cancel_turner():
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		if is_instance_valid(board_closeup) and board_closeup.visible and not modal.visible:
			if event.keycode==KEY_V: prep.switch_view()
			elif event.keycode==KEY_ESCAPE and not context.get("host_handles_escape",false): release_pointer_gesture()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(pan_closeup) and pan_closeup.visible:
			if event.keycode in [KEY_ESCAPE, KEY_V] and not (event.keycode == KEY_ESCAPE and context.get("host_handles_escape",false)):
				pan_closeup.leave()
			get_viewport().set_input_as_handled()
			return
		if not modal.visible and event.keycode == KEY_V and is_instance_valid(pan_closeup):
			_look_in_pan()
			get_viewport().set_input_as_handled()
			return
		if modal.visible and _modal_kind == "recipe" and event.keycode in [KEY_LEFT, KEY_RIGHT]:
			_turn_recipe(-1 if event.keycode == KEY_LEFT else 1)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
			# An embedded kitchen also sees the host's key through its viewport.
			if context.get("host_handles_escape", false): return
			if not release_pointer_gesture():
				if modal.visible and _modal_kind != "intro" and _modal_kind != "result":
					_close_modal()
				elif not modal.visible:
					_show_pause()
			get_viewport().set_input_as_handled()
			return
		if not modal.visible:
			match event.keycode:
				KEY_TAB: _show_pantry()
				KEY_J: _show_cookbook()
				KEY_F1: _show_help()
				KEY_P: _show_poster()

func release_pointer_gesture(keep_placement := false) -> bool:
	if modal.visible:
		if _modal_kind == "plating" and is_instance_valid(_plating_canvas) and (_plating_canvas.dragging or _plating_canvas.drawing):
			_plating_canvas.stop_gesture()
			return true
		return false
	if is_instance_valid(board_closeup) and board_closeup.visible:
		if keep_placement or board_closeup._armed: board_closeup.stop_gesture()
		elif not prep.cancel(): board_closeup.leave()
		return true
	if is_instance_valid(pan_closeup) and pan_closeup.visible:
		if keep_placement: pan_closeup.stop_gesture()
		elif prep.cancel(): pan_closeup.stop_gesture()
		else: pan_closeup.leave()
		return true
	if is_instance_valid(_truck_cleanup) and _truck_cleanup.cancel(): return true
	if is_instance_valid(truck_room) and is_instance_valid(truck_room.pending_slot):
		truck_room.pending_slot = null
		return true
	if is_instance_valid(_stove_knob) and _stove_knob.finish_turn():
		return true
	return world.release_pointer_gesture(keep_placement)

func _build_ui() -> void :
	layer = CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	var theme: = Theme.new()
	theme.default_font = PaperInk.font()
	theme.default_font_size = 18
	# Native tooltips otherwise inherit dark ink over Godot's dark popup panel.
	# Keep the same warm paper and readable ink as the kitchen's other notes.
	var tooltip_paper := StyleBoxFlat.new()
	tooltip_paper.bg_color = Color("f3e3c2")
	tooltip_paper.border_color = Color("b99a71")
	tooltip_paper.set_border_width_all(1)
	tooltip_paper.set_content_margin_all(10)
	tooltip_paper.shadow_color = Color(0.16,0.12,0.09,0.2)
	tooltip_paper.shadow_size = 3
	theme.set_stylebox("panel", "TooltipPanel", tooltip_paper)
	theme.set_color("font_color", "TooltipLabel", Color("44392c"))
	theme.set_font_size("font_size", "TooltipLabel", 16)
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", DARK)
	theme.set_color("font_pressed_color", "Button", DARK)
	theme.set_color("font_disabled_color", "Button", MUTED)
	var sample := Button.new()
	PaperAction.style(sample, true)
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		theme.set_stylebox(state, "Button", sample.get_theme_stylebox(state))
	sample.free()
	for field in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", field, _style(Color("f8e7c9")))
		theme.set_stylebox("focus", field, UI.ink_focus())
		theme.set_color("font_color", field, CREAM)
		theme.set_color("font_placeholder_color", field, MUTED)
	hud.theme = theme
	instruction_bar = Panel.new()
	instruction_bar.name = "DedicatedInstructionBar"
	instruction_bar.position = Vector2(176, 901)
	instruction_bar.size = Vector2(1248, 43)
	instruction_bar.add_theme_stylebox_override("panel",UI.Fittings.stock("ticket",Color("f8e5ba"),Vector2(26,6)))
	instruction_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	instruction_bar.hide()
	hud.add_child(instruction_bar)
	# The truck has its own painted shelves and return slots. Constructing
	# the hidden legacy cabinet also decodes all of its unused ingredients.
	if not context.get("food_truck", false):
		storage_display = load("res://modules/restaurant/ui/storage_display.gd").new()
		hud.add_child(storage_display)
		storage_display.setup(session.active_ingredients())
		storage_display.ingredient_chosen.connect(_take_ingredient)
		storage_display.browse_requested.connect(_show_pantry)
	world.storage_return_handler = _return_to_storage
	clock_label = _label(hud, "准备营业", Vector2(366, 36), 20, Color("fff0b8"))
	var settings: = _dock_button(hud, "暂停 / 帮助", _show_pause, 130)
	settings.position = Vector2(203, 22) if context.get("food_truck", false) else Vector2(1440, 28)
	if context.get("food_truck", false):
		var shift_note:=PanelContainer.new()
		shift_note.name="ShiftNote"
		shift_note.mouse_filter=Control.MOUSE_FILTER_IGNORE
		shift_note.position=Vector2(maxf(366,settings.position.x+settings.custom_minimum_size.x+20),22)
		shift_note.add_theme_stylebox_override("panel",UI.Fittings.stock("paper",Color("fff1da"),Vector2(15,5)))
		hud.add_child(shift_note)
		var figures:=HBoxContainer.new()
		figures.mouse_filter=Control.MOUSE_FILTER_IGNORE
		figures.add_theme_constant_override("separation",24)
		shift_note.add_child(figures)
		clock_label.reparent(figures,false)
		clock_label.add_theme_font_size_override("font_size",23)
		clock_label.add_theme_color_override("font_color", DARK)
		settings.add_theme_color_override("font_color", DARK)
	_recipe_stand = preload("res://modules/restaurant/ui/recipe_stand.gd").new()
	_recipe_stand.locale = str(context.get("locale","zh"))
	_recipe_stand.defer_preview = bool(context.get("food_truck", false))
	_recipe_stand.hide()
	hud.add_child(_recipe_stand)
	if not _recipe_stand.defer_preview:
		_refresh_recipe_stand()
	if context.get("food_truck", false):
		_clear_action = _dock_button(hud, "按住清空台面", Callable(), 220)
		_truck_cleanup = preload("res://modules/restaurant/ui/truck_cleanup.gd").new()
		_clear_action.add_child(_truck_cleanup)
		_truck_cleanup.setup(self, _clear_action)
		world.counter_drop_handler = _truck_cleanup.try_drop
	else:
		_clear_action = _dock_button(hud, "丢弃 / 清理台面", func():
			if world._pending_drop: return
			if is_instance_valid(world._held): world.discard_held()
			else: _interact("trash"), 208)
	_clear_action.position = Vector2(minf(1352, 1572.0 - _clear_action.custom_minimum_size.x), 841 if context.get("food_truck", false) else 832)
	if context.get("food_truck", false):
		_order_paper = make_truck_note(hud, Rect2(1300, 20, 211, 237), 5)
	else:
		_order_paper = preload("res://modules/restaurant/ui/customer_order_paper.gd").new()
		_order_paper.position = Vector2(1068,130)
		_order_paper.size = Vector2(237,317)
		hud.add_child(_order_paper)
		_order_paper.opened.connect(_show_order_paper)
	customer_label = _order_paper.body
	customer_mood_icon = _order_paper.mood
	if context.get("food_truck", false):
		_stove_knob = preload("res://modules/restaurant/ui/stove_knob.gd").new()
		var painting = preload("res://modules/restaurant/ui/truck_interior.gd")
		var dial_center: Vector2 = painting.BURNER_RECT.position + painting.BURNER_RECT.size * painting.BURNER_DIAL_UV
		_stove_knob.scale = painting.BURNER_RECT.size * painting.BURNER_DIAL_RADII_UV / _stove_knob.FACE_RADIUS
		var projection:Transform2D=world.get_canvas_transform()
		dial_center=projection*dial_center
		_stove_knob.scale*=projection.get_scale()
		_stove_knob.position = dial_center - _stove_knob.CENTER * _stove_knob.scale
		_stove_knob.size = Vector2(114, 92)
		_stove_knob.english = context.get("locale", "zh") == "en"
		_stove_knob.heat_selected.connect(_change_heat)
		hud.add_child(_stove_knob)
		_stove_caption = UI.label(hud, "", Rect2(1124,841,214,44), 26, DARK)
		_stove_caption.name = "StoveSetting"
		_stove_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_stove_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stove_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stove_caption.add_theme_stylebox_override("normal", UI.label_stock(Color("f5e8ce"), Vector2(9, 4)))
		_pan_view_button = _dock_button(hud, "Pan view" if _stove_knob.english else "看锅里", _look_in_pan, 142, 25)
		_pan_view_button.name = "LookInPan"
		_pan_view_button.position = Vector2(1112 - _pan_view_button.custom_minimum_size.x,841)
		_season_button = _dock_button(hud, _season_label(), _season_action, 142, 25)
		_season_button.name = "SeasonPan"
		_season_button.position = Vector2(_pan_view_button.position.x - 12 - _season_button.custom_minimum_size.x,841)
	else:
		var fire_row: = HBoxContainer.new()
		fire_row.name = "StoveHeatControls"
		fire_row.position = Vector2(718, 750)
		fire_row.add_theme_constant_override("separation", 8)
		hud.add_child(fire_row)
		var fire_group: = ButtonGroup.new()
		for option in [["low", "小火"], ["medium", "中火"], ["high", "大火"], ["off", "关火"]]:
			var fire_button: = _dock_button(fire_row, option[1], func(): _change_heat(option[0]), 48)
			fire_button.toggle_mode = true
			fire_button.button_group = fire_group
			_fire_buttons[option[0]] = fire_button
		heat_guide = preload("res://modules/restaurant/ui/heat_guide.gd").new()
		heat_guide.locale = str(context.get("locale","zh"))
		heat_guide.position = Vector2(520, 803)
		heat_guide.size = Vector2(715, 90)
		hud.add_child(heat_guide)
	var dock: = HBoxContainer.new()
	dock.name = "KitchenActionDock"
	dock.position = Vector2(48, 841 if context.get("food_truck",false) else 853)
	dock.add_theme_constant_override("separation", 12)
	hud.add_child(dock)
	_dock_button(dock, "食材柜", _show_pantry, 141)
	_recipe_action = _dock_button(dock, "菜谱", _show_cookbook, 107)
	_serve_action = _dock_button(dock, "出餐", func():
		if session.first_dish_pending: _interact("plate")
		else: _interact("serve"), 90)
	_dock_button(dock, "手记", _show_notes, 115)
	hint_label = _label(hud, "", Vector2(204, 901), 17, DARK)
	toast_label = _label(hud, "", Vector2(204, 901), 17, Color("784b34"))
	for caption in [hint_label,toast_label]:
		caption.size=Vector2(1192,43)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		UI.contain_caption(caption)
		if context.get("food_truck",false):
			caption.add_theme_font_size_override("font_size",31)
			caption.position.y=786
			instruction_bar.position.y=caption.position.y
			caption.size.y=53
			instruction_bar.size.y=53
			# Keep the flame dial clear even with a full-width English hint.
			caption.position.x=42
			caption.size.x=1100
	_build_recipe_guide()
	# Flood water crosses the whole screen, including shelves and HUD. Modals
	# added afterwards remain legible above it, and input still reaches controls.
	world.flood_art.reparent(hud)
	world.flood_art.z_index = 0
	modal = Control.new()
	modal.theme = theme
	# Reserve a high layer for paper dialogs: shelf captions use positive Z so
	# they stay legible over shelf art, but must never cross an open recipe page.
	modal.z_index = 100
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(modal)
	var shade: = ColorRect.new()
	shade.color = Color(0.12, 0.09, 0.06, 0.40)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	modal_panel = PanelContainer.new()
	modal_panel.add_theme_stylebox_override("panel", PaperPanel.new())
	modal.add_child(modal_panel)
	modal_body = VBoxContainer.new()
	modal_body.add_theme_constant_override("separation", 14)
	modal_panel.add_child(modal_body)
	modal.visible = false

func _style(color: Color, _radius: int = 0, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(0)
	style.set_content_margin_all(18)
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	return style

func _panel_at(parent: Control, rect: Rect2) -> Panel:
	var panel: = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(Color("f4dfba"), 0))
	parent.add_child(panel)
	return panel

func _label(parent: Node, text: String, pos: Vector2 = Vector2.ZERO, font_size: int = 18, color: Color = CREAM) -> Label:
	var label: = Label.new()
	label.text = _word(text)
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _text(text: String, font_size: int = 18, color: Color = MUTED) -> Label:
	var label: = _label(modal_body, text, Vector2.ZERO, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

# Reading pages share a hierarchy: spaced sections, then hanging bullet rows.
# A separate marker keeps wrapped lines aligned with the text, not the bullet.
func _reading_section(parent: Node, title: String, font_size: int = 21) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_bottom", 8)
	parent.add_child(margin)
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	margin.add_child(section)
	if not title.is_empty():
		var heading := _label(section, title, Vector2.ZERO, font_size, ACCENT)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return section

func _reading_line(parent: Node, text: String, font_size: int = 18, color: Color = MUTED) -> Label:
	var words := _label(parent, text, Vector2.ZERO, font_size, color)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_constant_override("line_spacing", 4)
	return words

func _reading_bullets(parent: Node, items: Array, font_size: int = 18) -> void:
	for item in items:
		if str(item).strip_edges().is_empty(): continue
		var row := _row(parent)
		row.add_theme_constant_override("separation", 8)
		var marker := _label(row, "•", Vector2.ZERO, font_size, CREAM)
		marker.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		marker.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		marker.custom_minimum_size.x = 14
		_reading_line(row, str(item), font_size)

func _reading_scroll(height: float = 560) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "ReadingScroll"
	scroll.custom_minimum_size.y = height
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_body.add_child(scroll)
	var content := VBoxContainer.new()
	content.name = "ReadingSections"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 20)
	scroll.add_child(content)
	return content

func _button(parent: Node, text: String, callback: Callable, min_width: float = 0) -> Button:
	var button = PaperAction.new()
	button.symbol = ""
	button.text = _word(text)
	button.custom_minimum_size = Vector2(min_width, 48)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if callback.is_valid():button.pressed.connect(callback)
	parent.add_child(button)
	preload("res://scripts/ui/navigation_mark.gd").caption(button,button.text)
	return button

func _paper_action(parent: Node, title: String, callback: Callable, symbol: String = "book", width: float = 210) -> Button:
	var button := PaperAction.new()
	button.text = _word(title)
	button.symbol = "" if symbol == "arrow" else symbol
	button.custom_minimum_size = Vector2(width, 58)
	button.pressed.connect(func(): world.audio.play_effect("paper"); callback.call())
	parent.add_child(button)
	preload("res://scripts/ui/navigation_mark.gd").caption(button,button.text)
	return button

func _paper_modal() -> void:
	modal_panel.add_theme_stylebox_override("panel", PaperPanel.new())
	modal_panel.position.y = 40

func _row(parent: Node) -> HBoxContainer:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row

func _open_modal(kind: String, title: String, width: float = 800, translate_title := true) -> void :
	# A pause is a slip on top of the current shot. Keep the camera, food
	# projections and water in place while the simulation is suspended.
	if kind == "pause" and is_instance_valid(service):
		if not is_instance_valid(_paused_camera):
			for camera in [board_closeup,pan_closeup]:
				if not camera.visible: continue
				camera.stop_gesture()
				if camera == board_closeup: board_closeup.hint.hide()
				_paused_camera = camera
				camera.process_mode = Node.PROCESS_MODE_DISABLED
				break
	else:
		_release_paused_camera()
		if is_instance_valid(board_closeup) and board_closeup.visible: board_closeup.leave()
		if is_instance_valid(pan_closeup) and pan_closeup.visible: pan_closeup.leave(true)
	if is_instance_valid(_truck_cleanup): _truck_cleanup.cancel()
	_clear_guest_conversation()
	var old_counter := modal.get_node_or_null("PlatingCounter")
	if old_counter:
		modal.remove_child(old_counter)
		old_counter.queue_free()
	_stash_recipe_draft()
	if is_instance_valid(_plating_canvas): _plating_canvas.stop_gesture()
	modal_panel.theme = null
	modal_panel.add_theme_stylebox_override("panel", PaperPanel.new())
	modal_body.add_theme_constant_override("separation", 14)
	for child in modal_body.get_children():
		modal_body.remove_child(child)
		child.queue_free()
	if kind != "recipe": _recipe_turning = false
	var arriving := kind in ["plating","dish_showcase"] and kind != _modal_kind
	_modal_kind = kind
	modal.visible = true
	if _cut_to_dish: _cut_to_dish.kill()
	modal.modulate.a = 1.0
	modal_body.modulate.a = 1.0
	if is_instance_valid(truck_room) and arriving:
		# Fade the new shot in without moving the food, controls or cursor.
		# Reopening a tab within the plate never replays the transition.
		modal_body.modulate.a = .08
		_cut_to_dish = create_tween().set_trans(Tween.TRANS_SINE)
		_cut_to_dish.tween_property(modal_body,"modulate:a",1.0,.16)
	if is_instance_valid(_guide_bar): _guide_bar.visible = false
	modal_panel.clip_contents = kind == "result"
	modal_panel.position = Vector2((1600.0 - width) / 2.0, 80)
	modal_panel.size = Vector2(width, 0)
	world.set_controls_enabled(false, kind == "pantry" and is_instance_valid(truck_room))
	var title_row: = _row(modal_body)
	var heading := Label.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.tooltip_text = _word(title) if translate_title else title
	heading.add_theme_font_size_override("font_size", 30)
	heading.text = _word(title) if translate_title else title
	title_row.add_child(heading)
	# In the truck the top-right paper tab already resumes the paused order.
	var host_close:bool = kind == "pause" and is_instance_valid(service) and context.get("host_handles_escape",false) == true
	if kind not in ["intro", "result", "dish_showcase"] and not host_close:
		if kind in ["recipe", "cookbook", "recipe_editor", "poster", "order_paper"]: _paper_action(title_row, "合上手记", _close_modal, "arrow", 175)
		else:
			var close:=_button(title_row,"×",_close_modal,52)
			close.accessibility_name=_word("关闭  ×")
			close.alignment=HORIZONTAL_ALIGNMENT_CENTER
			close.add_theme_font_size_override("font_size",30)
			for state:String in ["normal","hover","pressed","hover_pressed"]:
				close.add_theme_stylebox_override(state,StyleBoxEmpty.new())

func _release_paused_camera() -> bool:
	if not is_instance_valid(_paused_camera): return false
	if _paused_camera == board_closeup: board_closeup.hint.show()
	_paused_camera.process_mode = Node.PROCESS_MODE_INHERIT
	_paused_camera = null
	return true

func _close_modal() -> void :
	if _modal_kind == "pantry" and not _before_seasoning.is_empty():
		_pantry_category = _before_seasoning.category
		_pantry_search = _before_seasoning.search
		_before_seasoning.clear()
	var resume_board := _board_stock and _modal_kind=="pantry"
	if resume_board:
		_board_stock = false
		_pantry_category = _previous_stock.category
		_pantry_search = _previous_stock.search
	var return_to_note := _guest_note_control if _modal_kind == "guest_talk" else null
	_guest_note_control = null
	_clear_guest_conversation()
	if _modal_kind == "recipe": _recipe_turning = false
	if _modal_kind == "dish_showcase":
		_show_serve_feedback()
		return
	_stash_recipe_draft()
	if is_instance_valid(service) and service.phase=="plate" and _modal_kind in ["cookbook","recipe_editor","recipe"]:
		_show_plating()
		return
	if is_instance_valid(_plating_canvas): _plating_canvas.stop_gesture()
	if (session.phase == "closed" or session.all_guests_served()) and _modal_kind != "intro":
		_settle()
		return
	modal.visible = false
	_modal_kind = ""
	if is_instance_valid(service):
		if _release_paused_camera():
			world.set_controls_enabled(false,true)
		else:
			service.resume()
		return
	var in_truck_room := is_instance_valid(truck_room) and truck_room.visible
	var browsing:bool = in_truck_room and (truck_room.station!="room" or truck_room.moving)
	world.set_controls_enabled(not browsing, browsing)
	if in_truck_room:
		if resume_board and not is_instance_valid(world._held): board_closeup.enter()
		else: truck_room.introduce_storage()
	_update_recipe_guide()
	if is_instance_valid(return_to_note) and return_to_note.is_visible_in_tree() and return_to_note.focus_mode != Control.FOCUS_NONE:
		return_to_note.grab_focus()

# Use the registered speaker and ink locations on the actual conversation leaf.
func _spoken_leaf(parent: Control, speaker: String, line: String, width: float) -> Control:
	var leaf := Control.new()
	leaf.name = "KitchenConversation"
	var fit := width / Talk.PAPER_RECT.size.x
	leaf.custom_minimum_size = Talk.PAPER_RECT.size * fit
	parent.add_child(leaf)
	var face := Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.scale = Vector2.ONE * fit
	leaf.add_child(face)
	var paper := Talk.paper_art(face)
	paper.position = Vector2.ZERO
	var caption := UI.label(face, speaker, Rect2(0,0,184,40), 22, Talk.WORDS)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.position = Talk.paper_point(paper.get_rect(), Talk.SPEAKER_CENTER) - caption.size * .5
	var words := RichTextLabel.new()
	words.name = "SpokenLine"
	words.text = line
	UI.place(words, face, Rect2(Talk.paper_point(paper.get_rect(), Vector2(245,205)), Vector2(848,119)))
	Talk.Handwriting.apply(words, caption, speaker, line)
	return face

func _ask_guest() -> void:
	var reply: String = session.talk()
	if session.current_customer.is_empty():
		_notify(reply)
		return
	# A quick conversation may finish before the arrival notice times out.
	# Once the guest has answered, the window note takes its place.
	toast_time = 0.0
	last_model_notice = session.last_notice
	_update_hud()
	_sync_footer()
	var npc: Dictionary = session.current_customer
	var conversation := _open_guest_dialogue("guest_talk", str(npc.id), str(npc.name), str(npc.last_chat))
	conversation.advanced.connect(conversation.finish)

func _open_guest_dialogue(kind: String, guest_id: String, speaker: String, line: String, choices: Array = []) -> Talk:
	_open_modal(kind, "", 1030)
	modal_panel.hide()
	var conversation := Talk.new()
	conversation.name = "GuestConversation"
	conversation.locale = str(context.get("locale", "zh"))
	if is_instance_valid(truck_room):
		var guest:TextureRect = truck_room.window_guest
		conversation.ambient_light = preload("res://scripts/rebuild/room_light.gd").dialogue_tint(guest,"food_truck")
		if guest.visible and truck_room.window_guest_id == guest_id:
			conversation.track_scene_actors(null,guest)
	conversation.authored_text_enabled = true
	UI.place(conversation, modal, Rect2(0, 24, 1600, 900))
	conversation.configure(_word(speaker), _word(line), choices, "courier_source.jpg", preload("res://modules/restaurant/domain/truck_guests.gd").portrait(guest_id))
	conversation.closed.connect(_close_modal)
	conversation.cue.connect(func(_kind: String): world.audio.play_effect("paper", .45))
	return conversation

func _clear_guest_conversation() -> void:
	var conversation := modal.get_node_or_null("GuestConversation")
	if conversation:
		modal.remove_child(conversation)
		conversation.queue_free()
	modal_panel.show()

func _show_intro() -> void:
	_open_modal("intro", "", 1030)
	modal_body.get_child(0).hide()
	modal_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	modal_panel.position.y = 606
	var speaker := "Xianyu" if context.get("locale", "zh") == "en" else "咸鱼"
	var line := _word("从食材架上挑一根胡萝卜，拿到砧板上。")
	if not str(context.get("procurement_note", "")).is_empty():
		line += " " + str(context.procurement_note)
	var face := _spoken_leaf(modal_body, speaker, line, 1030)
	var arrow := UI.ink_action(face, "", Rect2(Talk.paper_point(Rect2(Vector2.ZERO, Talk.PAPER_RECT.size), Talk.CONTINUE_CENTER) - Vector2(40,22), Vector2(80,44)), _practise)
	arrow.accessibility_name = _word("先在厨房练习")
	var dismiss := UI.ink_action(face, "×", Rect2(Talk.paper_point(Rect2(Vector2.ZERO, Talk.PAPER_RECT.size), Talk.CLOSE_CENTER) - Vector2(19,19), Vector2(38,38)), _request_exit)
	dismiss.accessibility_name = _word("收起围裙")
	var row := _row(face)
	row.position = Vector2(89,166)
	_button(row, "先在厨房练习", _practise)
	_button(row, "开始今天的营业", _start_shift)
	_button(row, "收起围裙", _request_exit)

func _practise() -> void:
	_started = true
	_close_modal()

func _choose_first_order() -> void:
	if session.phase != "prep" or _first_orders.is_empty() or modal.visible:
		return
	world.audio.play_effect("paper",.55)
	_open_modal("first_dish", "第一道菜", 805)
	_paper_modal()
	_text("挑一份想做的，慢慢来。",24)
	for order: Dictionary in _first_orders:
		var hot: bool = order.brief_kind == "comfort"
		var title := "热汤或热菜" if hot else "清爽的一盘"
		var button := _button(modal_body, "%s · %s" % [order.name, _word(title)], _start_shift.bind(order), 560)
		button.name = "FirstWarmOrder" if hot else "FirstFreshOrder"
		_text(str(order.quote),22)
		_text("例如胡萝卜和蘑菇。" if hot else "例如甜椒和西葫芦。",20)
	_button(modal_body, "回厨房", _close_modal, 156)

func _start_shift(first_guest: Dictionary = {}) -> void :
	_started = true
	session.start_shift(first_guest)
	_close_modal()
	if is_instance_valid(truck_room):
		truck_room.refresh()
	if first_guest.is_empty():
		last_model_notice = session.last_notice
		_notify("来客了。")
	else:
		toast_time = 0.0
		last_model_notice = session.last_notice
		if is_instance_valid(truck_room):truck_room.fridge_entry.nudge()
		_update_hud()
		_sync_footer()

func _show_pause() -> void :
	var taking_orders := is_instance_valid(service)
	_open_modal("pause", "歇一会儿", 396 if taking_orders else 640)
	_paper_modal()
	if taking_orders:
		# Leave the guest, basket and stock visible beneath the pause sheet.
		modal_panel.position = Vector2(1172, 184)
		_text(_service_caption(), 24, DARK).name = "PausedOrder"
	else:
		modal_panel.position.y = 125
		_text("火和时钟都停在这里，回来接着做。", 20)
	var resume := _button(modal_body, "继续操作", _close_modal)
	if taking_orders:
		resume.name = "ResumeOrder"
		resume.grab_focus.call_deferred()
	if session.phase == "prep":
		_button(modal_body, "准备好了，开始营业", _start_shift)
	if not is_instance_valid(service): _button(modal_body, "操作说明", _show_help)
	var sound := _button(modal_body, "声音：关" if world.audio.muted else "声音：开", func(): world.audio.muted = not world.audio.muted; _show_pause())
	sound.accessibility_description = _word("厨房里的声音")
	_button(modal_body, "提前收班" if session.phase == "service" else "收起围裙", _settle if session.phase == "service" else _request_exit).name = "EndShift"

func _show_notes() -> void:
	_open_modal("notes", "厨房手记", 620)
	_paper_modal()
	modal_panel.position.y = 170
	_paper_action(modal_body, "翻看菜谱", _show_cookbook, "book")
	_button(modal_body, "画张海报", _show_poster)
	_button(modal_body, "客人的留言", _show_letters)
	if achievements.has_charred_truck():
		var earned:=_text("已解锁：碳烤餐车",20,Color("80533b"))
		earned.name="CharredTruckNotebookRecord"
	for key in ["flooded_kitchen","charred_kitchen"]:
		if achievements.earned(key):
			_text("已解锁："+str(achievements.TITLES[key]),20,Color("80533b")).name=key+"Record"
	if achievements.pending:
		_button(modal_body,"重试保存餐车成就",func():
			if _persist_achievements():_show_notes())

func _show_help() -> void :
	_open_modal("help", "从一颗番茄开始", 940)
	_paper_modal()
	_text("卡在哪一步，就翻到哪一步。", 17)
	var content := _reading_scroll()
	var stock := _reading_section(content, "01  取材")
	_reading_bullets(stock, [
		"%d 种材料收在冰箱和奇物架里。拖动冰箱侧面的把手或滚动查看，按 TAB 可搜索。" % session.active_ingredients().size(),
		"点击拿取，再点击放下；台面上的食材也可以拖拽。",
		"每件取出后原位留空。未加工原料和调料瓶可拖回原位，瓶内余量保留。"])
	var cutting := _reading_section(content, "02  切配与入锅")
	_reading_bullets(cutting, [
		"把食材放在固定的右侧菜板上。按住刀柄，沿箭头让刀刃标记从食材一侧划到另一侧；落刀位置决定薄片厚度，提刀返回不会切。",
		"拿刀时按 R 转刀 90°，滚轮微调角度，对准切片横向划切成块。",
		"松手放刀。每片都能单独拿起，也可以用锅铲慢慢推入锅中。"])
	var heat := _reading_section(content, "03  掌握火候")
	_reading_bullets(heat, [
		"在灶台选火力，观察变色、焦边与沸腾；每块食材独立受热。",
		"拿起铲子推拌。调料瓶口对准锅，按住出料，松开停止。",
		"把铲子伸到煎蛋底下。想翻面，手腕往上一挑。想装盘，就慢慢端过去，到了盘子上方再松手。",
		"锅里的东西会占空间，太满就会洒出来。空手按 R，可以把锅慢慢扶正、放回灶台。"])
	var craft := _reading_section(content, "04  留下你的招牌")
	_reading_bullets(craft, [
		"单击盘子打开摆盘，可移动、旋转食物或淋酱；拖锅时按住右键也能倾倒。",
		"拍下成品，在菜谱纸上画画、贴照片、写做法，然后保存。",
		"保存后点“分享这一页”，朋友可以用浏览器阅读，也能导回游戏。"])
	var clean := _reading_section(content, "05  下一锅之前")
	_reading_bullets(clean, [
		"关火并装盘后，拖起水槽旁的抹布，在水流下打湿，再拖过空锅擦掉残留。",
		"脏抹布可以冲洗；未清洁的锅会把上一道菜的味道带进下一道菜。",
		"海绵用来擦台面溢出的水和调料。"])
	_button(modal_body, "知道了，回厨房", _close_modal)

func make_truck_note(parent: Control, bounds: Rect2, visible_lines: int) -> Control:
	var note := preload("res://modules/restaurant/ui/customer_order_paper.gd").new()
	note.on_window = true
	note.english = context.get("locale", "zh") == "en"
	note.page_lines = visible_lines
	note.position = bounds.position
	note.size = bounds.size
	parent.add_child(note)
	note.opened.connect(_choose_first_order)
	note.page_turned.connect(func(): world.audio.play_effect("paper", .45))
	note.ask_guest.connect(func():
		_interact("talk")
		if _modal_kind == "guest_talk":
			_guest_note_control = note)
	return note

func _focus(title: String, hint: String) -> void :
	_hover_caption = _word(title) if not title.is_empty() else ""
	if title == "平底锅" and is_instance_valid(pan_closeup) and world.pan.on_stove() and not world.plated:
		_hover_caption = "Look in the pan" if pan_closeup.english else "看看锅里"
	hint_label.accessibility_description = _word(hint) if not hint.is_empty() else ""

func _sync_footer() -> void:
	if is_instance_valid(service): return
	if not is_instance_valid(_guide_bar) or not is_instance_valid(modal): return
	var available := not modal.visible
	hint_label.text = _hover_caption if _first_dish_hint.is_empty() else _first_dish_hint
	if is_instance_valid(pan_closeup) and world._focus=="cook" and not session.heating and not world.plated and not world.lid.covered and not is_instance_valid(world._held) and world.pan.on_stove() and world.pan.contains(world.to_local(world.hand_pointer())):
		hint_label.text = "Click to look inside. Drag the handle to move." if pan_closeup.english else "点锅里看火候，握住锅柄移动。"
	toast_label.visible = available and toast_time > 0 and not toast_label.text.is_empty()
	_guide_bar.visible = available and not toast_label.visible and recipe_guide.active and session.phase != "closed"
	hint_label.visible = available and not toast_label.visible and not _guide_bar.visible and not hint_label.text.is_empty()
	instruction_bar.visible = toast_label.visible or hint_label.visible
	if instruction_bar.visible:
		var active:=toast_label if toast_label.visible else hint_label
		if active.text!=footer_caption:
			footer_caption=active.text
			var width:=active.get_theme_font("font").get_string_size(footer_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,active.get_theme_font_size("font_size")).x
			instruction_bar.size.x=clampf(ceilf(width)+48,108,active.size.x+36)
			instruction_bar.position.x=active.position.x+(active.size.x-instruction_bar.size.x)*.5

func _notify(message: String, while_held := false) -> void :
	if is_instance_valid(toast_label):
		var truck := is_instance_valid(truck_room)
		if truck and (message.begins_with("加入了") or message.begins_with("手中：") or message.begins_with("水龙头已") or message in ["点台面放下。","已关火"]):
			_next_step()
			return
		var line := _word(message)
		if truck and toast_time>0.0 and toast_label.text==line:return
		_toast_for_held=while_held
		toast_label.text = line
		toast_time = 1.55 if truck else 4.2
		_sync_footer()

func _look_at_board() -> void:
	if not is_instance_valid(board_closeup) or modal.visible or board_closeup.visible or pan_closeup.visible: return
	if not world.controls_enabled or truck_room.moving or truck_room.station!="room": return
	if is_instance_valid(world._held) and not world._held.get_meta("is_container",false) and not world._held.get_meta("dispensed",false) and not world._dragging and not world._pending_drop and world._drag_group.is_empty():
		prep.place_held()
	if world._knife_held or is_instance_valid(world._held) or world.has_active_utensil() or world.pan.active or world.lid.active or world.plate.active or world.pan.faucet_dragging:
		_notify("Put down what you’re holding first." if pan_closeup.english else "先放下手里的东西。",true)
		return
	board_closeup.enter()

func _look_in_pan() -> void:
	if modal.visible or not is_instance_valid(pan_closeup) or pan_closeup.visible: return
	var en: bool = context.get("locale","zh") == "en"
	if world.plated:
		_notify("Return the dish to the pan first." if en else "先点餐盘，把菜放回锅里。")
	elif not world.pan.on_stove():
		_notify("Set the pan on the burner first." if en else "握住锅柄，把锅放回炉架。")
	elif world._held_is_sauce_bottle():
		_notify("Tap Put back first." if en else "先点「放回去」收好调料。", true)
	elif is_instance_valid(world._held) or world._knife_held or world.has_active_utensil():
		_notify("Put down what you’re holding first." if en else "先放下手里的东西。", true)
	else:
		pan_closeup.enter()

func _season_label() -> String:
	return "Oil & salt" if context.get("locale","zh") == "en" else "油盐调料"

func _season_action(for_plate := false) -> void:
	if is_instance_valid(service):
		service.season(for_plate)
		return
	if modal.visible: return
	var en: bool = context.get("locale","zh") == "en"
	if is_instance_valid(world._held) or world._knife_held or world.has_active_utensil():
		_notify("Free your hand first." if en else "先放下手里的东西。", true)
		return
	if world.plated and not for_plate:
		_notify("Season on the plate or return it to the pan." if en else "点餐盘淋酱，或回锅再调味。")
		return
	if not world.lid.parked:
		_notify("Put the lid on its stand first." if en else "先把锅盖放回架子上。")
		return
	# Reuse the pantry. The shelf, the refrigerator and this shortcut all
	# hand out the same container, including any remaining contents.
	_before_seasoning = {"category":_pantry_category,"search":_pantry_search}
	_pantry_category = "seasoning"
	_pantry_search = ""
	_show_pantry()

func _interact(action: String, payload: String = "") -> void :
	if is_instance_valid(service) and action not in ["notice","truck_charred"]: return
	if modal.visible:
		return
	match action:
		"pantry", "ingredient": _show_pantry()
		"inspect_pan": _look_in_pan()
		"cook":
			if is_instance_valid(pan_closeup) and not world.plated:
				_look_in_pan()
				return
			if world.plated:
				if float(session.presentation.get("broth_ml", 0.0)) > world.pan_free_ml() + 0.001:
					_notify("锅里空间不够，先倒出一些汤再让料理回锅。")
					return
				_return_broth_to_pan()
				world.return_to_pan()
				_notify("菜已回锅。落稳后，转动炉灶旋钮开小火。" if is_instance_valid(truck_room) else "料理已回锅。食材落稳后，再点灶台开火。")
			else:
				session.set_heating( not session.heating)
				_notify(session.last_notice)
		"chop":
			if is_instance_valid(board_closeup): _look_at_board()
			else: _notify("食材放在菜板上，按住刀柄顺箭头压切；按 R 转刀横切成块。")
		"plate":
			session.set_heating(false)
			_show_plating()
		"serve": _serve()
		"talk": _ask_guest()
		"trash":
			if is_instance_valid(_truck_cleanup) and is_instance_valid(world._held): return
			if is_instance_valid(world.truck_burner) and world.truck_burner.charred:
				if session.heating:
					_notify("先关火，再清理这辆碳烤餐车。")
					return
				world.truck_burner.clear_charcoal()
			if is_instance_valid(_truck_cleanup):
				# Keep the actual unprepared items, including partly used bottles.
				# Never refill a consumed slot or put a dish back in the fridge.
				for body: RigidBody2D in world._foods.get_children():
					if _can_put_away(body):
						_store_body(body)
						if is_instance_valid(storage_display): storage_display.set_available(str(body.get_meta("id")), true)
				if session.heating: _change_heat("off")
				world.pan.faucet_on = false
				world.audio.play_effect("wipe", .75)
			session.clear_dish()
			world.clear_workspace()
			_food_by_physics.clear()
			recipe_guide.reset()
			last_model_notice = session.last_notice
			_notify("台面清好了，没用过的食材已放回去。" if is_instance_valid(_truck_cleanup) else "已清理锅、盘和台面上的食材与洒漏。")
		"cookbook": _show_cookbook()
		"poster": _show_poster()
		"notice":
			if is_instance_valid(service) and service.phase=="board" and payload.contains("拿起其中"): return
			_notify(payload)
		"burner_extinguished":
			session.set_heating(false)
			_notify("火被水浇灭了。等火口干一会儿，再转旋钮点火。")
			_update_hud()
		"truck_charred":
			_persist_achievements(true)
			_notify("咸鱼：我让你看餐车，没让你烤餐车！先关火，再清理。")

func _food_entered(id: String, cut: bool, body: RigidBody2D) -> void :
	var accepted: bool = session.add_ingredient(id, world.describe_body(body))
	if accepted: _plating_changed()
	if accepted:
		var key: int = body.get_instance_id()
		session.dish[-1]["cut"] = cut
		session.dish[-1]["heat"] = float(body.get_meta("saved_heat", 0.0))
		session.dish[-1]["physics_id"] = key
		_food_by_physics[key] = body
	world.accept_food(body, accepted)
	if accepted: session.dish[-1].merge(world.describe_body(body), true)
	if accepted and is_instance_valid(truck_room):
		last_model_notice=session.last_notice
		_next_step()
	else:
		_notify(session.last_notice)

func _next_step() -> void:
	if is_instance_valid(service): return
	_toast_for_held=false
	toast_time=0.0
	_first_dish_hint=_first_dish_step()
	_sync_footer()

func _food_removed(body: RigidBody2D) -> void :
	_plating_changed()
	var key: int = body.get_instance_id()
	for i in range(session.dish.size() - 1, -1, -1):
		if int(session.dish[i].get("physics_id", 0)) == key:
			body.set_meta("saved_heat", session.dish[i].get("heat", 0.0))
			body.set_meta("cut", session.dish[i].get("cut", false))
			session.dish.remove_at(i)
	_food_by_physics.erase(key)
	world.leave_pan_residue(body)
	if session.dish.is_empty() and not body.get_meta("poured", false):
		session.set_heating(false)

func _prep_step(food: RigidBody2D, held: bool) -> String:
	if food.get_meta("is_container", false):
		if held and food == world._held and is_instance_valid(_season_button):
			var en: bool = context.get("locale","zh") == "en"
			var remaining := float(food.get_meta("remaining_ml",0.0))
			if remaining <= .001: return "Empty. Tap Put back." if en else "用完了，点「放回去」收好瓶子。"
			var mode := str(food.get_meta("definition",{}).get("dispense_mode",""))
			var action := "撒" if mode=="powder" else ("挤" if mode=="squeeze" else "倒")
			if remaining < float(food.get_meta("picked_up_ml", remaining)) - .001 and not world._squeezing:
				return ("Tap Put back to return the bottle · %.1f ml left" % remaining) if en else ("调好了就点「放回去」· 瓶里还剩 %.1f 毫升" % remaining)
			return ("Hold over the pan. Release to stop · %.1f ml" % remaining) if en else ("移到锅上，按住%s，松手停 · 余 %.1f 毫升" % [action,remaining])
		return _word("移到锅上方，按住调味，松手停。") if held else ""
	if food.get_meta("dispensed", false):
		return ""
	if world._is_whole_egg(food):
		return _word("拿鸡蛋在锅沿磕一下。")
	if food.get_meta("cut", false):
		if not held and is_instance_valid(_season_button) and session.dish.is_empty() and world.pan.on_stove() and not world.lid.covered and not session.heating and world.pan.water_ml < 1 and world.reactions.pan_c < 80 and session.current_customer.get("brief_kind","") not in ["fresh","sweet"]:
			return "For a fry, add oil first, then the cut pieces." if context.get("locale","zh")=="en" else "煎菜的话，点「油盐调料」倒点油，再放切好的菜。"
		return _word("把切好的菜带进锅，或再拿一种。")
	if food.get_meta("id", "") == "egg" or not food.get_meta("definition", {}).get("cuttable", true):
		return _word("不用切，直接放进锅里。")
	return _word("把食材放到砧板上，再拿刀切。") if held else _word("握住刀柄，提到食材上方，再向下压。")

func _cool_order() -> bool:
	if not context.get("food_truck", false) or session.current_customer.get("brief_kind", "") != "comfort":
		return false
	var bowl: Dictionary = session.presentation
	return not GuestRequests.warm_serving(session.dish + session.garnishes, session._catalog,
		float(bowl.get("broth_ml", 0.0)), float(bowl.get("broth_c", 22.0)))

# Raw food and a burnt pan keep their original advice. No temperature
# confirmation on a fresh order or for unserved water still in the pan.
func _serving_warning(snapshot: Dictionary) -> String:
	if not context.get("food_truck", false): return ""
	if int(snapshot.raw_count) > 0:
		if is_instance_valid(service):
			var note: String = service.raw_note()
			if not note.is_empty(): return note
		return "里面还没熟。回锅再煮一会儿。"
	if snapshot.burnt or not _cool_order(): return ""
	var physical: Dictionary = preload("res://modules/restaurant/domain/customer_review.gd").compose(snapshot, session.current_customer, session._catalog, 0)
	if physical.reason == "seasoning": return ""
	if float(snapshot.water_ml) >= GuestRequests.SOUP_TASTE_ML:
		return "汤凉了。客人想喝热汤。"
	return "客人想吃热菜。这份已经凉了。"

func _first_dish_step() -> String:
	var truck := is_instance_valid(truck_room)
	var english:bool=context.get("locale","zh")=="en"
	if not truck and (not session.first_dish_pending or session.served>0):
		return ""
	if truck and session.phase=="closed":return ""
	if truck and world.pan.under_tap():
		if world.pan.faucet_on:
			return "Tap the handle again to stop filling." if english else "正在接水。够了就再点一下龙头关水。"
		if 0.0 < world.pan.water_ml and world.pan.water_ml < GuestRequests.SOUP_TASTE_ML:
			return "Just a splash. Tap again for soup." if english else "锅里只有一点水。要做汤，再点一下龙头。"
		if world.pan.water_ml>0:
			return "Carry the pan back to the burner." if english else "接好水了，握住锅柄放回炉架。"
		return "Tap either handle to fill the pan." if english else "点龙头两边任一把手接水。"
	if truck and world.pan.active:
		if world.pan.water_ml>0:
			return "Set the pan on the burner." if english else "锅里有水了，放回炉架。"
		return "Move the pan to the sink or the burner." if english else "把锅放到水槽里接水，或放回炉架。"
	if truck and world.pan.faucet_on and not is_instance_valid(world._held):
		return "Tap the handle again to stop the water." if english else "再点一下龙头两边的把手关水。"
	if truck and session.phase=="prep" and world.plated:
		return "Plate ready. Open for orders when you like." if english else "菜装好了。想招待客人时，点「开门营业」。"
	if world.plated:
		if truck and not _serve_problem().is_empty():
			return _word("点左边的餐盘，继续装菜。")
		if _cool_order():
			var plate: Dictionary = session.plate()
			if int(plate.raw_count) == 0 and not _serving_warning(plate).is_empty():
				return _word("凉了，点餐盘选「回锅再煮」。")
		return _word("菜装好后，拍照交给客人。")
	if is_instance_valid(world._held):
		return _prep_step(world._held, true)
	if not session.dish.is_empty():
		var feedback: Dictionary = {}
		if truck:
			feedback = preload("res://modules/restaurant/domain/heat_feedback.gd").evaluate(
				session.dish, session.ingredients, {"water_ml":world.pan.water_ml})
			if feedback.severity >= 2:
				var burnt: bool = session.dish.any(preload("res://modules/restaurant/domain/food_thermal.gd").is_scorched)
				if session.heating and (burnt or feedback.get("charring",false)): return _word(feedback.risk)
				if burnt: return _word("已经焦了。想重做，按住清空台面。")
		# A fully absorbed portion leaves the pan as a separate body but
		# remains on the food. Do not ask for more oil when that happens.
		var seasoned := false
		var has_solids := false
		for item in session.dish:
			if not world.get_dispense_mode(_definition(str(item.get("id","")))).is_empty():
				seasoned = true
			else:
				has_solids = true
				if float(item.get("surface_sauce",{}).get("volume_ml",0.0)) > .001: seasoned = true
		if truck and seasoned and not has_solids:
			if session.heating: return "Just seasoning in the pan. Turn off the heat and prep the food." if english else "锅里只有调料，先关火，备好菜再煮。"
			return "Add your ingredients before heating." if english else "调料下锅了。放入食材，再开火。"
		if session.current_customer.get("brief_kind") == "fresh":
			return _word("能生吃的菜可直接摆盘，少放酱。需要煮熟的先开火。")
		if truck and feedback.get("cooked", false) and session.dish.all(func(item):return float(item.get("heat",0))>=1.0):
			var cool := _cool_order()
			# A returned bowl can cool the broth without cooling the solids.
			# Show both choices without counting the unserved broth as served.
			if session.current_customer.get("brief_kind") == "comfort" and world.pan.on_stove() and world.pan.water_ml >= GuestRequests.SOUP_TASTE_ML:
				if not cool and world.pan.water_heat < GuestRequests.WARM_C:
					return _word("菜热了，汤还凉。做汤要再热一会儿。")
				if cool and world.pan.water_heat >= GuestRequests.WARM_C:
					return _word("汤热了，可以盛汤，或继续热菜。")
			if cool:
				if not world.pan.on_stove():
					return "Put the pan back on the burner." if english else "把锅放回炉架。"
				return _word("正在回温，热了再关火。" if session.heating else "菜凉了，开小火热一热。")
			if session.heating:return "Cooked. Turn off the heat." if english else "熟了，转动炉灶旋钮关火。"
			return "Click the plate on the left." if english else "点左边的餐盘装菜。"
		if truck:
			if not world.pan.on_stove():
				return "Put the pan back on the burner." if english else "把锅放回炉架。"
			if not session.heating:
				if not seasoned and not world.lid.covered and session.current_customer.get("brief_kind","") != "sweet":
					if world.pan.water_ml > 0:
						return "Salt the soup if you like. Turn the knob to low." if english else "做汤可点「油盐调料」撒点海盐，再转旋钮开小火。"
					if world.reactions.pan_c < 80.0:
						return "Add a little oil, then turn the knob to low." if english else "煎菜可点「油盐调料」倒点橄榄油，再转旋钮开小火。"
				return "Turn the knob below the burner to low." if english else "转动炉灶下方的旋钮，开小火。"
			if world.pan.water_ml>0:
				return "Let it simmer. Pan view to stir." if english else "让菜在锅里煮一会儿，点「看锅里」翻拌。"
		if not session.heating:
			return _word("把锅放稳在灶上，转到小火。也可以接水做汤。")
		return _word("等食材熟了，关火，点左边的餐盘。")
	for food: RigidBody2D in world._foods.get_children():
		if not food.is_queued_for_deletion() and world.cutting_board.rect().has_point(food.position):
			var step := _prep_step(food, false)
			if not step.is_empty():
				return step
	if truck and session.phase=="prep":
		if not _first_orders.is_empty():
			return "Open the fridge to practise or tap the order slip to serve." if english else "打开右边冰箱随便做，或点右上角的单子接第一单。"
		return "Pick an ingredient to practise or open for orders." if english else "拿食材随便做，或点「开门营业」招待客人。"
	return _word("打开右边的冰箱，挑你想用的菜。")

func _service_caption() -> String:
	var en := str(context.get("locale", "zh")) == "en"
	var goal: int = session.guest_goal
	if session.phase == "prep":
		if goal > 0: return ("Serving %d guests" if en else "本班招待 %d 位客人") % goal
		return "Prep" if en else "备菜"
	if session.current_customer.is_empty() or session.phase == "closed":
		var total := "%d/%d" % [session.served, goal] if goal > 0 else str(session.served)
		return "%s served" % total if en else "已招待 %s 位" % total
	var place := "%d/%d" % [session.served + 1, goal] if goal > 0 else str(session.served + 1)
	var guest := ("Guest %s" if en else "客人 %s") % place
	if session.unhurried_order():
		return guest + (" · No rush" if en else " · 不限时")
	return guest + ((" · %ds left" if en else " · 还可等 %d 秒") % ceili(session.customer_wait))

func _update_hud() -> void :
	if not is_instance_valid(clock_label):
		return
	clock_label.text = _service_caption()
	if is_instance_valid(truck_room) and not is_instance_valid(service):
		var focused := board_closeup.visible or pan_closeup.visible
		layer.get_node("ShiftNote").visible = not focused or session.phase == "service"
	if world.material_play.power_out and session.heating: session.set_heating(false)
	if is_instance_valid(service):
		service.refresh_heat_note()
		return
	_first_dish_hint = _first_dish_step()
	var npc: Dictionary = session.current_customer
	var preference := _word(_preference_text(npc))
	if not npc.has("brief_kind"): preference += "\n" + _word(str(npc.get("habit", "")))
	if is_instance_valid(truck_room):
		var guest_name := _word(str(npc.get("name", "")))
		_order_paper.update_window_note(npc, preference, false, guest_name)
		truck_room.window_note.update_window_note(npc, preference, session.phase=="prep" and not _first_orders.is_empty(), guest_name)
		_update_first_dish_actions()
	else:
		_order_paper.update_order(npc, session.customer_wait, preference)
	var active_heat: String = session.heat_level if session.heating else "off"
	if is_instance_valid(_stove_knob):
		_stove_knob.sync_heat(active_heat, world.reactions.pan_c, session.phase != "closed")
		var setting: String = {"off": "炉火已关", "low": "小火", "medium": "中火", "high": "大火"}[active_heat]
		_stove_caption.text = _word(setting)
	else:
		for level in _fire_buttons:
			_fire_buttons[level].set_pressed_no_signal(level == active_heat)
			_fire_buttons[level].disabled = session.phase == "closed"
		var vessel := {"pan_c":world.reactions.pan_c,"water_ml":world.pan.water_ml,"water_c":world.pan.water_heat,
			"heating":world.cooking,"covered":world.lid.covered,"lid_hot_seconds":world.lid._hot_seconds,
			"lid_pop_seconds":preload("res://modules/restaurant/domain/physical_tuning.gd").number("lid","pop_after_hot_seconds"),
			"fire":world.material_play.fire,"oil_ml":world.material_play.hot_oil,"power_out":world.material_play.power_out}
		var feedback := preload("res://modules/restaurant/domain/heat_feedback.gd").evaluate(session.dish, session.ingredients, vessel, recipe_guide.record if recipe_guide.active else {})
		heat_guide.present(feedback)

func _update_first_dish_actions() -> void:
	var guided: bool = session.first_dish_pending or (session.phase == "prep" and not _first_orders.is_empty())
	if not guided:
		_recipe_action.show()
		_serve_action.show()
		_clear_action.show()
		return
	var runoff = world.pan.runoff
	var has_water: bool = world.pan.water_ml > 0.001 or runoff.received_ml - runoff.drained_ml - runoff.wiped_ml > 0.001
	var has_work: bool = world._foods.get_child_count() > 0 or world._egg_shells.get_child_count() > 0 or has_water
	_recipe_action.visible = has_work
	_clear_action.visible = has_work or world.truck_burner.charred
	_serve_action.visible = session.first_dish_pending and world.plated and not session.dish.is_empty()

func _change_heat(level: String) -> void :
	if modal.visible or session.phase == "closed": return
	if level!="off" and is_instance_valid(world.truck_burner):
		if world.truck_burner.charred:
			_notify("先关火，再清理这辆碳烤餐车。")
			return
		if world.truck_burner.wet_seconds>0.0:
			_notify("火口还湿着，等一会儿再点火。")
			return
	if world.material_play.power_out:
		session.set_heating(false)
		_notify("先关水，等水退下去再开火。")
		return
	var can_preheat := is_instance_valid(_stove_knob)
	var previous: String = session.heat_level if session.heating else "off"
	if level == "off":
		session.set_heating(false, can_preheat)
	elif world.plated:
		_notify("料理已装盘。先点击平底锅回锅，再调整火力。")
		return
	elif session.set_heat_level(level):
		session.set_heating(true, can_preheat)
	var setting: String = session.heat_level if session.heating else "off"
	if setting != previous and can_preheat: world.audio.play_stove_detent(setting)
	world.set_heat_level(session.heat_level)
	world.set_cooking(session.heating)
	if can_preheat:
		last_model_notice = session.last_notice
		toast_time = 0.0
	else:
		_notify(session.last_notice)
	_update_hud()

func _preference_text(npc: Dictionary) -> String:
	if npc.has("brief_kind"):
		return GuestRequests.conversation(npc, 1)
	var tags: = {"fresh": "清爽", "vegetable": "蔬菜", "protein": "蛋白质", "comfort": "家常", "spicy": "辣味", "sweet": "甜味", "odd": "怪味", "seafood": "海鲜", "dairy": "奶香", "umami": "鲜味", "rich": "浓郁", "sour": "酸味", "herbal": "草本", "bold": "浓烈", "fruit": "水果", "grain": "主食"}
	if context.get("locale", "zh") == "en":
		return "Likes: %s\nAvoids: %s" % [", ".join(npc.get("likes", [])), ", ".join(npc.get("dislikes", []))]
	var like_names: PackedStringArray = []
	var dislike_names: PackedStringArray = []
	for tag in npc.get("likes", []): like_names.append(str(tags.get(tag, _definition(str(tag)).get("name", tag))))
	for tag in npc.get("dislikes", []): dislike_names.append(str(tags.get(tag, _definition(str(tag)).get("name", tag))))
	return "喜欢：%s\n不爱：%s" % ["、".join(like_names), "、".join(dislike_names)]

func _definition(id: String) -> Dictionary:
	for entry in session.ingredients:
		if entry.get("id") == id: return entry
	return {}

func _show_pantry() -> void :
	if _board_stock:
		_previous_stock = {"category":_pantry_category,"search":_pantry_search}
		_pantry_category = "basic"
		_pantry_search = ""
	_open_modal("pantry", "食材架" if _before_seasoning.is_empty() else _season_label(), 1120)
	var search: = LineEdit.new()
	search.placeholder_text = _word("搜索食材，例如：番茄、虾、袜子…")
	search.text = _pantry_search
	search.custom_minimum_size.y = 44
	modal_body.add_child(search)
	search.text_changed.connect( func(value): _pantry_search = value;_refresh_pantry())
	var tabs: = _row(modal_body)
	var cats: = {"all": "全部", "basic": "基础食材", "seasoning": "调味料", "sweet": "甜品饮品", "odd": "怪异材料"}
	var group:=ButtonGroup.new()
	for key in cats:
		var tab:=_button(tabs,cats[key],func():_pantry_category=key;_refresh_pantry(),193)
		tab.alignment=HORIZONTAL_ALIGNMENT_CENTER
		tab.add_theme_font_size_override("font_size",19)
		tab.toggle_mode=true
		tab.button_group=group
		tab.button_pressed=key==_pantry_category
		tab.tooltip_text=tab.text
	var scroll: = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1050, 427)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_body.add_child(scroll)
	_pantry_grid = GridContainer.new()
	_pantry_grid.columns = 5
	_pantry_grid.add_theme_constant_override("h_separation", 10)
	_pantry_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_pantry_grid)
	_refresh_pantry()

func _refresh_pantry() -> void :
	for child in _pantry_grid.get_children():
		_pantry_grid.remove_child(child)
		child.queue_free()
	var query := _pantry_search.strip_edges().to_lower()
	for entry in session.active_ingredients():
		if _board_stock and not world.get_dispense_mode(entry).is_empty(): continue
		if _pantry_category != "all" and entry.get("category", "basic") != _pantry_category: continue
		if not query.is_empty() and not str(entry.name).to_lower().contains(query) and not str(entry.id).contains(query): continue
		var stocked := bool(_stock.get(str(entry.id), true))
		var occupied := is_instance_valid(truck_room) and is_instance_valid(world._held)
		var in_hand := occupied and str(world._held.get_meta("id","")) == str(entry.id)
		var can_return := in_hand and _can_restock(world._held)
		var action := _return_from_pantry if can_return else _take_from_pantry.bind(entry)
		var button := _button(_pantry_grid, str(entry.name), action, 198)
		button.custom_minimum_size.y = 136
		button.name = "Pantry_" + str(entry.id)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.disabled = (occupied or not stocked) and not can_return
		var status := "" if stocked else "已取走"
		if in_hand: status = "放回原位" if can_return else "已加工"
		if not status.is_empty():button.text+="\n"+_word(status)
		button.add_theme_font_size_override("font_size",17)
		button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var resting:=StyleBoxEmpty.new()
		resting.content_margin_top=82
		resting.content_margin_bottom=7
		resting.content_margin_left=12
		resting.content_margin_right=12
		button.add_theme_stylebox_override("normal",resting)
		button.add_theme_stylebox_override("disabled",resting)
		var thumbnail := preload("res://modules/restaurant/assets/food_art.gd").new()
		thumbnail.name = "FoodArt"
		thumbnail.definition = entry.duplicate(true)
		thumbnail.position = Vector2(99, 42)
		thumbnail.scale = Vector2.ONE * preload("res://modules/restaurant/assets/sprite_library.gd").physical_art_scale(str(entry.id))
		if entry.id in ["oil","pepper"]: thumbnail.scale *= .73
		if entry.id in ["cumin","curry"]: thumbnail.scale = Vector2.ONE
		thumbnail.visible = stocked or can_return
		button.add_child(thumbnail)
		# Reserve a separate image area so wide quantities and ingredient names
		# never draw over the artwork, including in hover/disabled states.
		for state in ["hover","pressed","hover_pressed"]:
			var card := button.get_theme_stylebox(state).duplicate() as StyleBox
			card.content_margin_top = 82
			card.content_margin_bottom = 8
			button.add_theme_stylebox_override(state, card)
		button.tooltip_text = _word("质量 %.2f kg，摩擦 %.2f，弹性 %.2f\n怪异度 %d%%") % [entry.get("mass", 0.15), entry.get("friction", 0.6), entry.get("bounce", 0.1), int(float(entry.get("weirdness", 0)) * 100)]
		if not world.get_dispense_mode(entry).is_empty():
			button.tooltip_text += "\n" + _word(world.ingredient_operation_hint(entry))
		if can_return: button.tooltip_text = _word("放回原位")
		elif occupied and stocked: button.tooltip_text = _word("先放下手中物品。")

	if _pantry_category == "seasoning":
		for id: String in ["sesame_oil","soy_sauce","pepper","salt","oil"]:
			var slot := _pantry_grid.get_node_or_null("Pantry_" + id)
			if slot: _pantry_grid.move_child(slot,0)

func _take_from_pantry(entry: Dictionary) -> void:
	var thumbnail: Node2D = _pantry_grid.get_node("Pantry_" + str(entry.id) + "/FoodArt")
	# The button gives the pickup animation its starting pose only. A fridge
	# item has the same physical size whether chosen here or from its shelf.
	var view := {"transform": thumbnail.get_global_transform_with_canvas()}
	var id := str(entry.id)
	if id in ["cumin","curry"]:
		var jar_scale := preload("res://modules/restaurant/assets/sprite_library.gd").physical_art_scale(id)
		view["portion"] = {"transform": world._foods.get_global_transform_with_canvas() * Transform2D.IDENTITY.scaled(Vector2.ONE * jar_scale)}
	elif is_instance_valid(truck_room) and truck_room.buttons.has(id):
		if truck_room.buttons[id].get_parent() == truck_room.fridge and world.get_dispense_mode(entry).is_empty():
			view["portion"] = truck_room.stock_paint(id)
	_take_ingredient(entry, Vector2.INF, view)

func _return_from_pantry() -> void:
	if is_instance_valid(world._held) and _return_to_storage(world._held, true):
		_close_modal()
		truck_room.reveal()

func _take_ingredient(entry: Dictionary, press_position := Vector2.INF, source_view: Dictionary = {}) -> void :
	var id := str(entry.get("id", ""))
	if id.is_empty() or id in Session.BLOCKED_INGREDIENT_IDS: return
	if not bool(_stock.get(id, true)):
		_notify("这件%s已取走，请使用台面上的那一件。" % entry.get("name", "食材"))
		return
	var success := false
	if _stock_bodies.has(id) and is_instance_valid(_stock_bodies[id]):
		if not is_instance_valid(world._held) and not world._knife_held and not world.has_active_utensil() and not world.pan.active and world._foods.get_child_count() < 64:
			var stored: RigidBody2D = _stock_bodies[id]
			stored.reparent(world._foods)
			stored.visible = true
			world._pickup(stored)
			_stock_bodies.erase(id)
			success = true
	else:
		success = world.spawn_ingredient(entry)
	if success:
		if not source_view.has("shelf_texture") and is_instance_valid(truck_room) and truck_room.visible:
			truck_room.reveal()
			hud.show()
			world.set_controls_enabled(true)
		_stock[id] = false
		if is_instance_valid(_truck_cleanup): _truck_cleanup.refresh_caption()
		if is_instance_valid(storage_display):
			storage_display.reveal_ingredient(id)
			storage_display.set_available(id, false)
		var to_board:bool = _board_stock and world.get_dispense_mode(entry).is_empty()
		_close_modal()
		if to_board:
			world.fit_stock_ingredient(source_view.get("portion",{}))
			prep.place_held()
			board_closeup.enter()
			return
		if not source_view.is_empty():
			world.set_controls_enabled(true)
		if press_position != Vector2.INF:
			world.begin_food_drag(world.get_global_transform_with_canvas().affine_inverse() * press_position, true)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			world.begin_food_drag(world.get_local_mouse_position(), true)
		if not source_view.is_empty():
			world.start_storage_lift(source_view)
		elif press_position != Vector2.INF and is_instance_valid(storage_display):
			world.start_storage_lift(storage_display.pickup_view(id))
		if not world.get_dispense_mode(entry).is_empty():
			world._held.set_meta("picked_up_ml",world._held.get_meta("remaining_ml",0.0))
			if is_instance_valid(_season_button): _next_step()
			else: _notify(world.ingredient_operation_hint(entry), true)
		else:
			_notify("点台面放下。", true)
	else:
		if modal.visible:
			_text("请先把手里的物品放下；台面最多保留 64 个实体。", 17, ACCENT)
		else:
			_notify("先把手里的物品放到台面。台面最多保留 64 个实体。")

func _can_restock(body: RigidBody2D) -> bool:
	if body.has_meta("confetti_piece") or body.get_meta("overflow", false): return false
	if body.get_meta("egg_opening", false) or body.get_meta("thermal", {}).get("egg_opened", false): return false
	return not (body.get_meta("cut", false) or body.get_meta("dispensed", false) or float(body.get_meta("saved_heat", 0.0)) > 0.0 or float(body.get_meta("surface_sauce", {}).get("volume_ml", 0.0)) > 0.0)

func _can_put_away(body: RigidBody2D) -> bool:
	if body.is_queued_for_deletion() or body.get_meta("enrolled", false) or body.get_meta("plated", false): return false
	if body.get_meta("container_location", "worktop") != "worktop": return false
	return not bool(_stock.get(str(body.get_meta("id", "")), true)) and _can_restock(body)

func _return_to_storage(body: RigidBody2D, selected_slot:bool=false) -> bool:
	var id := str(body.get_meta("id", ""))
	if bool(_stock.get(id, true)): return false
	# Only deliberate hand targets return a lagging body to its shelf.
	if not selected_slot:
		if not is_instance_valid(storage_display): return false
		if not storage_display.slot_at(id, world.held_grip.target): return false
		if not storage_display.slot_at(id, body.global_position): return false
	if not _can_restock(body):
		_notify("加工过的食材请留在菜板、锅或盘子里，不能放回原料格。")
		return false
	var seating_view: Transform2D = body.get_node("FoodArt").get_global_transform_with_canvas()
	if is_instance_valid(world._held_proxy): seating_view = world._held_proxy.transform
	if world._held == body:
		world._dragging = false
		world._pending_drop = false
		world._stop_squeezing()
		world.held_grip.release()
		world._held = null
	world._sync_held_foreground()
	_store_body(body)
	if is_instance_valid(storage_display): storage_display.settle_item(id, seating_view)
	world.held_changed.emit("")
	_notify("已放回%s，保留原来的物品和余量。" % body.get_meta("title", "物品"))
	return true

func _store_body(body: RigidBody2D) -> void:
	var id := str(body.get_meta("id"))
	body.stop_board_settle()
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	body.visible = false
	body.reparent(self)
	_stock_bodies[id] = body
	_stock[id] = true

func _plating_bottle(id: String) -> RigidBody2D:
	for body in world._foods.get_children():
		if body is RigidBody2D and not body.is_queued_for_deletion() and str(body.get_meta("id", "")) == id and bool(body.get_meta("is_container", false)):
			return body
	return null

func _dispense_plating_sauce(id: String, requested_ml: float) -> float:
	if requested_ml <= 0.0 or not is_finite(requested_ml): return 0.0
	var bottle := _plating_bottle(id)
	if bottle == null: return 0.0
	var remaining := maxf(0.0, float(bottle.get_meta("remaining_ml", 0.0)))
	var accepted := session.add_garnish(id, minf(requested_ml, remaining))
	if accepted <= 0.0: return 0.0
	bottle.set_meta("remaining_ml", remaining - accepted)
	bottle.refresh_response() # Packaging mass plus the actual remaining sauce.
	if is_instance_valid(_plating_canvas):
		_plating_canvas.bottle_used.emit(id, remaining - accepted)
	return accepted

func _serve_problem() -> String:
	if not world.plated:
		return "请先把实际做好的食物装进餐具，再交给客人。"
	for body in world._foods.get_children():
		if body.get_meta("enrolled", false) and not body.get_meta("plated", false) and not body.is_queued_for_deletion():
			return "还有食物没装盘。点击餐具，把本单料理装好后再出餐。"
	if session.phase != "service":
		return "开始营业后才可以给客人出餐。" if session.phase == "prep" else "已经收班了。"
	if session.current_customer.is_empty():
		return "现在还没有客人，稍等一会儿。"
	if session.dish.is_empty():
		return "空盘不能出餐，先加入食材吧。"
	return ""

func _serve(status: Label = null, serving_confirmed := false) -> void:
	var problem := _serve_problem()
	if not problem.is_empty():
		_show_serve_problem(problem, status)
		return
	var snapshot: Dictionary = session.plate()
	if not serving_confirmed and not _serving_warning(snapshot).is_empty():
		_show_plating(true)
		return
	var result: Dictionary = session.serve()
	if result.is_empty():
		_show_serve_problem(session.last_notice, status)
		return
	recipe_guide.active = false
	_update_recipe_guide()
	world.audio.play_effect("serve", .72 if context.get("food_truck", false) else 1.0)
	_last_dish = snapshot
	if not (_photo_is_plating and _plating_photo_revision == _plating_revision): _photo = ""
	_pending_serve_result = result.duplicate(true)
	_pending_serve_letter = _record_feedback(result)
	last_model_notice = session.last_notice
	toast_time = 0.0
	toast_label.hide()
	if is_instance_valid(service):
		TruckRecipeBook.remember(self, snapshot)
		service.served(result)
		return
	_open_modal("dish_showcase", "这道菜，做好了", 1020)
	_show_dish_counter(25.0)

	var showcase := preload("res://modules/restaurant/ui/plating_canvas.gd").new()
	showcase.name = "FinishedDishShowcase"
	showcase.game = self
	showcase.render_only = true
	showcase.custom_minimum_size = Vector2(960, 650)
	modal_body.add_child(showcase)
	var name_on_plate := _prepared_name(snapshot)
	var dish_name := _label(modal_body, name_on_plate if not name_on_plate.is_empty() else _dish_names(snapshot), Vector2.ZERO, 26, UI.INK)
	dish_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dish_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := _row(modal_body)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	var feedback := _button(actions, "看看客人的反馈  ▶", _show_serve_feedback, 310)
	PaperAction.style(feedback, false, true)
	feedback.custom_minimum_size.y = 58

func _show_serve_problem(message: String, status: Label) -> void:
	if is_instance_valid(status):
		status.text = _word(message)
		status.show()
	else:
		_notify(message)

func _review_bullets(parent: Node, detail: String) -> void:
	var lines := detail.split("\n", false)
	if context.get("locale", "zh") == "en":
		var names := {}
		for item in session.ingredients:
			names[item.name] = ingredient_label(str(item.id))
		for i in lines.size():
			lines[i] = preload("res://modules/restaurant/ui/local_words.gd").english_review(lines[i], names)
	_reading_bullets(parent, Array(lines))

func _show_serve_feedback() -> void:
	if _pending_serve_result.is_empty(): return
	var result: Dictionary = _pending_serve_result.duplicate(true)
	_pending_serve_result.clear()
	world.clear_food()
	_food_by_physics.clear()
	if result.get("first_dish", false):
		_pending_serve_letter = -1
		var conversation := _open_guest_dialogue("feedback", str(result.customer_id), str(result.customer), str(result.feedback), [
			{"id": "next", "text": _word("继续招待下一位")},
			{"id": "recipe", "text": _word("把这道菜写入菜谱")},
		])
		conversation.chosen.connect(func(action: String):
			if action == "recipe": _show_recipe_editor()
			else: conversation.finish())
		return
	_open_modal("feedback", "客人留言", 1000)
	_paper_modal()
	var content := _reading_scroll(550)
	var feedback_head := _row(content)
	var sketch = preload("res://modules/restaurant/ui/customer_sketch.gd").new()
	sketch.customer_id = str(result.get("customer_id", "guest"))
	feedback_head.add_child(sketch)
	_spoken_leaf(feedback_head, _word(str(result.get("customer", "客人"))), _word(str(result.get("feedback", "谢谢招待。"))), 750)
	_review_bullets(content, str(result.get("detail", "")))
	if not str(result.get("ordered_recipe_title", "")).is_empty():
		_reading_bullets(content, [("Asked for: %s" if context.get("locale", "zh") == "en" else "想吃的是：%s") % result.ordered_recipe_title])
	var mood := _reading_section(content, "餐前与餐后")
	var mood_row := _row(mood)
	var before_icon := MoodIcon.new()
	before_icon.mood = float(result.get("mood_before", 50))
	mood_row.add_child(before_icon)
	_label(mood_row, "Before" if context.get("locale", "zh") == "en" else "餐前", Vector2.ZERO, 18)
	var after_icon := MoodIcon.new()
	after_icon.mood = float(result.get("mood_after", 50))
	mood_row.add_child(after_icon)
	_label(mood_row, "After" if context.get("locale", "zh") == "en" else "餐后", Vector2.ZERO, 18, ACCENT)
	var letter_index := _pending_serve_letter
	_pending_serve_letter = -1
	var reply_section := _reading_section(content, "给客人回一句")
	var reply := _reply_paper()
	reply.placeholder_text = _word("写给这位客人的回复……")
	reply.custom_minimum_size.y = 80
	reply_section.add_child(reply)
	_reply_action(reply_section, letter_index, reply, "保存回复", 160)
	var row := _row(modal_body)
	_button(row, "收班" if session.all_guests_served() else "继续招待下一位", _close_modal, 280)
	_button(row, "把这道菜写入菜谱", _show_recipe_editor, 320)

func _new_diy_recipe() -> void :
	_show_recipe_editor({},true)

func _show_recipe_editor(record: Dictionary = {}, illustrated: bool = false) -> void :
	world.audio.play_effect("paper")
	_open_authoring("recipe_editor", "写菜谱")
	illustrated=illustrated or record.get("poster",{}).has("recipe_sheet")
	_editing_recipe_id = str(record.get("id", ""))
	_active_recipe_draft_key = _editing_recipe_id if not _editing_recipe_id.is_empty() else ("new_illustrated" if illustrated else "new")
	var paper_record: Dictionary = _recipe_drafts.get(_active_recipe_draft_key,record).duplicate(true)
	if record.is_empty():
		_recipe_dish = (session.plate() if not session.dish.is_empty() else _last_dish).duplicate(true)
		if _recipe_dish.is_empty(): _recipe_dish = {"ingredients": []}
		_recipe_photo = _photo if (_photo_is_plating and _plating_photo_revision == _plating_revision) or session.dish.is_empty() else ""
	else:
		_recipe_dish = record.get("dish", {"ingredients": []}).duplicate(true)
		_recipe_photo = str(record.get("thumbnail", ""))
	if _recipe_drafts.has(_active_recipe_draft_key):
		_recipe_dish = paper_record.dish.duplicate(true)
		_recipe_photo = str(paper_record.get("thumbnail",""))
	if not paper_record.has("title") and not illustrated:
		paper_record.title = _prepared_name(_recipe_dish)
	_recipe_canvas = PosterCanvas.new()
	_recipe_canvas.locale = str(context.get("locale","zh"))
	modal_body.add_child(_recipe_canvas)
	if paper_record.has("poster"): _recipe_canvas.import_data(paper_record.poster)
	var desk
	if illustrated:
		if _recipe_canvas.recipe_sheet.is_empty():
			_recipe_canvas.recipe_sheet=preload("res://modules/restaurant/ui/recipe_sheet.gd").from_dish(_recipe_dish,session.ingredients,str(context.get("locale","zh")))
			_recipe_canvas._rebuild_layers()
		desk=preload("res://modules/restaurant/ui/recipe_drawing_workbench.gd").new()
		modal_body.add_child(desk)
		desk.build(self,_recipe_canvas,paper_record)
	else:
		desk=preload("res://modules/restaurant/ui/craft_workbench.gd").new()
		modal_body.add_child(desk)
		desk.build(self,_recipe_canvas,paper_record,_recipe_dish)
	_title_input=desk.title_input
	_author_input=desk.author_input
	_notes_input=desk.notes_input
	_editor_status=desk.status
	if _recipe_drafts.has(_active_recipe_draft_key): _editor_status.text=_word("接着写刚才那一页。收进菜谱后会永久保存。")
	var actions := _row(modal_body)
	_paper_action(actions,"保存修改" if not _editing_recipe_id.is_empty() else "收进我的菜谱",_save_recipe,"book",220)
	if not _editing_recipe_id.is_empty(): _paper_action(actions,"另存为新菜谱",func(): _save_recipe(true),"book",220)
	_paper_action(actions,"先收起纸页",_close_modal,"arrow",190)

func _stash_recipe_draft() -> void:
	if _modal_kind != "recipe_editor" or _active_recipe_draft_key.is_empty() or not is_instance_valid(_recipe_canvas) or not is_instance_valid(_title_input): return
	var poster: Dictionary = _recipe_canvas.export_data()
	if _recipe_canvas.has_content() or poster.has("recipe_sheet") or not _title_input.text.strip_edges().is_empty() or not _notes_input.text.strip_edges().is_empty():
		_recipe_drafts[_active_recipe_draft_key] = {"title":_title_input.text,"author":_author_input.text,"notes":_notes_input.text,"dish":_recipe_dish.duplicate(true),"thumbnail":_recipe_photo,"poster":poster}

func _show_order_paper() -> void:
	_open_modal("order_paper", "客人留的小纸条", 720)
	var paper = preload("res://modules/restaurant/ui/paper_surface.gd").new()
	paper.custom_minimum_size = Vector2(684, 600)
	modal_body.add_child(paper)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 28)
	scroll.size = Vector2(620, 542)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_font_override("font", preload("res://modules/restaurant/ui/paper_ink.gd").font())
	content.add_theme_constant_override("separation", 22)
	scroll.add_child(content)
	_reading_line(content, _order_paper.heading.text, 29, Color("5b4935"))
	for group in _order_paper.reading_sections:
		var section := _reading_section(content, str(group.title), 24)
		_reading_bullets(section, group.items, 22)

func _open_authoring(kind: String, title: String) -> void :
	_open_modal(kind, title, 1400)
	modal_panel.position.y = 12
	modal_body.add_theme_constant_override("separation",6)

func _tool_button(parent: Node, text: String, callback: Callable, width: float = 0) -> Button:
	var button: = _button(parent, text, callback, width)
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 20)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button

func _import_collage_photo(canvas) -> void :
	var dialog: = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; "+_word("图片素材")])
	modal.add_child(dialog)
	dialog.file_selected.connect( func(path: String):
		if not is_instance_valid(canvas):
			dialog.queue_free()
			return
		var source: = Image.load_from_file(path)
		if source == null or source.is_empty():
			_editor_status.text = _word("这张图片未能读取，请选择 PNG、JPG 或 WebP。")
		else:
			var previous_count: int = canvas.stickers.size()
			canvas.add_photo(ImageTexture.create_from_image(source))
			_editor_status.text = _word("图片已加入。可移动、缩放、旋转或剪成形状。" if canvas.stickers.size() > previous_count else "未加入图片：纸面最多 32 个素材，请删除一些或换一张较小的图。")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(1000, 640))

func _add_dish_photo(canvas) -> void :
	if session.dish.is_empty() and _last_dish.is_empty():
		_editor_status.text = _word("先做一道菜，再拍摄料理；也可以导入自己的图片。")
		return
	if _photo.is_empty() or not _photo_is_plating or _plating_photo_revision != _plating_revision:
		_editor_status.text = _word("请先到装盘台摆好实际食物，选择“拍照并加入菜谱”。")
		return
	if not is_instance_valid(canvas): return
	if _photo.is_empty():
		_editor_status.text = _word("暂时无法拍摄。")
		return
	var source: = Image.new()
	if source.load_png_from_buffer(Marshalls.base64_to_raw(_photo)) == OK:
		if is_instance_valid(_recipe_canvas) and canvas == _recipe_canvas: _recipe_photo = _photo
		var previous_count: int = canvas.stickers.size()
		canvas.add_photo(ImageTexture.create_from_image(source))
		_editor_status.text = _word("实拍照片已加入纸面，可以继续剪贴。" if canvas.stickers.size() > previous_count else "纸面已满，最多 32 个素材；请先删除不需要的内容。")

func _capture_photo() -> void :
	await _snapshot_photo()
	if _modal_kind == "recipe_editor": _recipe_photo = _photo
	if is_instance_valid(_editor_status):
		_editor_status.text = _word("照片已拍好，将随这道菜一起保存。")

func _snapshot_photo() -> void :
	_photo_is_plating = false
	if DisplayServer.get_name() == "headless":
		_photo = ""
		return
	layer.visible = false
	await RenderingServer.frame_post_draw
	var img: = get_viewport().get_texture().get_image()
	img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	_photo = Marshalls.raw_to_base64(img.save_png_to_buffer())
	layer.visible = true

func _save_recipe(as_copy: bool = false) -> void :
	var poster: Dictionary=_recipe_canvas.export_data()
	var title: String=_title_input.text.strip_edges()
	var notes: String=_notes_input.text.left(2000)
	if poster.has("recipe_sheet"):
		var sheet=preload("res://modules/restaurant/ui/recipe_sheet.gd")
		if not sheet.has_title(poster):
			_editor_status.text=_word("先用涂鸦笔，在纸页顶部手写菜名。"); return
		if not sheet.has_drawing(poster):
			_editor_status.text=_word("再给一道步骤画上自己的配图。"); return
		if title.is_empty() or as_copy: title=_word("手绘菜谱 %d") % (repository.load_recipes().size()+1)
		notes=_word("材料")+":\n"+str(poster.recipe_sheet.materials)
		for i in 4: notes+="\n%d. %s" % [i+1,poster.recipe_sheet.steps[i]]
	elif title.is_empty():
		_editor_status.text = _word("先在纸页上方写下菜名，再收进菜谱。")
		return
	var clean_dish: Dictionary = _recipe_dish.duplicate(true)
	for entry in clean_dish.get("ingredients", []):
		if entry is Dictionary:
			entry.erase("physics_id")
			entry.erase("off_heat")
	var record: = {"title": title, "author": _author_input.text.strip_edges(), "notes": notes, "dish": clean_dish, "thumbnail": _recipe_photo, "poster": poster}
	var target_id: String = "" if as_copy else _editing_recipe_id
	if not target_id.is_empty(): record["id"] = target_id
	if repository.save_recipe(record):
		_recipe_drafts.erase(_active_recipe_draft_key)
		_active_recipe_draft_key=""
		var saved: Array = repository.load_recipes()
		session.set_menu_recipes(saved)
		if not saved.is_empty(): _recipe_selected = saved[-1] if target_id.is_empty() else record
		_refresh_recipe_stand()
		if target_id.is_empty():
			if not saved.is_empty(): recipe_published.emit(saved[-1].duplicate(true))
		else:
			for entry in saved:
				if str(entry.get("id", "")) == target_id:
					recipe_published.emit(entry.duplicate(true))
					break
		_recipe_photo = ""
		_show_cookbook()
	else:
		_editor_status.text = _word("保存失败：" + repository.get_last_error())

# A name belongs to the food on the plate. Recipe titles written by the player
# remain editable and the pan's remaining water never counts as served soup.
func _prepared_name(data: Dictionary) -> String:
	if data.get("burnt", false) or int(data.get("raw_count", 0)) > 0: return ""
	var mains: Array[String] = []
	for item in data.get("ingredients", []):
		if not item is Dictionary: return ""
		var id := str(item.get("id", ""))
		if id in ["salt", "pepper", "oil", "sesame_oil", "soy_sauce", "garlic", "ginger"]: continue
		var thermal: Dictionary = item.get("thermal", {})
		if id == "egg" and not thermal.get("egg_opened", false): return ""
		var cooked := float(thermal.get("cooked", 0.0)) >= 0.99 if not thermal.is_empty() else float(item.get("heat", 0.0)) >= Session.COOKED_AT
		if not cooked: return ""
		if not mains.has(id): mains.append(id)
	if mains.size() != 2: return ""
	mains.sort()
	var serving: Dictionary = data.get("presentation", {})
	var soup: bool = serving.get("vessel", "plate") == "bowl" and float(serving.get("broth_ml",0.0)) >= 50.0
	var english := str(context.get("locale","zh")) == "en"
	match "+".join(mains):
		"egg+tomato":
			if soup: return "Tomato and egg soup" if english else "番茄鸡蛋汤"
			return "Tomato and eggs" if english else "番茄炒蛋"
		"carrot+potato":
			if soup: return "Carrot and potato soup" if english else "胡萝卜土豆汤"
		"mushroom+tofu":
			if soup: return "Mushroom and tofu soup" if english else "鲜菇豆腐汤"
	return ""

func ingredient_label(id: String) -> String:
	if str(context.get("locale","zh")) != "en": return str(_definition(id).get("name", id))
	if id.begins_with("bell_pepper_"): return id.trim_prefix("bell_pepper_").capitalize() + " bell pepper"
	if id == "soap_smooth": return "Bar soap"
	return id.replace("_"," ").capitalize()

func _dish_names(data: Dictionary) -> String:
	var names: PackedStringArray = []
	for entry in data.get("ingredients", []):
		var id: String = str(entry) if entry is String else str(entry.get("id", entry.get("ingredient_id", "")))
		var title := ingredient_label(id)
		if not title in names: names.append(title)
	return " + ".join(names) if not names.is_empty() else ("No ingredients recorded yet" if str(context.get("locale","zh")) == "en" else "尚未记录实际用料")

func _refresh_recipe_stand() -> void:
	var records: Array = repository.load_recipes()
	var selected: Dictionary = records[-1] if not records.is_empty() else RecipeMethod.starter(str(context.get("locale","zh")))
	if _recipe_selected.get("reference", false): selected = _recipe_selected
	for entry in records:
		if entry.get("id", "") == _recipe_selected.get("id", "__none__"):
			selected = entry
	_recipe_selected = selected
	_recipe_stand.setup(selected)

func _recipe_page_preview(parent: Node, dimensions: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "SharedRecipePage"
	_recipe_stand.ensure_preview()
	picture.texture = _recipe_stand.viewport.get_texture()
	picture.custom_minimum_size = dimensions
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

func _show_cookbook() -> void :
	if is_instance_valid(service):
		TruckRecipeBook.open(self)
		return
	_refresh_recipe_stand()
	_open_modal("cookbook", "厨房手记", 1190)
	_paper_modal()
	_text("翻到想做的那一页，带着它回厨房。", 18)
	var row: = _row(modal_body)
	_paper_action(row, "新建 DIY 菜谱", _new_diy_recipe, "book", 260)
	_paper_action(row,"自由拼贴手记",func(): _show_recipe_editor(),"book",190)
	_button(row, "导出菜谱文件", func(): _file_dialog(true), 210)
	_button(row, "导入其他人的菜谱", func(): _file_dialog(false), 240)
	var recipes: Array = repository.load_recipes()
	var columns := _row(modal_body)
	_recipe_page_preview(columns, Vector2(395, 536))
	var scroll: = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(710, 536)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	var list: = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	_label(list, "先从一碗热面开始", Vector2.ZERO, 23, CREAM)
	_paper_action(list, "番茄清汤面（厨房示范）", func(): _view_recipe(RecipeMethod.starter(str(context.get("locale","zh")))))
	_label(list, "我的菜谱（%d 页）" % recipes.size(), Vector2.ZERO, 21, ACCENT)
	if recipes.is_empty():
		var empty: = _label(list, "还没有写下自己的菜谱。\n\n做好一道菜、拍张照片，\n把今天的做法记在这里。", Vector2.ZERO, 21, MUTED)
		empty.custom_minimum_size.y = 210
	for record in recipes:
		var button: = _button(list, "", func(): _view_recipe(record))
		button.text="%s\n%s: %s\n%s: %s" % [record.get("title",_word("未命名")),_word("主厨"),record.get("author",_word("匿名主厨")),_word("材料"),_dish_names(record.get("dish",{}))]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.custom_minimum_size.y = 90

func _view_recipe(record: Dictionary) -> void :
	_recipe_pages.clear()
	_recipe_pages.append(RecipeMethod.starter(str(context.get("locale","zh"))))
	for saved in repository.load_recipes(): _recipe_pages.append(saved)
	_recipe_page_index = 0
	for index in _recipe_pages.size():
		if str(_recipe_pages[index].get("id", "")) == str(record.get("id", "")):
			_recipe_page_index = index
			break
	_recipe_selected = record
	_recipe_stand.setup(record)
	if record.get("poster",{}).has("recipe_sheet"):
		_view_drawing_recipe(record); return
	_open_modal("recipe", str(record.get("title", "菜谱")), 1230, false)
	_paper_modal()
	modal_body.add_theme_constant_override("separation", 10)
	var columns := _row(modal_body)
	_recipe_page_preview(columns, Vector2(418, 567))
	var divider := VSeparator.new()
	columns.add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.name = "RecipeMethodScroll"
	scroll.custom_minimum_size = Vector2(704, 567)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	var method := VBoxContainer.new()
	method.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	method.add_theme_constant_override("separation", 15)
	scroll.add_child(method)
	var full_title := Label.new()
	full_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	full_title.custom_minimum_size.x = 660
	full_title.size.x = 660
	full_title.text = str(record.get("title", ""))
	full_title.add_theme_font_size_override("font_size", 23)
	method.add_child(full_title)
	var materials := _reading_section(method, "这道菜的材料")
	_reading_line(materials, _dish_names(record.get("dish", {})), 20, CREAM)
	_label(method, "厨房示范，过程图为状态示意" if record.get("reference", false) else "按成品状态整理，过程图为做法示意", Vector2.ZERO, 16, MUTED)
	var sequence := RecipeMethod.steps(record, session.ingredients, str(context.get("locale","zh")))
	var steps := _reading_section(method, "做法")
	steps.add_theme_constant_override("separation", 20)
	for i in range(sequence.size()):
		var step: Dictionary = sequence[i]
		var line := _row(steps)
		var sketch := RecipeVignette.new()
		sketch.stage = step.art
		sketch.catalog = session.ingredients
		sketch.entries = [step.target] if step.has("target") else ([] if step.kind == "water" else RecipeMethod.targets(record))
		sketch.custom_minimum_size = Vector2(166, 88)
		line.add_child(sketch)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 6)
		line.add_child(words)
		var heading := _label(words, "%02d  %s" % [i + 1, step.title], Vector2.ZERO, 22, CREAM)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var detail := _label(words, step.detail, Vector2.ZERO, 17, MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _recipe_stand.page._image != null:
		_label(method, "成品实拍", Vector2.ZERO, 21, CREAM)
		var photo := TextureRect.new()
		photo.name = "ActualRecipePhoto"
		photo.texture = _recipe_stand.page._image
		photo.custom_minimum_size = Vector2(620, 285)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		method.add_child(photo)
	if not str(record.get("notes", "")).is_empty():
		var notes := _reading_section(method, "主厨的叮嘱")
		var player_notes := _reading_line(notes, str(record.notes))
		player_notes.text = str(record.notes)
	var page_row := _row(modal_body)
	var previous_page := _paper_action(page_row, "◀ 上一页", func(): _turn_recipe(-1), "arrow", 175)
	previous_page.disabled = _recipe_page_index == 0
	_label(page_row, "第 %d / %d 页" % [_recipe_page_index + 1, _recipe_pages.size()], Vector2.ZERO, 19, MUTED)
	var next_page := _paper_action(page_row, "下一页 ▶", func(): _turn_recipe(1), "arrow", 175)
	next_page.disabled = _recipe_page_index >= _recipe_pages.size() - 1

	var row: = _row(modal_body)
	var follow := _paper_action(row, "照着做这道菜", func(): _start_recipe_guide(record), "check", 245)
	follow.name = "FollowRecipe"
	var retired_ingredient := _recipe_has_retired_ingredient(record)
	follow.disabled = sequence.is_empty() or session.phase == "closed" or retired_ingredient
	follow.tooltip_text = "这道旧菜谱含已下架的米饭，仍可翻阅和分享。" if retired_ingredient else ("收班后可翻阅，重新进入厨房后再跟做。" if session.phase == "closed" else "按真实切配、入锅和熟度推进；不会替你做菜。")
	if not record.get("reference", false):
		if not retired_ingredient:
			_paper_action(row, "继续 DIY", func(): _show_recipe_editor(record), "book", 180)
		_paper_action(row, "分享这一页", func(): _share_recipe_page(record), "book", 180)
		_button(row, "喜欢这道菜", func():
			var liked: bool = repository.like_recipe(str(record.get("id", "")))
			_notify("谢谢，你的喜欢已记下。" if liked else "这次没有新增喜欢：" + repository.get_last_error()), 150)
	_paper_action(row, "翻到目录", _show_cookbook, "arrow", 210)
	if session.phase == "closed": _text("今天已经收班。先收好做法，下次营业再试。", 16)

func _view_drawing_recipe(record: Dictionary) -> void:
	_open_modal("recipe","翻开亲手画的菜谱",1230)
	_paper_modal()
	var columns := _row(modal_body)
	_recipe_page_preview(columns,Vector2(485,658))
	var words := VBoxContainer.new(); words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation",22); columns.add_child(words)
	_label(words,"菜名和配图，都是你的笔迹",Vector2.ZERO,27,CREAM)
	_text_in(words,"材料与步骤留在纸上，\n下次做菜，翻开这一页就能看。",21)
	_label(words,"主厨："+str(record.get("author","主厨")),Vector2.ZERO,20,MUTED)
	_label(words,"尚未记录实际用料" if record.get("dish",{}).get("ingredients",[]).is_empty() else _dish_names(record.dish),Vector2.ZERO,18,MUTED)
	_paper_action(words,"继续 DIY",func(): _show_recipe_editor(record),"book",240)
	_paper_action(words,"分享这一页",func(): _share_recipe_page(record),"book",240)
	if not record.get("dish",{}).get("ingredients",[]).is_empty():
		_paper_action(words,"照着做这道菜",func(): _start_recipe_guide(record),"check",240)
	_paper_action(words,"翻到目录",_show_cookbook,"arrow",240)
	var row := _row(modal_body)
	var previous := _paper_action(row,"◀ 上一页",func(): _turn_recipe(-1),"arrow",175)
	previous.disabled=_recipe_page_index==0
	_label(row,"第 %d / %d 页" % [_recipe_page_index+1,_recipe_pages.size()],Vector2.ZERO,19,MUTED)
	var next := _paper_action(row,"下一页 ▶",func(): _turn_recipe(1),"arrow",175)
	next.disabled=_recipe_page_index>=_recipe_pages.size()-1

func _text_in(parent: Node, words: String, font_size: int) -> void:
	var label := _label(parent,words,Vector2.ZERO,font_size,CREAM)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x=620

func _turn_recipe(direction: int) -> void:
	if _recipe_turning or _modal_kind != "recipe" or _recipe_pages.is_empty(): return
	var target := _recipe_page_index + direction
	if target < 0 or target >= _recipe_pages.size(): return
	_recipe_turning = true
	var page := modal_body.find_child("SharedRecipePage", true, false) as TextureRect
	if is_instance_valid(page):
		var fade := create_tween()
		fade.tween_property(page,"modulate:a",0.0,.13)
		await fade.finished
		if _modal_kind != "recipe":
			_recipe_turning = false
			return
	_view_recipe(_recipe_pages[target])
	await get_tree().process_frame
	page = modal_body.find_child("SharedRecipePage", true, false) as TextureRect
	if is_instance_valid(page):
		page.modulate.a=0.0
		var fade := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		fade.tween_property(page,"modulate:a",1.0,.18)
		await fade.finished
	_recipe_turning = false
func _share_recipe_page(record: Dictionary) -> void:
	var dialog := FileDialog.new()
	dialog.title = "分享这一页：朋友用浏览器就能看"
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.filters = PackedStringArray(["*.html ; 图文菜谱（内附可编辑菜谱文件）", "*.json ; 只导出这一页的可编辑菜谱"])
	dialog.current_file = "kitchen_recipe.html"
	dialog.size = Vector2i(1000, 660)
	modal.add_child(dialog)
	dialog.file_selected.connect(func(path: String):
		var error: Error
		if path.get_extension().to_lower() == "json":
			error = repository.export_recipe_to(str(record.id), path)
		else:
			var image: Image = _recipe_stand.viewport.get_texture().get_image()
			var png := "" if image == null else Marshalls.raw_to_base64(image.save_png_to_buffer())
			error = repository.export_reading_page(str(record.id), path, png, session.ingredients)
		_text("这一页已保存。把文件发给朋友即可观看；页面下方也能下载菜谱带回游戏。" if error == OK else "未能保存：" + repository.get_last_error(), 17, ACCENT)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _build_recipe_guide() -> void:
	_guide_bar = PanelContainer.new()
	_guide_bar.name = "RecipeGuideFooter"
	_guide_bar.position = Vector2(0, 900)
	_guide_bar.size = Vector2(1600, 46)
	if context.get("food_truck",false):
		_guide_bar.position = Vector2(24,786)
		_guide_bar.size = Vector2(1136,53)
	var skin := PaperPanel.new()
	skin.content_margin_top = 3
	skin.content_margin_bottom = 3
	_guide_bar.add_theme_stylebox_override("panel", skin)
	hud.add_child(_guide_bar)
	var row := _row(_guide_bar)
	_guide_text = _label(row, "", Vector2.ZERO, 24 if context.get("food_truck",false) else 15, DARK)
	_guide_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_guide_text.clip_text = true
	var view := _button(row, "看做法", func(): _view_recipe(recipe_guide.record), 90)
	var stop := _button(row, "收起引导", func(): recipe_guide.active = false; _update_recipe_guide(), 108)
	for button in [view, stop]:
		button.custom_minimum_size.y = 38
		var flat := StyleBoxEmpty.new()
		flat.set_content_margin_all(4)
		button.add_theme_stylebox_override("normal", flat)
		button.add_theme_font_size_override("font_size", 23 if context.get("food_truck",false) else 15)
	_guide_bar.visible = false

func _recipe_has_retired_ingredient(record: Dictionary) -> bool:
	var dish: Dictionary = record.get("dish", {})
	for item in dish.get("ingredients", []):
		var ingredient_id: String = str(item.get("id", item.get("ingredient_id", ""))) if item is Dictionary else str(item)
		if ingredient_id in repository.RETIRED_INGREDIENT_IDS: return true
	return false

func _start_recipe_guide(record: Dictionary) -> void:
	if session.phase == "closed" or _recipe_has_retired_ingredient(record): return
	recipe_guide.start(record, session.ingredients, str(context.get("locale","zh")))
	_close_modal()
	_update_recipe_guide()

func _recipe_snapshot() -> Dictionary:
	var foods: Array = []
	for body in world._foods.get_children():
		if body.is_queued_for_deletion() or body.get_meta("overflow", false) or body.get_meta("rejected", false) or not body.visible: continue
		var item: Dictionary = world.describe_body(body)
		item.merge({"id":str(body.get_meta("id", "")), "cut":body.get_meta("cut", false), "is_container":body.get_meta("is_container", false), "enrolled":body.get_meta("enrolled", false), "plated":body.get_meta("plated", false), "heat":body.get_meta("saved_heat", 0.0)}, true)
		for current in session.dish:
			if int(current.get("physics_id", 0)) == body.get_instance_id():
				item.heat = float(current.get("heat", 0))
				item["softness"] = float(current.get("softness", 0))
		foods.append(item)
	return {"foods":foods, "water_ml":world.pan.water_ml, "plated_water_ml":float(session.presentation.get("broth_ml", 0.0)), "heating":session.heating, "garnishes":session.garnishes}

func _update_recipe_guide() -> void:
	if not is_instance_valid(_guide_bar): return
	_sync_footer()
	if not recipe_guide.active: return
	recipe_guide.update(_recipe_snapshot())
	if recipe_guide.index >= recipe_guide.sequence.size():
		_guide_text.text = _word("菜好了。拍照记进菜谱，或端给客人。")
	else:
		var step: Dictionary = recipe_guide.sequence[recipe_guide.index]
		_guide_text.text = "%d / %d  %s：%s" % [recipe_guide.index + 1, recipe_guide.sequence.size(), step.title, step.detail]
		if step.kind == "take" and not bool(_stock.get(str(step.target.id), true)):
			_guide_text.text += " 这份若已丢弃或用完，需要下次营业再备。"
		for item in session.dish:
			if float(item.get("heat", 0)) <= 14: continue
			for target in RecipeMethod.targets(recipe_guide.record):
				if item.id == target.id and target.heat <= 14:
					_guide_text.text = "火候超过这页的做法了，先关火。可以保留这次实验自由出餐，或收起引导下次再试。"
	_guide_text.text = _word(_guide_text.text)
	_guide_text.tooltip_text = _guide_text.text

func _file_dialog(exporting: bool) -> void :
	var dialog: = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.json ; 菜谱交换文件"])
	dialog.current_file = "after_hours_cookbook.json" if exporting else ""
	dialog.size = Vector2i(1000, 660)
	modal.add_child(dialog)
	dialog.file_selected.connect( func(path: String):
		if exporting:
			var error: Error = repository.export_to(path)
			_text("菜谱已导出，可把 JSON 文件发给朋友。" if error == OK else "导出失败：" + repository.get_last_error(), 17, ACCENT)
		else:
			var result: Dictionary = repository.import_from(path)
			_show_cookbook()
			_text("导入 %d 道菜谱。%s" % [result.get("added", 0), result.get("error", "")], 17, ACCENT)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _show_poster() -> void :
	world.audio.play_effect("paper")
	_open_authoring("poster", "画张海报")
	_poster_canvas = PosterCanvas.new()
	modal_body.add_child(_poster_canvas)
	var desk = preload("res://modules/restaurant/ui/craft_workbench.gd").new()
	modal_body.add_child(desk)
	var current: Dictionary = session.plate() if not session.dish.is_empty() else _last_dish
	desk.build(self,_poster_canvas,{},current,false)
	_editor_status=desk.status
	var tag_row := _row(modal_body)
	var load_previous = _paper_action(tag_row,"继续编辑已贴出的海报",func(): _poster_canvas.import_data(_poster_data),"book",260)
	load_previous.disabled=_poster_data.is_empty()
	_button(tag_row, "贴出去：家常料理", func(): _publish_poster(["comfort", "fresh", "vegetable"]), 300)
	_button(tag_row, "贴出去：怪味特供", func(): _publish_poster(["odd", "bold"]), 300)
	_button(tag_row, "贴出去：甜点小食", func(): _publish_poster(["sweet", "dairy"]), 300)

func _publish_poster(tags: Array) -> void :
	_poster_data = _poster_canvas.export_data()
	_poster_data["tags"] = tags
	if not poster_store.save_poster(_poster_data):
		_text("海报未能保存：" + poster_store.get_last_error(), 16, ACCENT)
		return
	world.set_poster(_poster_data)
	session.apply_poster(tags)
	poster_published.emit(_poster_data.duplicate(true))
	_close_modal()
	_notify("海报已贴出。有空、路过看见并感兴趣的客人才会来。")

func _show_settlement_save_problem(message: String) -> void:
	if _modal_kind == "result" and _settlement_save_problem == message:
		return
	_settlement_save_problem = message
	_settle()

func _settle(show_result: bool = true) -> void :
	if is_instance_valid(service): service.finish_shift()
	var result: Dictionary = session.end_shift().duplicate(true)
	result["session_id"] = session_id
	result["player_id"] = str(context.get("player_id", "local_demo"))
	if not _result_emitted:
		_result_emitted = true
		shift_completed.emit(result.duplicate(true))
	world.set_cooking(false)
	if not show_result: return
	_open_modal("result", "收班了", 790)
	_paper_modal()
	modal_panel.position.y = 188
	var income:=_reading_section(modal_body,"Today's guests" if context.get("locale", "zh") == "en" else "今天来吃饭的人")
	var served:int = result.get("served",0)
	var missed:int = result.get("missed",0)
	var en:bool = context.get("locale","zh")=="en"
	var tally := ("Served 1 guest." if served==1 else "Served %d guests."%served) if en else "成功招待 %d 位客人。"%served
	_reading_line(income,tally,23)
	if missed>0:
		var left := ("1 guest left." if missed==1 else "%d guests left."%missed) if en else "离开 %d 位客人。"%missed
		_reading_line(income,left,23)
	if not _settlement_save_problem.is_empty():
		var notice := _text(_settlement_save_problem, 20, Color("82482f"))
		notice.name = "SettlementSaveNotice"
	var unsaved := has_meta(TruckRecipeBook.PENDING) and not TruckRecipeBook.retry(self)
	if unsaved:
		var problem := _text("Cookbook not saved. Retry or check the cookbook." if en else "菜谱还没存好，可以重试或翻开手记查看。",22,Color("82482f"))
		problem.name = "RecipeSaveNotice"
		var abandon := _button(modal_body,"Leave without saving this recipe" if en else "放弃未存的菜谱并离开",_request_exit.bind(true))
		abandon.name = "LeaveWithoutRecipe"
		abandon.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions := _row(modal_body)
	actions.alignment=BoxContainer.ALIGNMENT_CENTER
	var retry_label := "Retry and leave" if en else "重试并离开"
	var leave := _button(actions,retry_label if unsaved else "收起围裙",_request_exit,292)
	leave.accessibility_description = "Leave the kitchen." if en else "收起围裙，离开厨房。"
	var journal:=_button(actions,"翻开厨房手记",_show_cookbook,292)
	for button:Button in [leave,journal]:
		button.alignment=HORIZONTAL_ALIGNMENT_CENTER
		PaperAction.style(button, false, button == leave)

func _ledger_row(parent:Control,caption:String,value:String)->void:
	var row:=_row(parent)
	row.custom_minimum_size.y=48
	var name_label:=_reading_line(row,caption,23,CREAM)
	name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var total:=_label(row,value,Vector2.ZERO,26,ACCENT)
	total.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func _request_exit(skip_recipe := false) -> void :
	if _exit_emitted: return
	if not skip_recipe and has_meta(TruckRecipeBook.PENDING):
		if _modal_kind!="result" or not modal_body.has_node("RecipeSaveNotice"):
			_settle()
			return
		if not TruckRecipeBook.retry(self): return
	if not _persist_achievements():
		_show_settlement_save_problem(_word("成就还没存上。再点一次「收起围裙」重试。"))
		return
	_exit_emitted = true
	if not _result_emitted: _settle(false)
	world.set_controls_enabled(false)
	Input.mouse_mode = _saved_mouse_mode
	exit_requested.emit()

func _persist_achievements(unlock := false,award:="") -> bool:
	if achievements==null:return true
	if unlock:award="charred_truck"
	var keys:Array=achievements.waiting.keys() if award.is_empty() else [award]
	var ok:=true
	for key:String in keys:
		var saved:int=achievements.unlock(key)
		if saved<0:ok=false
		elif saved==1:_show_kitchen_achievement(key)
	if not ok:_notify("成就还没存上。退出时会再试一次。")
	return ok

func _show_kitchen_achievement(key:String) -> void:
	if is_instance_valid(_achievement_toast):
		_achievement_toast.queue_free()

	# The charred-truck shader owns the room colour. Keep the achievement note
	# in front of the smoke and let stove and tool input pass through it.
	var overlay := CanvasLayer.new()
	overlay.name = "CharredTruckAchievement" if key=="charred_truck" else key+"Achievement"
	overlay.layer = 5
	add_child(overlay)

	var paper := PanelContainer.new()
	paper.name = "AchievementPaper"
	paper.size = Vector2(900 if context.get("locale", "zh") == "en" else 790, 230)
	paper.position = Vector2(800, 473) - paper.size * .5
	var compact:=key!="charred_truck"
	if compact:
		paper.size=Vector2(480 if context.get("locale","zh")=="en" else 370,118)
		paper.position=Vector2(800-paper.size.x*.5,12)
	paper.pivot_offset = paper.size * .5
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stock := PaperPanel.new()
	stock.modulate_color = Color("e9c78e")
	paper.add_theme_stylebox_override("panel", stock)
	overlay.add_child(paper)

	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(body)

	var grain := TextureRect.new()
	grain.name = "AchievementGrain"
	grain.texture = preload("res://modules/restaurant/assets/paper/ivory_fibers.png")
	grain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grain.stretch_mode = TextureRect.STRETCH_SCALE
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grain.modulate.a = 0.20
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(grain)

	var tag := PanelContainer.new()
	tag.name = "AchievementTab"
	tag.position = Vector2(12, 2)
	tag.size = Vector2(300 if context.get("locale", "zh") == "en" else 214, 44)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", UI.label_stock(Color("d7aa69"), Vector2(19, 6)))
	body.add_child(tag)
	var heading := _label(tag, "成就解锁", Vector2.ZERO, 24, Color("69472c"))
	var title := _label(body, achievements.TITLES[key], Vector2(0, 54), 62, Color("493b2c"))
	title.size = Vector2(paper.size.x - 68, 102)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if compact:
		tag.position=Vector2(0,0)
		tag.size=Vector2(244 if context.get("locale","zh")=="en" else 158,32)
		heading.add_theme_font_size_override("font_size",18)
		title.add_theme_font_size_override("font_size",32)
		title.position=Vector2(0,32)
		title.size=Vector2(paper.size.x-68,44)
	for line: Label in [heading, title]:
		line.add_theme_font_override("font", PaperInk.font())
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_achievement_toast = overlay
	world.audio.play_effect("paper", .55)
	paper.modulate.a = 0.0
	paper.scale = Vector2(.96, .96)
	var arrival := paper.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	arrival.tween_property(paper, "modulate:a", 1.0, .22)
	arrival.tween_property(paper, "scale", Vector2.ONE, .22)
	var hold := overlay.create_tween()
	hold.tween_interval(2.55 if compact else 4.36)
	hold.tween_callback(PaperPresentation.leave.bind(paper, overlay.queue_free))


func _plating_changed() -> void :
	_plating_revision += 1

func _set_serving_vessel(vessel: String) -> void:
	if vessel not in ["plate", "bowl"]: return
	if vessel == "plate" and float(session.presentation.get("broth_ml", 0.0)) > 0.001:
		_plating_canvas.status.emit("碗里还有汤；请先倒回锅，再换平盘。")
		return
	session.presentation["vessel"] = vessel
	world.plate.queue_redraw()
	_plating_canvas.refresh_foods()
	# Serving advice must be the last thing written when the new dish is cold.
	_plating_canvas.status.emit("已换成汤碗，可以盛汤。" if vessel == "bowl" else "已换成平盘。")
	_plating_canvas.changed.emit()

func _transfer_broth_to_bowl(requested_ml: float) -> float:
	if not is_instance_valid(_plating_canvas) or str(session.presentation.get("vessel", "plate")) != "bowl": return 0.0
	var previous := float(session.presentation.get("broth_ml", 0.0))
	var amount := minf(maxf(0.0, requested_ml), minf(world.pan.water_ml, maxf(0.0, 750.0 - previous)))
	if amount <= 0.001: return 0.0
	var previous_c := float(session.presentation.get("broth_c", 22.0))
	session.presentation["broth_ml"] = previous + amount
	session.presentation["broth_c"] = (previous * previous_c + amount * world.pan.water_heat) / (previous + amount)
	var broth = preload("res://modules/restaurant/domain/broth_appearance.gd").new()
	broth.merge(session.presentation.get("broth_appearance", {}))
	broth.merge(world.pan.medium.take_fraction(amount / world.pan.water_ml))
	session.presentation["broth_appearance"] = {"pigments": broth.pigments.duplicate()}
	world.pan.water_ml -= amount
	world.audio.play_effect("pour", 0.6)
	session.water_ml = world.pan.water_ml
	world.plate.queue_redraw()
	_plating_canvas.queue_redraw()
	var notice := _word("从锅里盛出 %.0f ml 汤；碗中共 %.0f ml。") % [amount, previous + amount]
	if session.current_customer.get("brief_kind", "") == "comfort":
		var warm := float(session.presentation["broth_c"]) >= GuestRequests.WARM_C
		notice += " " + _word("碗里的汤还是热的。" if warm else "碗里的汤摸着有些凉。")
	_plating_canvas.status.emit(notice)
	_plating_canvas.changed.emit()
	return amount

func _return_broth_to_pan() -> float:
	var amount := float(session.presentation.get("broth_ml", 0.0))
	if amount <= 0.001: return 0.0
	if amount > world.pan_free_ml() + 0.001: return 0.0
	var old_pan: float = world.pan.water_ml
	world.pan.water_heat = (old_pan * world.pan.water_heat + amount * float(session.presentation.get("broth_c", 22.0))) / (old_pan + amount)
	world.pan.water_ml += amount
	world.pan.medium.merge(session.presentation.get("broth_appearance", {}))
	world.audio.play_effect("pour", 0.6)
	session.water_ml = world.pan.water_ml
	session.presentation.erase("broth_ml")
	session.presentation.erase("broth_c")
	session.presentation.erase("broth_appearance")
	world.plate.queue_redraw()
	if is_instance_valid(_plating_canvas):
		_plating_canvas.queue_redraw()
		_plating_canvas.changed.emit()
	return amount

func _pour_broth_action() -> void:
	if _transfer_broth_to_bowl(100.0) <= 0.0:
		_plating_canvas.status.emit("先选汤碗，并确认锅里有汤；汤碗最多盛 750 ml。")

func _return_broth_action() -> void:
	# Reset the old volume before changed.refresh restores any serving warning.
	if session.presentation.get("broth_ml",0.0)>0.001:
		_plating_canvas.status.emit("Broth returned to the pan." if context.get("locale","zh")=="en" else "汤已倒回锅里。")
	if _return_broth_to_pan() <= 0.0:
		_plating_canvas.status.emit("锅里空间不够，先倒出一些汤。" if float(session.presentation.get("broth_ml", 0.0)) > 0.001 else "汤碗里还没有汤。")

func _show_dish_counter(top: float) -> void:
	var counter := TextureRect.new()
	counter.name = "PlatingCounter"
	counter.texture = preload("res://modules/restaurant/assets/truck_art.gd").texture("worktop")
	counter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	counter.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(counter)
	modal.move_child(counter, modal_panel.get_index())
	modal_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	modal_panel.position.y = top

func _show_plating(review_before_serving := false) -> void :
	_open_modal("plating", "摆盘", 1456)
	# The embedded kitchen already has a top-right close tab and Esc.
	# Its standalone scene still needs the title row's own close button.
	var embedded: bool = context.get("host_handles_escape", false)
	if embedded: modal_body.get_child(0).hide()
	_show_dish_counter(96.0 if embedded else 29.0)
	if embedded and is_instance_valid(service) and not service._order_text.is_empty():
		# Keep the original request on the unused top edge of the counter,
		# outside the photographed dish and the changing heat / soup notices.
		var slip := _label(modal.get_node("PlatingCounter"),service._order_text,Vector2(72,16),26,UI.INK)
		slip.name = "PlatingOrder"
		slip.add_theme_font_override("font",UI.ACTION_FONT)
		slip.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(24,10)))
		if slip.get_combined_minimum_size().x > 1400:
			slip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			slip.size = Vector2(1400,0)
	var columns: = _row(modal_body)
	_plating_canvas = preload("res://modules/restaurant/ui/plating_canvas.gd").new()
	_plating_canvas.game = self
	# The plate already fits by height. Use the side margins for a wider
	# six-jar shelf without rescaling the dish or its input projection.
	var with_shelf := is_instance_valid(service)
	_plating_canvas.custom_minimum_size = Vector2(888 if with_shelf else 906, 593)
	_plating_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(_plating_canvas)
	_plating_canvas.changed.connect(_plating_changed)
	var tools: = VBoxContainer.new()
	tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_theme_constant_override("separation", 8)
	var tools_scroll: = ScrollContainer.new()
	tools_scroll.custom_minimum_size = Vector2(550 if with_shelf else 452, 593)
	tools_scroll.follow_focus = true
	tools_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(tools_scroll)
	tools_scroll.add_child(tools)
	var vessel_row := _row(tools)
	var broth_row: BoxContainer = HBoxContainer.new() if with_shelf else VBoxContainer.new()
	broth_row.add_theme_constant_override("separation", 8)
	tools.add_child(broth_row)
	var dishes := ButtonGroup.new()
	var vessels := {}
	# ButtonGroup deselects the previous tab before the click can be
	# refused. Restore both tabs from the actual vessel even on refusal.
	var sync_vessels := func():
		var selected: String = session.presentation.get("vessel", "plate")
		for id: String in vessels:
			vessels[id].set_pressed_no_signal(id == selected)
		broth_row.visible = selected == "bowl"
	for choice in [["plate", "平盘"], ["bowl", "汤碗"]]:
		var vessel_id: String = choice[0]
		var control := _tool_button(vessel_row, choice[1], func(): _set_serving_vessel(vessel_id), 138)
		control.button_group = dishes
		control.toggle_mode = true
		vessels[vessel_id] = control
		control.pressed.connect(sync_vessels)
	_plating_canvas.changed.connect(sync_vessels)
	sync_vessels.call()
	_tool_button(broth_row, "从锅盛汤（100 ml）", _pour_broth_action, 252 if with_shelf else 272)
	_tool_button(broth_row, "汤倒回锅", _return_broth_action, 226 if with_shelf else 272)

	var all_food: Array = []
	var batches: Dictionary = {}
	for body in world._foods.get_children():
		if body.is_queued_for_deletion() or not body.get_meta("enrolled", false): continue
		all_food.append(body)
		var batch_uid := str(body.get_meta("batch_uid", body.get_meta("instance_uid", body.get_instance_id())))
		if not batches.has(batch_uid): batches[batch_uid] = []
		batches[batch_uid].append(body)
	if not all_food.is_empty() and not is_instance_valid(service):
		var plate_all := _tool_button(tools, "全部装盘（%d 块）" % all_food.size(), func(): _plate_bodies(all_food), 280)
		plate_all.name = "PlateAll"
	var groups := GridContainer.new()
	groups.columns = 2
	groups.add_theme_constant_override("h_separation",12)
	groups.add_theme_constant_override("v_separation",8)
	tools.add_child(groups)
	if is_instance_valid(service): groups.hide()
	for batch_uid in batches:
		var batch_bodies: Array = batches[batch_uid]
		var title := ingredient_label(str(batch_bodies[0].get_meta("id", "food")))
		_tool_button(groups, "%s × %d" % [title, batch_bodies.size()], func(): _plate_bodies(batch_bodies), 204)
	var modes: = _row(tools)
	var arrange_action := _tool_button(modes, "摆食材", func(): _plating_canvas.mode = "move", 126)
	arrange_action.tooltip_text = _word("拖动食物，按钮或滚轮旋转。")
	var sauce_action := _tool_button(modes, "盘面调味", func(): _plating_canvas.mode = "sauce", 144)
	var follow_tool := func(value: String):
		arrange_action.set_pressed_no_signal(value == "move")
		sauce_action.set_pressed_no_signal(value == "sauce")
	var plate_tool := ButtonGroup.new()
	for mode_button in [arrange_action, sauce_action]:
		mode_button.toggle_mode = true
		mode_button.button_group = plate_tool
	_plating_canvas.mode_changed.connect(follow_tool)
	follow_tool.call(_plating_canvas.mode)
	var rack := _tool_button(modes, "取调料", func():
		if not is_instance_valid(service): _close_modal()
		_season_action(true), 116)
	rack.name = "PlateSeasoningRack"
	if is_instance_valid(service): rack.hide()
	var sauces: = OptionButton.new()
	PaperAction.style(sauces, true)
	sauces.custom_minimum_size = Vector2(300, 42)
	var first_available_sauce := -1
	for id in ["ketchup", "mayonnaise", "mustard", "chili_sauce", "soy_sauce", "honey", "sesame_oil",
		"vinegar", "salt", "pepper", "cumin", "curry"]:
		var bottle := _plating_bottle(id)
		if bottle == null: continue
		var remaining := float(bottle.get_meta("remaining_ml", 0.0))
		sauces.add_item(_plating_seasoning_label(id, remaining))
		sauces.set_item_metadata(sauces.item_count - 1, id)
		sauces.set_item_disabled(sauces.item_count - 1, remaining <= 0.001)
		if first_available_sauce < 0 and remaining > 0.001: first_available_sauce = sauces.item_count - 1
	_plating_canvas.bottle_used.connect(func(id: String, remaining: float):
		var index := sauces.selected
		if index < 0 or sauces.get_item_metadata(index) != id: return
		var label := _plating_seasoning_label(id, remaining)
		if sauces.get_item_text(index) != label: sauces.set_item_text(index, label)
		if remaining <= 0.001:
			sauces.set_item_disabled(index, true)
			var available := false
			for i in sauces.item_count:
				if not sauces.is_item_disabled(i): available = true
			sauce_action.disabled = true
			sauces.disabled = not available
			# The dispenser reports the debit before the canvas records the
			# last drop. Finish that stroke before putting the bottle down.
			_rest_empty_bottle.call_deferred(_plating_canvas,sauces,index,available)
	)
	if first_available_sauce >= 0:
		sauces.select(first_available_sauce)
		_plating_canvas.sauce_id = str(sauces.get_item_metadata(first_available_sauce))
	sauce_action.disabled = first_available_sauce < 0
	sauces.disabled = sauce_action.disabled
	sauce_action.tooltip_text = _word("轻点落一滴，拖动淋线。盐和胡椒可以撒开。")
	rack.tooltip_text = _word("去架上取调料。摆好的菜会留在盘里。")
	sauces.tooltip_text = _word("轻点落一滴，拖动淋线。盐和胡椒可以撒开。")
	sauces.item_selected.connect(func(index:int):
		_plating_canvas.stop_gesture()
		_plating_canvas.sauce_id = str(sauces.get_item_metadata(index))
		if sauce_action.disabled: _plating_canvas.status.emit("")
		sauce_action.disabled = false
		_plating_canvas.mode = "sauce"
	)
	if is_instance_valid(service) and sauces.item_count > 0:
		var plate_rack := preload("res://modules/restaurant/ui/plate_seasoning_rack.gd").new()
		tools.add_child(plate_rack)
		plate_rack.setup(_plating_canvas,sauces)
		_plating_canvas.jar_cancelled.connect(func(): sauce_action.disabled = sauces.selected < 0)
	tools.add_child(sauces)
	# A bottle on the counter enables the sauce station. Leave rotation
	# available for dry dishes, and preserve wiping after the last drop.
	sauce_action.visible = first_available_sauce >= 0
	sauces.visible = sauce_action.visible
	var rotation_row: = _row(tools)
	_tool_button(rotation_row, "逆时针", func(): _plating_canvas.rotate_selected( - PI / 12), 160)
	_tool_button(rotation_row, "顺时针", func(): _plating_canvas.rotate_selected(PI / 12), 160)
	var wipe_row := _row(tools)
	var en: bool = context.get("locale","zh") == "en"
	var last := _tool_button(wipe_row, "Undo last" if en else "擦掉上一笔", _plating_canvas.undo_seasoning, 160)
	last.name = "UndoSeasoning"
	last.tooltip_text = "Ctrl + Z"
	var wipe_label := ("Wipe all" if en else "全部擦掉") if is_instance_valid(service) else "擦掉调味"
	var wipe := _tool_button(wipe_row, wipe_label, _plating_canvas.clear_sauce, 160)
	wipe.name = "ClearSeasoning"
	var show_actions := func():
		var empty: bool = session.presentation.get("strokes",[]).is_empty()
		rotation_row.visible = _plating_canvas.mode == "move"
		# The last stroke must stay erasable after a bottle runs dry
		# or the plate fills up, even when arranging the food.
		var need_eraser: bool = rotation_row.visible and not empty and (sauce_action.disabled or _plating_canvas.at_seasoning_limit())
		wipe_row.visible = not rotation_row.visible or need_eraser
		# Reuse the inactive mode tabs' space. Neither the shelf nor the
		# wipe controls should jump, even with the extra soup controls.
		var show_modes := not need_eraser
		if with_shelf and modes.visible != show_modes:
			modes.visible = show_modes
			tools.move_child(rotation_row, modes.get_index() + 1 if need_eraser else wipe_row.get_index() - 1)
		last.disabled = empty
		wipe.disabled = empty
	_plating_canvas.mode_changed.connect(func(_mode: String): show_actions.call())
	_plating_canvas.changed.connect(show_actions)
	_plating_canvas.jar_cancelled.connect(show_actions)
	show_actions.call()
	_plating_canvas.accessibility_description = "%s\n%s" % [_word("拖动食物，按钮或滚轮旋转。"), _word("轻点落一滴，拖动淋线。盐和胡椒可以撒开。")]
	var request_hint := GuestRequests.plating_hint(session.current_customer)
	if is_instance_valid(service):
		var raw: String = service.raw_note()
		if not raw.is_empty(): request_hint = raw
	var check_row := _row(modal_body)
	var status_label := _label(check_row, request_hint, Vector2.ZERO, 25, UI.INK)
	status_label.name = "PlateRequest"
	status_label.add_theme_font_override("font", UI.ACTION_FONT)
	status_label.add_theme_stylebox_override("normal", UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(18,8)))
	status_label.custom_minimum_size.y = 60
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.visible = not request_hint.is_empty()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var return_to_stove := _button(check_row, "回锅再煮", func():
		_close_modal()
		if not is_instance_valid(service): _interact("cook"), 145)
	var serve_anyway := _button(check_row, "照样端上去", Callable(), 150)
	serve_anyway.name = "ServeAnyway"
	# Let the two choices claim their full translated width. The note can wrap.
	for choice: Button in [return_to_stove, serve_anyway]:
		choice.custom_minimum_size.x = 258
		choice.clip_text = false
		choice.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return_to_stove.hide()
	serve_anyway.hide()
	_plating_canvas.status.connect(func(message: String):
		# An empty message clears a tool notice, never a serving warning.
		if message.is_empty() and (return_to_stove.visible or serve_anyway.visible): return
		status_label.text = _word(request_hint if message.is_empty() else message)
		status_label.visible = not status_label.text.is_empty()
	)
	serve_anyway.pressed.connect(func():
		var checked: int = serve_anyway.get_meta("checked_revision", -1)
		await _photograph_and_serve(status_label, return_to_stove, serve_anyway, checked == _plating_revision))
	var actions := _row(modal_body)
	var can_quick_plate := func() -> bool:
		return session.phase == "service" and not session.current_customer.is_empty() and all_food.any(
			func(body): return is_instance_valid(body) and not body.get_meta("plated", false))
	var serve := _button(actions, "拍照并交给顾客", func():
		if not _plating_photo_pending and can_quick_plate.call():
			_plate_bodies(all_food.filter(func(body): return is_instance_valid(body) and not body.get_meta("plated", false)))
		await _photograph_and_serve(status_label, return_to_stove, serve_anyway), 280)
	serve.name = "PlateServe"
	_button(actions, "拍照并加入菜谱", func(): await _photograph_and_recipe(status_label), 280)
	var back_to_work := _button(actions, "完成摆盘，回厨房", _close_modal, 280)
	if is_instance_valid(service):
		back_to_work.text = "Back to pan" if service.english else "回到锅里"
		back_to_work.accessibility_name = back_to_work.text
		return_to_stove.visibility_changed.connect(func():
			back_to_work.visible = not return_to_stove.visible)
	# PaperAction normally uses transparent ink inside a book. On the bare
	# worktop give each live target a paper edge, and emphasize the next action.
	for tab: Button in modal_body.find_children("*", "Button", true, false):
		if not (tools.is_ancestor_of(tab) or tab.get_parent() in [actions, check_row]):continue
		var bottom := tab.get_parent() == actions
		var primary := tab == serve or tab == return_to_stove or tab.name == "PlateAll"
		PaperAction.style(tab, false, primary)
		tab.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.add_theme_font_size_override("font_size", 28 if bottom else 25)
		tab.custom_minimum_size.y = 66 if bottom else 52
		if bottom:tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if tab.get_parent() == vessel_row:
			UI.Fittings.dish_selector(tab, tab.get_index()==1, PaperAction.HONEY, PaperAction.ACCENT)
		elif tab.get_parent() == modes:
			for state in ["pressed","hover_pressed"]:
				tab.add_theme_stylebox_override(state,UI.label_stock(PaperAction.HONEY,UI.ACTION_INSET))
		elif tab.get_parent() == groups:
			UI.Fittings.surface(tab,"paper",Color("fff0d2"),UI.ACTION_INSET)
		elif bottom and tab != serve:
			UI.Fittings.surface(tab,"ticket",Color("fff2d7"),UI.ACTION_INSET)
		if tab.get_parent() == groups or (bottom and tab != serve):
			PaperAction.warm_focus(tab)
	# The same layout may be edited after a warning (e.g. by adding hot broth).
	# A previous confirmation must not apply to that new plate.
	var refresh := func():
		serve.text = _word("直接装盘出餐" if can_quick_plate.call() else "拍照并交给顾客")
		if serve_anyway.visible or return_to_stove.visible:
			return_to_stove.hide()
			serve_anyway.hide()
			status_label.text = _word(request_hint)
			status_label.visible = not request_hint.is_empty()
		if session.dish.is_empty() or not _cool_order(): return
		var snapshot: Dictionary = session.plate()
		if int(snapshot.raw_count) > 0: return
		var advice := _serving_warning(snapshot)
		if advice.is_empty(): return
		_show_serve_problem(advice, status_label)
		return_to_stove.visible = _serve_problem().is_empty()
	_plating_canvas.changed.connect(refresh)
	if review_before_serving:
		_offer_return_to_stove(_serving_warning(session.plate()), status_label, return_to_stove, serve_anyway)
	else:
		refresh.call()

func _rest_empty_bottle(canvas:Control, choices:OptionButton, index:int, available:bool) -> void:
	if not is_instance_valid(canvas) or canvas!=_plating_canvas or not is_instance_valid(choices) or choices.selected!=index: return
	canvas.stop_gesture()
	canvas.clear_jar(choices)
	if is_zero_approx(session.garnish_space_ml()):
		canvas.status.emit("盘里的酱已经有 120 ml 了。")
	elif not available:
		canvas.status.emit("Out of seasoning." if context.get("locale","zh")=="en" else "调料用完了。")
	else:
		canvas.status.emit("Empty. Choose another bottle." if context.get("locale","zh")=="en" else "这瓶用完了，换一瓶吧。")

func _plating_seasoning_label(id: String, remaining: float) -> String:
	var entry := _definition(id)
	var name_on_shelf := _word(str(entry.get("name", id)))
	if world.get_dispense_mode(entry) == "powder":
		return name_on_shelf if remaining > .001 else "%s · %s" % [name_on_shelf, _word("已用完")]
	return "%s  %.0f ml" % [name_on_shelf, ceilf(remaining) if remaining > .001 else 0.0]

func _offer_return_to_stove(message: String, status_label: Label, return_to_stove: Button, serve_anyway: Button) -> void:
	_show_serve_problem(message, status_label)
	serve_anyway.set_meta("checked_revision", _plating_revision)
	return_to_stove.show()
	serve_anyway.show()

func _plate_bodies(bodies: Array) -> void:
	if not is_instance_valid(_plating_canvas): return
	_plating_canvas.mode = "move"
	_plating_canvas.add_portions(bodies)

func _photograph_and_serve(status_label: Label, return_to_stove: Button, serve_anyway: Button, confirmed := false) -> void:
	if _plating_photo_pending or _modal_kind != "plating": return
	var problem := _serve_problem()
	if problem.is_empty() and not confirmed:
		var message := _serving_warning(session.plate())
		if not message.is_empty():
			_offer_return_to_stove(message, status_label, return_to_stove, serve_anyway)
			return
	return_to_stove.hide()
	serve_anyway.hide()
	if not problem.is_empty():
		_show_serve_problem(problem, status_label)
		return
	if not await _photograph_current_plating(status_label): return
	_serve(status_label, confirmed)

func _photograph_and_recipe(status_label: Label) -> void:
	if not await _photograph_current_plating(status_label): return
	_last_dish = session.plate()
	if is_instance_valid(service):
		TruckRecipeBook.draw_dish(self, _last_dish, _photo)
		return
	_show_recipe_editor()
	var canvas: Control = _recipe_canvas
	await get_tree().process_frame
	if is_instance_valid(canvas) and canvas == _recipe_canvas and _modal_kind == "recipe_editor":
		_add_dish_photo(canvas)

func _photograph_current_plating(status_label: Label) -> bool:
	if _plating_photo_pending or _modal_kind != "plating": return false
	var captured := await _photograph_plating()
	if not is_instance_valid(status_label) or not status_label.is_inside_tree() or _modal_kind != "plating":
		return false
	if not captured:
		status_label.show()
		status_label.text = _word("照片没有生成，请再试一次。")
	return captured

func _letters_path() -> String:
	return str(context.get("letters_path", LETTER_PATH))

func _load_letters() -> void:
	_letters.clear()
	var value: Variant = Archive.read(_letters_path(), TYPE_ARRAY).value
	if value is Array:
		for entry in value.slice(-40):
			if entry is Dictionary: _letters.append(entry.duplicate(true))

func _persist_letters() -> bool:
	var path := _letters_path()
	var saved := Archive.read(path, TYPE_ARRAY)
	if saved.unreadable:return false
	if saved.primary_valid and saved.value == _letters:return true
	return Archive.write(path, _letters, saved.primary_valid).is_empty()

func _record_feedback(result: Dictionary) -> int:
	_letters.append({"customer": str(result.get("customer", "客人")), "customer_id": str(result.get("customer_id", "guest")), "score": int(result.get("score", 0)), "feedback": str(result.get("feedback", "")), "detail": str(result.get("detail", "")), "reply": "", "time": Time.get_datetime_string_from_system()})
	if result.has("feedback_pair"):
		_letters.back()["feedback_pair"] = result.feedback_pair.duplicate()
	if _letters.size() > 40: _letters.pop_front()
	_persist_letters()
	return _letters.size() - 1

func _reply_paper() -> TextEdit:
	var edit := TextEdit.new()
	var rule := StyleBoxFlat.new()
	rule.draw_center = false
	rule.border_width_bottom = 1
	rule.border_color = Color("a99777")
	rule.set_content_margin_all(8)
	edit.add_theme_stylebox_override("normal", rule)
	return edit

func _reply_action(parent: Control, index: int, edit: TextEdit, caption: String, width: int) -> void:
	var row := _row(parent)
	var save := _button(row, caption, Callable(), width)
	var status := _label(row, "", Vector2.ZERO, 18, CREAM)
	status.name = "ReplyStatus"
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	edit.text_changed.connect(func(): status.text = "")
	save.pressed.connect(func(): _save_reply(index, edit.text, status))

func _save_reply(index: int, words: String, status: Label = null) -> void:
	if index < 0 or index >= _letters.size(): return
	var previous: String = str(_letters[index].get("reply", ""))
	_letters[index]["reply"] = words.strip_edges().left(600)
	var saved := _persist_letters()
	if not saved:
		_letters[index]["reply"] = previous
	var message := "回信已保存。" if saved else "回信没存好，再试一次。"
	if status != null:
		status.text = _word(message)
	else:
		_notify(message)

func _guest_note(entry: Dictionary) -> String:
	var pair: Variant = entry.get("feedback_pair", [])
	if pair is Array and pair.size() == 2:
		return str(pair[int(context.get("locale", "zh") == "en")])
	return _word(str(entry.get("feedback", "")))

func _show_letters() -> void:
	_open_modal("letters", "客人的留言", 980)
	if _letters.is_empty():
		_text("上完菜，就能在这儿读到客人的留言。", 20)
		return
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(920, 600)
	modal_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 890
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	for index in range(_letters.size() - 1, -1, -1):
		var entry: Dictionary = _letters[index]
		var paper := PanelContainer.new()
		paper.add_theme_stylebox_override("panel", PaperPanel.new())
		list.add_child(paper)
		var body := VBoxContainer.new()
		paper.add_child(body)
		body.add_theme_constant_override("separation", 16)
		_reading_line(body, _word(str(entry.customer)), 21, ACCENT)
		_reading_line(body, str(entry.get("time", "")), 16)
		_reading_line(body, "“%s”" % _guest_note(entry), 21, CREAM)
		_review_bullets(body, str(entry.detail))
		_label(body, "我的回信", Vector2.ZERO, 21, ACCENT)
		var edit := _reply_paper()
		edit.text = str(entry.get("reply", ""))
		edit.placeholder_text = _word("写回复……")
		edit.custom_minimum_size = Vector2(820, 55)
		body.add_child(edit)
		_reply_action(body, index, edit, "保存这封回复", 180)

func _photograph_plating() -> bool:
	if _plating_photo_pending or not is_instance_valid(_plating_canvas) or DisplayServer.get_name() == "headless":
		return false
	var canvas: Control = _plating_canvas
	canvas.stop_gesture()
	var revision := _plating_revision
	_plating_photo_pending = true
	var viewport := SubViewport.new()
	viewport.size = Vector2i(860, 480)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var photo = preload("res://modules/restaurant/ui/plating_canvas.gd").new()
	photo.game = self
	photo.render_only = true
	photo.size = Vector2(860, 480)
	viewport.add_child(photo)
	add_child(viewport)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := viewport.get_texture().get_image()
	viewport.queue_free()
	_plating_photo_pending = false
	# A shutter release belongs to the page and arrangement the player clicked.
	if not is_instance_valid(canvas) or not canvas.is_inside_tree() or canvas != _plating_canvas or _modal_kind != "plating" or revision != _plating_revision:
		return false
	if picture == null or picture.is_empty(): return false
	picture.resize(640, 357, Image.INTERPOLATE_LANCZOS)
	_photo = Marshalls.raw_to_base64(picture.save_png_to_buffer())
	_photo_is_plating = not _photo.is_empty()
	_plating_photo_revision = revision
	if _photo_is_plating: world.audio.play_effect("tap")
	return _photo_is_plating

func _hotspot(node_name: String, rect: Rect2, tip: String, callback: Callable) -> void :
	var button: = Button.new()
	button.name = node_name
	button.position = rect.position
	button.size = rect.size
	button.tooltip_text = tip
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(callback)
	hud.add_child(button)

func _dock_button(parent: Node, text: String, callback: Callable, width: float, truck_font_size := 26) -> Button:
	var button: = _button(parent, text, callback, width)
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 18)
	if context.get("food_truck", false):
		PaperAction.style(button)
		button.add_theme_font_size_override("font_size",truck_font_size)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, DARK)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.accessibility_name = button.text
		var margin := button.get_theme_stylebox("normal").get_minimum_size().x
		var caption_width := button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
		button.custom_minimum_size.x = maxf(width,ceilf(caption_width + margin))
		return button
	for state in ["normal", "hover", "pressed"]:
		var box: = StyleBoxFlat.new()
		box.bg_color = Color.TRANSPARENT if state=="normal" else Color("fff0d75e" if state=="hover" else "ecd8b28a")
		box.set_corner_radius_all(5)
		box.set_content_margin_all(6)
		button.add_theme_stylebox_override(state, box)
	# Keep the chosen language readable. Narrow fixed Chinese widths used to
	# turn Ingredients/Recipes/Notebook into almost identical clipped labels.
	var ink_width := button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	button.custom_minimum_size.x=maxf(width,ceilf(ink_width)+16.0)
	button.tooltip_text=button.text
	var ink:=Color("fff4da")
	button.add_theme_color_override("font_outline_color",Color("3e2f28"))
	button.add_theme_constant_override("outline_size",3)
	for state:String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,ink)
	return button

func _route_audio(node:Node,bus:String)->void:
	if AudioServer.get_bus_index(bus)<0:return
	if node is AudioStreamPlayer:node.bus=bus
	for child in node.get_children():_route_audio(child,bus)

func _word(text:String)->String:
	return preload("res://modules/restaurant/ui/local_words.gd").english(text) if str(context.get("locale","zh"))=="en" else text

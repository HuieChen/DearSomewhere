extends Node
## One customer owns the conversation, basket, board, pan and plate until served.
## The street-facing view has no interactive working surface.
const PaperAction = preload("res://modules/restaurant/ui/paper_action.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Basket = preload("res://modules/restaurant/ui/truck_basket.gd")
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
const PlateInk = preload("res://modules/restaurant/world/plate_sauce.gd")
# Keep the action between the guest and the board, clear of the dialogue arrow.
const START_CENTER := Vector2(800,669)
const START_SIZE := Vector2(336,74)
var game: Node
var english := false
var phase := "order"
var front := Control.new()
var start: Button
var repeat: Button
var recipes: Button
var basket
var plate: Button
var heat_note := Label.new()
var _turn_target := 0
var _turn_axis := -1
var _season: Button
const PAN_NOTE := Rect2(26,786,384,68)
var _transfer_busy := false
var board_fills_pan := false
var order_tab:Button
var _return_to_dial := false
var ticket := Label.new()
var rack := GridContainer.new()
var pour_time := 0.0
var pour_cooldown := 0.0
var _order_text := ""
var _arrival := 0.0
var pours := preload("res://modules/restaurant/ui/pan_pours.gd").new()
var _spices: Dictionary = {}
var _pan_poses: Dictionary = {}
var _dish_home: Vector2
var _reply: Dictionary = {}
var _handoff: Tween

func _ready() -> void:
	name = "CounterService"
	english = game.context.get("locale","zh")=="en"
	var room = game.truck_room
	var w = game.world
	# Use the actual home transform at the stove. It is still a solid vessel
	# for the food, but has no worktop grip, transport or faucet interaction.
	w.set_controls_enabled(false)
	_dish_home = w.plate.center
	w.pan.faucet_on = false
	w.pan.move_to(w.pan.home_offset())
	w.pan.rigid.freeze = true
	w.pan.set_physics_process(false)
	w.pan.set_process_input(false)
	room.present_service_counter()
	# The cooking cameras paint the live equipment independently. Only the
	# actual plate and its decoration may appear at the serving window.
	for prop in w.get_children():
		if prop is CanvasItem and prop not in [w.plate,w._foods] and prop.get_script() != PlateInk:
			prop.hide()
	w.hide()
	game.hud.hide()
	game.layer.get_node("ShiftNote").hide()
	front.name = "GuestCounter"
	front.size = Vector2(1600,900)
	front.mouse_filter = Control.MOUSE_FILTER_STOP
	game.layer.add_child(front)
	game.layer.move_child(front,game.board_closeup.get_index())
	repeat = Button.new()
	repeat.name = "AskAgain"
	repeat.flat = true
	repeat.position = Vector2(636,211)
	repeat.size = Vector2(328,274)
	repeat.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	repeat.accessibility_name = "Repeat the order" if english else "再听一遍"
	for state in ["normal","pressed","hover","focus"]:
		repeat.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	repeat.pressed.connect(_order)
	front.add_child(repeat)
	# Use the clipped paper already hanging on the right of the service window.
	# Its lettering and curled edge lift together. The click target stays put.
	recipes = preload("res://modules/restaurant/ui/recipe_hook.gd").new()
	recipes.english = english
	recipes.pressed.connect(game._show_cookbook)
	front.add_child(recipes)
	recipes.hide()
	start = game._dock_button(front,"Start cooking" if english else "开始烹饪",shop,START_SIZE.x,40)
	PaperAction.style(start,false,true)
	start.name = "StartCooking"
	start.size = START_SIZE
	start.position = START_CENTER-start.size*.5
	start.hide()
	repeat.hide()
	_install_tools()
	var first:Dictionary = {}
	if not game._first_orders.is_empty():
		var day := int(game.context.get("campaign_day",1))
		first = game._first_orders[(day-1)%game._first_orders.size()]
	game.session.start_shift(first)
	_arrive()

func _install_ticket() -> void:
	# Pin the customer's own words to the existing shift paper. The slip is
	# outside its minimum size, so opening it never shifts a button or the dial.
	var paper:Control = game.layer.get_node("ShiftNote")
	paper.position = Vector2(267,12)
	paper.add_theme_stylebox_override("panel",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(25,4)))
	var row:HBoxContainer = game.clock_label.get_parent()
	row.add_theme_constant_override("separation",14)
	game.clock_label.add_theme_font_size_override("font_size",25)
	game.clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	order_tab = game._dock_button(row,"Order" if english else "看客单",_toggle_order,130,25)
	order_tab.name = "CheckOrder"
	order_tab.toggle_mode = true
	order_tab.custom_minimum_size.y = 48
	row.move_child(order_tab,0)
	ticket.name = "OrderSlip"
	ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticket.position = Vector2(0,58)
	ticket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticket.add_theme_font_override("font",UI.ACTION_FONT)
	ticket.add_theme_font_size_override("font_size",27)
	ticket.add_theme_color_override("font_color",UI.INK)
	ticket.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(26,16)))
	ticket.hide()
	order_tab.add_child(ticket)
	paper.hidden.connect(_fold_order)
	game.modal.visibility_changed.connect(_fold_order)
	# The host routes Escape before the kitchen receives a key event.
	# Remember the last working control across mouse and keyboard visits.
	get_viewport().gui_focus_changed.connect(_track_order_focus)

func _track_order_focus(control:Control) -> void:
	if control!=order_tab:
		_return_to_dial = phase=="pan" and control==game.pan_closeup.knob

func _toggle_order() -> void:
	if game.modal.visible or phase not in ["board","pan"] or pours.busy() or is_instance_valid(game.prep.rim_egg):
		_fold_order()
		return
	if order_tab.button_pressed:
		var words:String = game._word(_order_text)
		# Short orders leave the food visible. Longer ones can use the free
		# space up to the stove before wrapping onto the next line.
		var font := ticket.get_theme_font("font")
		var width := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,ticket.get_theme_font_size("font_size")).x
		var inset := ticket.get_theme_stylebox("normal").get_minimum_size().x
		# Give Label its final line width before it shapes the text. At its
		# initial zero width it would otherwise reserve one line per glyph.
		ticket.text = ""
		ticket.custom_minimum_size.x = clampf(ceilf(width+inset)+2,270,748)
		ticket.reset_size()
		ticket.text = words
		ticket.reset_size()
		ticket.show()
	else:
		_fold_order()
	game.world.audio.play_effect("paper",.35)

func _fold_order() -> void:
	var resume_dial := ticket.visible and _return_to_dial
	ticket.hide()
	order_tab.set_pressed_no_signal(false)
	if resume_dial and phase=="pan" and not game.modal.visible:
		var dial:Control = game.pan_closeup.knob
		if dial.is_visible_in_tree(): dial.grab_focus()

func _install_tools() -> void:
	_install_ticket()
	var board_view = game.board_closeup
	var lens = game.pan_closeup
	board_view.get_node("BoardBack").hide()
	var more:Button = board_view.get_node("BoardStock")
	more.position.y = 44
	more.text = "Basket" if english else "去菜篮"
	more.accessibility_name = more.text
	var transfer:Button = board_view.get_node("AddPrep")
	transfer.position.y = 111
	PaperAction.style(transfer,false,true)
	var look:Button = board_view.get_node("SwapView")
	look.position.y = 178
	look.text = "Oil / Pan" if english else "油和锅"
	look.accessibility_name = "Oil the pan" if english else "去锅里倒油"
	look.icon = Sprites.food("oil")
	look.expand_icon = true
	look.add_theme_constant_override("icon_max_width",34)
	lens.back.hide()
	var back_to_board:Button = lens.get_node("SwapView")
	back_to_board.position = lens.BACK_AT
	back_to_board.text = "Chop" if english else "回案板"
	back_to_board.accessibility_name = back_to_board.text
	# Food and water arrive from the board on the left. Seasoning
	# lives by the bottle. The finished plate has its own place above it.
	var to_pan:Button = lens.get_node("AddPrep")
	to_pan.position = Vector2(151,588)
	to_pan.size = Vector2(212,62)
	_season = lens.get_node("SeasonFromPan")
	var water:Button = game._dock_button(lens,"Hold to fill" if english else "按住加水",Callable(),212,27)
	water.name = "AddWater"
	water.position = Vector2(151,682)
	water.size = Vector2(212,62)
	lens.add_child(pours)
	pours.install(self,water)
	pours.drain.size = Vector2(112,62)
	lens.add_child(preload("res://modules/restaurant/ui/pan_smoke.gd").new())
	plate = game._dock_button(lens,"Plate up" if english else "去装盘",dish,232,30)
	plate.name = "PlateMeal"
	plate.position = Vector2(1210,62)
	plate.size = Vector2(232,74)
	plate.icon = Sprites.gear(1)
	plate.expand_icon = true
	plate.add_theme_constant_override("icon_max_width",58)
	plate.add_theme_constant_override("h_separation",12)
	PaperAction.style(plate,false,true)
	# The matching ceramic is already painted. Only the lettering needs ink.
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		plate.add_theme_color_override("icon_"+state+"_color",Color.WHITE)
	lens.hint.position=PAN_NOTE.position
	lens.hint.size=PAN_NOTE.size
	heat_note.name = "PanDoneness"
	heat_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_note.add_theme_font_override("font",UI.ACTION_FONT)
	heat_note.add_theme_font_size_override("font_size",26)
	heat_note.add_theme_color_override("font_color",UI.INK)
	heat_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heat_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heat_note.position = PAN_NOTE.position
	heat_note.size = PAN_NOTE.size
	heat_note.add_theme_stylebox_override("normal",UI.label_stock(Color("f7e6c6"),Vector2(9,4)))
	heat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heat_note.hide()
	lens.add_child(heat_note)
	# Keep the keyboard reminder under the setting, clear of the knob and pan.
	var hint := Label.new()
	hint.name = "HeatKeys"
	hint.position = Vector2(1130,838)
	hint.size = Vector2(392,45)
	hint.text = "↑ ↓  Heat    Home  Off" if english else "↑ ↓  调火    Home  关火"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_override("font",UI.ACTION_FONT)
	hint.add_theme_font_size_override("font_size",23)
	hint.add_theme_color_override("font_color",UI.INK)
	hint.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(8,2)))
	hint.hide()
	lens.add_child(hint)
	lens.knob.inline_help = true
	lens.knob.mouse_entered.connect(func(): hint.visible = lens.knob.enabled)
	lens.knob.mouse_exited.connect(hint.hide)
	lens.hidden.connect(hint.hide)
	rack.name = "SpiceRack"
	# Keep all fourteen jars between the plating button and the heat dial.
	rack.position = pours.RACK_AT
	rack.columns = 5
	rack.draw.connect(pours.draw_shelves)
	rack.add_theme_constant_override("h_separation",6)
	rack.add_theme_constant_override("v_separation",6)
	rack.hide()
	lens.add_child(rack)
	lens.move_child(_season,-1)
	rack.item_rect_changed.connect(_seat_rack_tab)
	rack.visibility_changed.connect(_set_season_tab)
	_set_season_tab()
	for id:String in Sprites.RACK:
		_spice_button(game._definition(id))

func _seat_rack_tab() -> void:
	if not rack.visible: return
	# The last shelf has four bottles. Follow the free fifth position,
	# even when the stove is flooded and the shelf moves.
	var gap := Vector2(rack.get_theme_constant("h_separation"),rack.get_theme_constant("v_separation"))
	_season.position = rack.position+(pours.JAR_SIZE+gap)*Vector2(4,2)

func _set_season_tab() -> void:
	_season.text = ("Hide" if english else "收起") if rack.visible else ("Season" if english else "调味料")
	PaperAction.style(_season,rack.visible)
	_season.add_theme_font_size_override("font_size",22 if rack.visible else 28)
	_season.custom_minimum_size = pours.JAR_SIZE if rack.visible else Vector2(182,62)
	_season.size = _season.custom_minimum_size
	if rack.visible:
		_seat_rack_tab()
	else:
		_season.position = Vector2(1360,225)
	_season.accessibility_name = _season.text

# Only one piece of stationery below the towel. Give turn warnings
# precedence over advisory hints while the food is still on the heat.
func show_pan_note() -> void:
	if phase!="pan":return
	var hint:Label=game.pan_closeup.hint
	if _turn_target!=0:hint.hide()
	heat_note.visible = not hint.visible and not heat_note.text.is_empty()

func _arrive() -> void:
	if game.session.current_customer.is_empty():
		game._settle()
		return
	phase = "arrival"
	front.show()
	start.hide()
	repeat.hide()
	recipes.hide()
	game.last_customer = str(game.session.current_customer.id)
	game.world.set_customer(game.session.current_customer)
	game.truck_room.refresh_guest()
	var guest = game.truck_room.window_guest
	guest.modulate.a = 0
	var tween := create_tween()
	tween.tween_property(guest,"modulate:a",1.0,.22)
	_arrival = .40
	# The window guest is known now. Start the matching full-size portrait
	# during the existing entrance, without delaying the order or input.
	var portrait := preload("res://modules/restaurant/domain/truck_guests.gd").portrait(game.last_customer)
	if portrait.begins_with("supplied/"):
		preload("res://scripts/rebuild/supplied_character_art.gd").prepare_portrait(portrait.trim_prefix("supplied/"))
	elif not portrait.is_empty():
		preload("res://scripts/rebuild/authored_dialogue_art.gd").prepare_cast(portrait)

func _order() -> void:
	if game.modal.visible or phase not in ["arrival","ready"]: return
	phase = "order"
	start.hide()
	repeat.hide()
	recipes.hide()
	var guest:Dictionary = game.session.current_customer
	guest.preferences_known = true
	_order_text = str(guest.get("quote",guest.get("today_story","")))
	if guest.has("ordered_recipe"):
		_order_text = game.GuestRequests.conversation(guest,1)
	var talk = game._open_guest_dialogue("counter_order",guest.id,guest.name,_order_text)
	talk.advanced.connect(talk.finish)

func resume() -> void:
	var w = game.world
	if phase == "order":
		phase = "ready"
		front.show()
		start.show()
		repeat.show()
		recipes.show()
	elif phase == "feedback":
		phase = "next"
		pours.added_water=false
		front.show()
		w.hide()
		for child in w._foods.get_children():
			if child.get_meta("is_container",false): game._store_body(child)
		w.clear_workspace()
		w.plate.center = _dish_home
		w.plate._sync()
		game._food_by_physics.clear()
		game._pending_serve_result.clear()
		game._pending_serve_letter = -1
		game._stock.clear()
		game.session.first_dish_pending = false
		game.truck_room.refresh()
		game.last_customer = ""
		w.set_customer({})
		_arrival = .7
	elif phase == "plate":
		if w.plated:
			game._return_broth_to_pan()
			# Keep the food, its thermal history and its place without another drop.
			for body in w._foods.get_children():
				if not body.get_meta("plated",false) or not _pan_poses.has(body.get_instance_id()): continue
				body.transform = _pan_poses[body.get_instance_id()]
				# Publish each pose while the whole batch is still frozen. A plate
				# anchor must never be the start of a live sweep back to the pan.
				body.force_update_transform()
				body.linear_velocity = Vector2.ZERO
				body.angular_velocity = 0.0
				body.set_meta("container_location","pan")
				body.set_meta("plated",false)
				body.reset_physics_interpolation()
			w._update_plated_flag()
			_pan_poses.clear()
		pan()
		return
	elif phase == "board":
		board()
		return
	elif phase == "pan":
		pan(true)
		return
	w.set_controls_enabled(false)

# Assemble the empty basket behind the guest, without choosing any food
# or taking focus. The stock and order are read afresh on every open.
func _prepare_basket() -> void:
	if is_instance_valid(basket): return
	basket = Basket.new()
	basket.game = game
	basket.hide()
	game.layer.add_child(basket)
	game.layer.move_child(basket,game.modal.get_index())
	basket.stocked.connect(_unpack)

func shop() -> void:
	if game.modal.visible or phase not in ["board","ready"]: return
	if not game.prep.pending.is_empty() or game.prep._settling>0: return
	if game.session.heating: game._change_heat("off")
	phase = "basket"
	game.board_closeup.leave()
	game.world.set_controls_enabled(false)
	front.hide()
	_prepare_basket()
	basket.open()
	game.world.audio.play_effect("paper",.42)

func _unpack(ids:Array) -> void:
	if phase!="basket" or game.modal.visible: return
	var w = game.world
	var any_food :bool = not game.prep.batches().is_empty() or not game.session.dish.is_empty()
	for id:String in ids:
		var def:Dictionary = game._definition(id)
		if not def.is_empty() and w.get_dispense_mode(def).is_empty() and game._stock.get(id,true): any_food = true
	if not any_food: return
	w.set_controls_enabled(false,true)
	for id:String in ids:
		var def:Dictionary = game._definition(id)
		if def.is_empty() or not game._stock.get(id,true) or id in game.Session.BLOCKED_INGREDIENT_IDS: continue
		if not w.get_dispense_mode(def).is_empty():
			_spice_button(def)
			_bottle(id)
			continue
		if w.spawn_ingredient(def):
			game._stock[id] = false
			if game.truck_room.buttons.has(id) and id not in Basket.SHELF:
				w.fit_stock_ingredient(game.truck_room.stock_paint(id))
			game.prep.place_held()
	basket.hide()
	board()

# During transfer, a second click must not be advertised as another batch.
# Refresh on camera changes and after landing, without polling the food list.
func _sync_transfer() -> void:
	_transfer_busy = not game.prep.pending.is_empty() or game.prep._settling>0
	var has_food:bool = not _transfer_busy and not game.prep.batches().is_empty()
	board_fills_pan = has_food and game.prep.space_after_draining()<=.001
	var from_board:Button = game.board_closeup.get_node("AddPrep")
	var from_pan:Button = game.pan_closeup.get_node("AddPrep")
	from_board.disabled = not has_food
	from_pan.disabled = _transfer_busy
	if has_food:
		from_pan.text = "Add to pan" if english else "备菜下锅"
	elif _transfer_busy:
		from_pan.text = "Adding…" if english else "下锅中…"
	else:
		from_pan.text = "Basket" if english else "去菜篮"
	from_pan.accessibility_name = from_pan.text

func board() -> void:
	if game.modal.visible or phase not in ["board","basket","pan"]: return
	if not game.prep.pending.is_empty() or game.prep._settling>0: return
	game.world.pan.displace_excess()
	_close_rack()
	if game.session.heating: game._change_heat("off")
	game.pan_closeup.leave(true)
	phase = "board"
	game.board_closeup.enter()
	_sync_transfer()

func pan(resuming := false) -> void:
	if game.modal.visible or phase not in ["board","pan","plate"]: return
	game.board_closeup.leave()
	phase = "pan"
	_sync_transfer()
	game.pan_closeup.enter(resuming)
	pours.refresh()
	plate.disabled = not _can_plate()
	refresh_heat_note()

# Use the same per-piece test as the meal review. A hot neighbour
# cannot tell the player whether the inside of a mushroom has cooked.
func raw_note() -> String:
	for item: Dictionary in game.session.dish:
		var id := str(item.get("id",""))
		if game.session._catalog.get(id,{}).get("needs_cook",false) and not game.Session.Thermal.is_cooked(item):
			var food: String = game.ingredient_label(id)
			return ("%s still raw" if english else "%s还没熟") % food
	return ""

# Describe only an unambiguous edge of the group, in the player's view.
# The side-on physics bodies can be stacked while the overhead slices are apart.
# On a diagonal, the neighbour's toss can briefly make the vertical gap
# larger. Keep a clear direction for the same piece through that arc.
static func _direction_axis(delta:Vector2, previous:int) -> int:
	var gap := delta.abs()
	if maxf(gap.x,gap.y)<42.0: return -1
	if previous>=0 and gap[previous]>=maxf(42.0,gap[1-previous]*.68):
		return previous
	return Vector2.AXIS_X if gap.x>=gap.y else Vector2.AXIS_Y

func _turn_location(target: int) -> String:
	var pieces: Dictionary = game.pan_closeup.pieces
	var bounds: Rect2 = pieces.get(target, {}).get("bounds", Rect2())
	if not bounds.has_area() or pieces.size()<2: return ""
	var others := Rect2()
	var found := false
	var kind: String = str(pieces[target].body.get_meta("id",""))
	var unique := true
	for key in pieces:
		if key==target: continue
		var part: Dictionary = pieces[key]
		var body = part.body
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.has_meta("liquid_state"): continue
		if not body.get_meta("enrolled",false) or body.get_meta("plated",false): continue
		var rect: Rect2 = part.get("bounds",Rect2())
		if not rect.has_area(): continue
		if body.get_meta("id","")==kind: unique=false
		others = others.expand(rect.get_center()) if found else Rect2(rect.get_center(),Vector2.ZERO)
		found = true
	if not found: return ""
	if unique:
		var food: String = game.ingredient_label(kind)
		if not food.is_empty() and food.length()<=(11 if english else 6): return "the "+food.to_lower() if english else food
	var at := bounds.get_center()
	var delta := at-at.clamp(others.position,others.end)
	_turn_axis = _direction_axis(delta,_turn_axis)
	if _turn_axis<0: return ""
	if _turn_axis==Vector2.AXIS_X:
		if delta.x<0: return "the left piece" if english else "左边那片"
		return "the right piece" if english else "右边那片"
	if delta.y<0: return "the top piece" if english else "上方那片"
	return "the bottom piece" if english else "下方那片"

func _turn_note(urgent: bool) -> String:
	var where := _turn_location(_turn_target)
	if not where.is_empty():
		if english:
			return ("Flip %s now!" if urgent else "Flip %s") % where
		if urgent: return "%s要焦了，快翻面" % where
		if game.pan_closeup._keep_grip: return "%s，点一下翻面" % where
		return "拿铲翻一下%s" % where
	if urgent: return "Flip now or it'll burn!" if english else "快翻面，底下要糊了！"
	return "Golden. Flick up to flip." if english else "底下煎黄了，往上挑翻面"

func refresh_heat_note() -> void:
	if phase!="pan": return
	var note := ""
	var cooked := false
	var scorched := false
	var risk := 0.0
	var previous_risk := 0.0
	var target := 0
	var frying: bool = game.session.heating and game.world.pan.water_ml < 80.0 and game.world.reactions.pan_c>102.0
	for item: Dictionary in game.session.dish:
		if item.has("liquid_state"): continue
		if game.Session.Thermal.is_scorched(item):
			scorched = true
		elif frying and not item.get("off_heat",false):
			var key := int(item.get("physics_id",0))
			var body = game._food_by_physics.get(key)
			if is_instance_valid(body) and not body.get("turning"):
				var load_now: float = game.Session.Thermal.turn_risk(item.get("thermal",{}))
				# Residual heat can outlast contact or a solid face. Neither
				# a lifted slice nor tomato pulp can be flipped here.
				if load_now>=game.Session.Thermal.TURN_SOON and body.get_meta("on_hot_metal",false) and body.holds_shape_for_turn():
					if key==_turn_target: previous_risk=load_now
					if load_now>risk:
						target=key
						risk=load_now
		if game.session._catalog.get(item.get("id",""),{}).get("needs_cook",false):
			cooked = true
	# Don't bounce between two equally hot slices. A flip, a lift or a
	# higher warning level always releases the previous target immediately.
	var urgent: bool = risk>=game.Session.Thermal.TURN_NOW
	if previous_risk>0 and risk-previous_risk<=.04 and (not urgent or previous_risk>=game.Session.Thermal.TURN_NOW):
		target=_turn_target
	if target!=_turn_target: _turn_axis=-1
	_turn_target=target
	if target!=0:
		note = _turn_note(urgent)
	elif scorched:
		note = ("Burnt" if english else "煎糊了") if frying else ("Burnt" if english else "已经煎糊了")
	var ink: Color = Color("852f1a") if scorched or urgent else UI.INK
	if heat_note.get_theme_color("font_color")!=ink:
		heat_note.add_theme_color_override("font_color",ink)
	if note.is_empty() and cooked:
		note = raw_note()
		if note.is_empty(): note = "Cooked through" if english else "熟透了"
	if note.is_empty() and game.world.pan.water_ml >= game.GuestRequests.SOUP_TASTE_ML:
		if game.world.pan.water_heat < game.GuestRequests.WARM_C:
			note = "Broth still cold" if english else "汤还没热"
		else:
			note = "Broth is warm" if english else "汤热了"
	heat_note.text = note
	show_pan_note()

func _can_plate() -> bool:
	if not game.prep.pending.is_empty() or game.prep._settling>0 or pour_cooldown>0: return false
	return game.session.dish.any(func(d):return not d.has("liquid_state"))

func dish() -> void:
	# Multiple press and release events may reach the same display frame.
	if phase!="pan" or game.modal.visible or not _can_plate(): return
	_close_rack()
	if game.session.heating: game._change_heat("off")
	phase = "plate"
	for id:String in ["ketchup","mayonnaise","mustard","chili_sauce","soy_sauce","honey","sesame_oil","vinegar","salt","pepper","cumin","curry"]:
		_bottle(id)
	# Serve the actual remaining broth once, before placing the solid portions.
	# Returning to the stove transfers this same liquid back to the pan.
	var soup:bool = pours.added_water and game.world.pan.water_ml>.001
	game.session.presentation["vessel"] = "bowl" if soup else "plate"
	game._show_plating()
	if soup: game._transfer_broth_to_bowl(750.0)
	var all_food: Array = []
	for b in game.world._foods.get_children():
		if b.get_meta("enrolled",false) and not b.is_queued_for_deletion():
			_pan_poses[b.get_instance_id()] = b.pan_rest_pose() if b.has_method("pan_rest_pose") else b.transform
			all_food.append(b)
	if not all_food.is_empty(): game._plate_bodies(all_food)

func finish_shift() -> void:
	phase = "settled"
	front.hide()
	_close_rack()
	if is_instance_valid(basket):
		basket.cancel_drag()
		basket.hide()
	game.world.hide()
	game.truck_room.window_guest.hide()
	_fold_order()

func expired(guest: Dictionary) -> void:
	game.session.clear_dish()
	game.world.set_cooking(false)
	game.prep.cancel()
	_close_rack()
	served({"customer_id":guest.id,"customer":guest.name,
		"feedback":guest.get("leave_quote","I'll come back later." if english else "我晚点再来吧。")})

func served(result:Dictionary) -> void:
	phase = "feedback"
	_pan_poses.clear()
	front.show()
	start.hide()
	repeat.hide()
	recipes.hide()
	_reply = result
	if result.has("dish"):
		# The plate and its actual portions sit on the front sill for the handoff.
		# Their centre is independent of the small spare space beside the sink.
		game.modal.hide()
		game._modal_kind = ""
		game.world.plate_presentation = result.dish.presentation
		game.world.plate.move_to(Vector2(847,661))
		for body in game.world._foods.get_children():
			body.visible = body.get_meta("plated",false) and not body.is_queued_for_deletion()
		game.world.show()
		_handoff = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_handoff.tween_method(game.world.plate.move_to,Vector2(847,661),Vector2(847,635),.26)
		_handoff.tween_interval(.31)
		_handoff.tween_callback(_open_reply)
	else: _open_reply()

func _open_reply() -> void:
	if phase!="feedback" or _reply.is_empty(): return
	var result := _reply
	_reply = {}
	var talk = game._open_guest_dialogue("counter_feedback",str(result.customer_id),str(result.customer),str(result.feedback))
	talk.advanced.connect(talk.finish)

# A single back gesture belongs to the topmost layer. In particular a
# right click on the pan behind the shelf must not also leave the stove.
func _dismiss_worktop_layer() -> bool:
	if ticket.visible:
		_fold_order()
		return true
	if phase!="pan": return false
	if pours.cancel(): return true
	if not rack.visible: return false
	rack.hide()
	return true

func request_close() -> bool:
	if phase=="feedback" and not _reply.is_empty():
		if _handoff: _handoff.kill()
		_open_reply()
		return true
	if game.modal.visible:
		if game._modal_kind in ["pause","cookbook","recipe_editor","recipe"]:
			game._close_modal()
			return true
		if game._modal_kind in ["counter_order","counter_feedback"]:
			var talk = game.modal.get_node_or_null("GuestConversation")
			if is_instance_valid(talk): talk.finish()
			return true
		return false
	if _dismiss_worktop_layer(): return true
	if phase=="basket" and is_instance_valid(basket) and basket.cancel_drag(): return true
	if game.prep.cancel(): return true
	if phase=="board" and game.board_closeup._armed:
		game.board_closeup.stop_gesture()
		return true
	if phase=="pan" and game.pan_closeup.cancel_turner(): return true
	if phase=="pan": game.world.audio.ui_dispense_mode = ""
	game._show_pause()
	return true

func _spice_button(item:Dictionary) -> void:
	if item.is_empty() or _spices.has(item.id): return
	var id := str(item.id)
	var button := Button.new()
	button.name = "Season_"+id
	button.custom_minimum_size = pours.JAR_SIZE
	PaperAction.style(button)
	button.accessibility_name = game.ingredient_label(id)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rack.add_child(button)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = Sprites.food(id)
	art.size = pours.JAR_SIZE-Vector2(6,5)
	art.position = Vector2(3,3)
	art.pivot_offset = art.size*.5
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
	_spices[id] = art
	pours.attach(button,art,id)

func _bottle(id:String) -> RigidBody2D:
	var body:RigidBody2D = game._plating_bottle(id)
	if body: return body
	var item:Dictionary = game._definition(id)
	if game.world.get_dispense_mode(item).is_empty(): return null
	if is_instance_valid(game._stock_bodies.get(id)):
		body = game._stock_bodies[id]
		body.reparent(game.world._foods)
		game._stock_bodies.erase(id)
	else:
		body = game.world.make_rack_bottle(item)
	if is_instance_valid(body):
		game._stock[id] = false
	return body

func season(for_plate:bool) -> void:
	if for_plate or phase!="pan" or game.modal.visible: return
	if is_instance_valid(game.prep.rim_egg): return
	game.pan_closeup.stop_gesture()
	pours.cancel()
	rack.visible = not rack.visible
	pours.refresh()
	game.world.audio.play_effect("paper",.42)

func _close_rack() -> void:
	pours.cancel()
	rack.hide()
	if pour_time>0:
		game.world.audio.ui_dispense_mode = ""
		pour_time = 0

func _pour(id:String, at:Vector2, measured:bool) -> bool:
	if phase!="pan" or game.modal.visible: return false
	var w = game.world
	var bottle := _bottle(id)
	if not bottle: return false
	var item:Dictionary = bottle.get_meta("definition")
	if w.lid.covered or not w.get_meta("closeup_live",false) or not w.pan.on_stove() or not w.simulation_running:return false
	var dose:=minf(float(item.get("dispense_mass",.012))*1000.0,12.0)
	if measured:dose*=.4
	# A refillable rack. Only the part that fits reaches the dish. Leave
	# displacement for cuts already queued on the board or in flight.
	var room:float = w.pan_free_ml()
	var admitted:=clampf(minf(room,game.prep.space_after_draining()),0.0,dose)
	if admitted<=.001: admitted=0.0
	# Reserved space is still air. Only a physically full pan can spill.
	var poured:=dose if room<=admitted+.001 else admitted
	if poured<=.001:
		game.pan_closeup.note("给案板上的菜留点位置。","Leave room for the food.")
		return false
	var remaining:=float(bottle.get_meta("remaining_ml",0.0))
	if remaining<poured:
		bottle.set_meta("remaining_ml",maxf(poured,float(item.get("container_ml",240.0))))
	if admitted>0.0:
		var portion:RigidBody2D=w._dispense_seasoning(admitted,bottle)
		if not is_instance_valid(portion):
			bottle.set_meta("remaining_ml",remaining)
			return false
		game.pan_closeup.aim_portion(portion,at)
	var excess:=poured-admitted
	if excess>.001:
		# The world only charges for what entered the pan.
		bottle.set_meta("remaining_ml",maxf(0.0,float(bottle.get_meta("remaining_ml"))-excess))
		bottle.refresh_response()
		var tint:=Color.from_string(str(item.get("color","dca33a")),Color("dca33a"))
		game.pan_closeup._spill.add_seasoning(excess,tint)
	if pour_time<=0:
		w.audio.play_seasoning_contact(id,w.get_dispense_mode(item),true)
	pour_time = .24
	pour_cooldown = .32
	w.audio.ui_dispense_id = id
	w.audio.ui_dispense_mode = w.get_dispense_mode(item)
	w.audio.ui_pressure = .85
	game.pan_closeup._splash = .7
	return true

func _input(event:InputEvent) -> void:
	if phase not in ["board","pan"] or game.modal.visible: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if _dismiss_worktop_layer(): get_viewport().set_input_as_handled()
		return
	if ticket.visible:
		# A press on the paper belongs to the paper. Outside it the first
		# press can still start a cut, turn the knife or move the spatula.
		if event is InputEventMouseButton and event.pressed and not order_tab.get_global_rect().has_point(event.position):
			if ticket.get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
				if event.button_index!=MOUSE_BUTTON_LEFT: return
			_fold_order()
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
				# Close the paper before Space can put the knife or turner away.
				_fold_order()
				get_viewport().set_input_as_handled()
				return
			if event.keycode!=KEY_ESCAPE: _fold_order()
	if not event is InputEventKey or phase!="pan" or event.echo: return
	if event.pressed and event.keycode in [KEY_HOME,KEY_UP,KEY_DOWN] and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
		var dial:Control = game.pan_closeup.knob
		if dial.is_visible_in_tree() and game.pan_closeup.knob.enabled and (event.keycode==KEY_HOME or get_viewport().gui_get_hovered_control()==dial):
			# Let the real dial handle the printed shortcuts even after a click on the slip.
			dial.grab_focus()
	if event.keycode!=KEY_W: return
	if not event.pressed:
		if not pours.keyboard_tap: return
		pours._stop_water()
	elif event.ctrl_pressed or event.meta_pressed or event.alt_pressed or pours.busy() or is_instance_valid(game.prep.rim_egg):
		return
	else:
		pours._start_water(1,true)
	get_viewport().set_input_as_handled()

func _process(delta:float) -> void:
	if phase == "order" and game.modal.visible:
		if not is_instance_valid(basket):
			_prepare_basket()
		else:
			basket.prepare_next_item()
	if game.modal.visible:
		pours.cancel()
		return
	pours.drain_spill(delta)
	if phase in ["arrival","next"]:
		_arrival -= delta
		if _arrival<=0:
			if phase=="next":
				if game.session._queue.is_empty(): game.session._rebuild_queue()
				game.session._arrive()
				_arrive()
			else: _order()
		return
	pour_cooldown = maxf(0,pour_cooldown-delta)
	if phase in ["board","pan"] and game.world.pan.water_ml<=.001: pours.added_water=false
	if phase=="board" and game.world.pan.rim_water_ml>.0001:
		# Switching views closes the tap. Only displaced broth drains off the lip.
		game.world.pan.advance_water(delta)
	if phase!="pan": return
	var w = game.world
	w.pan.advance_water(delta)
	if _transfer_busy != (not game.prep.pending.is_empty() or game.prep._settling>0):
		_sync_transfer()
	pours.advance(delta)
	if pour_time>0:
		pour_time -= delta
		if pour_time<=0: w.audio.ui_dispense_mode = ""
	plate.disabled = not _can_plate() or pours.busy()

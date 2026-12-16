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
var basket
var plate: Button
var heat_note := Label.new()
var rack := GridContainer.new()
var pour_time := 0.0
var pour_cooldown := 0.0
var _order_text := ""
var _arrival := 0.0
var _water_left := 0.0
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
	start = game._dock_button(front,"Start cooking" if english else "开始烹饪",shop,START_SIZE.x,40)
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

func _install_tools() -> void:
	var board_view = game.board_closeup
	var lens = game.pan_closeup
	board_view.get_node("BoardBack").hide()
	var more:Button = board_view.get_node("BoardStock")
	more.position.y = 44
	more.text = "Basket" if english else "去菜篮"
	more.accessibility_name = more.text
	board_view.get_node("AddPrep").position.y = 111
	board_view.get_node("SwapView").position.y = 178
	lens.back.hide()
	var back_to_board:Button = lens.get_node("SwapView")
	back_to_board.position = lens.BACK_AT
	back_to_board.text = "Chop" if english else "回案板"
	back_to_board.accessibility_name = back_to_board.text
	lens.get_node("SeasonFromPan").position = lens.PAN_ACTIONS_AT
	lens.get_node("AddPrep").position = lens.PAN_ACTIONS_AT+lens.PAN_ACTION_STEP
	var water:Button = game._dock_button(lens,"Add water" if english else "加水",water_in,194)
	water.name = "AddWater"
	water.position = lens.PAN_ACTIONS_AT+lens.PAN_ACTION_STEP*2
	plate = game._dock_button(lens,"Plate up" if english else "装盘",dish,224,32)
	plate.name = "PlateMeal"
	plate.position = Vector2(1214,82)
	plate.size.y = 68
	PaperAction.style(plate,false,true)
	heat_note.name = "PanDoneness"
	heat_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_note.add_theme_font_override("font",UI.ACTION_FONT)
	heat_note.add_theme_font_size_override("font_size",26)
	heat_note.add_theme_color_override("font_color",UI.INK)
	heat_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heat_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heat_note.position = Vector2(1080,12)
	heat_note.size = Vector2(406,62)
	heat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heat_note.hide()
	lens.add_child(heat_note)
	rack.name = "SpiceRack"
	# Keep all fourteen jars between the plating button and the heat dial.
	rack.position = Vector2(1180,162)
	rack.columns = 4
	rack.add_theme_constant_override("h_separation",8)
	rack.add_theme_constant_override("v_separation",4)
	rack.hide()
	lens.add_child(rack)
	for id:String in ["oil","salt","pepper","soy_sauce","sesame_oil","vinegar","sugar","cumin","ketchup","mayonnaise","mustard","chili_sauce","curry","honey"]:
		_spice_button(game._definition(id))

func _arrive() -> void:
	if game.session.current_customer.is_empty():
		game._settle()
		return
	phase = "arrival"
	front.show()
	start.hide()
	repeat.hide()
	game.last_customer = str(game.session.current_customer.id)
	game.world.set_customer(game.session.current_customer)
	game.truck_room.refresh_guest()
	var guest = game.truck_room.window_guest
	guest.modulate.a = 0
	var tween := create_tween()
	tween.tween_property(guest,"modulate:a",1.0,.22)
	_arrival = .40

func _order() -> void:
	if game.modal.visible or phase not in ["arrival","ready"]: return
	phase = "order"
	start.hide()
	repeat.hide()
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
	elif phase == "feedback":
		phase = "next"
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
		pan()
		return
	w.set_controls_enabled(false)

func shop() -> void:
	if game.modal.visible or phase not in ["board","ready"]: return
	if not game.prep.pending.is_empty() or game.prep._settling>0: return
	if game.session.heating: game._change_heat("off")
	phase = "basket"
	game.board_closeup.leave()
	game.world.set_controls_enabled(false)
	front.hide()
	if not is_instance_valid(basket):
		basket = Basket.new()
		basket.game = game
		game.layer.add_child(basket)
		game.layer.move_child(basket,game.modal.get_index())
		basket.stocked.connect(_unpack)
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

func board() -> void:
	if game.modal.visible or phase not in ["board","basket","pan"]: return
	if not game.prep.pending.is_empty() or game.prep._settling>0: return
	# Add water is one measured dose. Finish it before switching away
	# from the pan, even when the board is opened mid-stream.
	if _water_left>0:
		_add_water(_water_left)
		game.world.pan.displace_excess()
	_close_rack()
	if game.session.heating: game._change_heat("off")
	game.pan_closeup.leave(true)
	phase = "board"
	game.board_closeup.enter()

func pan() -> void:
	if game.modal.visible or phase not in ["board","pan","plate"]: return
	game.board_closeup.leave()
	phase = "pan"
	game.pan_closeup.enter()
	if _water_left>0 and pour_time>0: game.world.audio.ui_dispense_mode = "pour"
	plate.disabled = not _can_plate()

# Use the same per-piece test as the meal review. A hot neighbour
# cannot tell the player whether the inside of a mushroom has cooked.
func raw_note() -> String:
	for item: Dictionary in game.session.dish:
		var id := str(item.get("id",""))
		if game.session._catalog.get(id,{}).get("needs_cook",false) and not game.Session.Thermal.is_cooked(item):
			var food: String = game.ingredient_label(id)
			return ("%s still raw" if english else "%s还没熟") % food
	return ""

func refresh_heat_note() -> void:
	if phase!="pan": return
	var note := ""
	var cooked := false
	var scorched := false
	var risk := 0.0
	var frying: bool = game.session.heating and game.world.pan.water_ml < 80.0 and game.world.reactions.pan_c>102.0
	for item: Dictionary in game.session.dish:
		if item.has("liquid_state"): continue
		if game.Session.Thermal.is_scorched(item):
			scorched = true
		elif frying and not item.get("off_heat",false):
			var body = game._food_by_physics.get(int(item.get("physics_id",0)))
			if is_instance_valid(body) and not body.get("turning"):
				risk = maxf(risk,game.Session.Thermal.turn_risk(item.get("thermal",{})))
		if game.session._catalog.get(item.get("id",""),{}).get("needs_cook",false):
			cooked = true
	# Keep the pan's one status line. The hottest unburnt underside takes
	# priority, even if another piece has already been lost.
	if risk>=game.Session.Thermal.TURN_NOW:
		note = "Flip now or it'll burn!" if english else "快翻面，底下要糊了！"
	elif risk>=game.Session.Thermal.TURN_SOON:
		note = "Flip up to avoid burning" if english else "用铲往上挑，翻面防焦"
	elif scorched:
		note = ("Burnt. Turn off heat" if english else "煎糊了，先关火") if frying else ("Burnt" if english else "已经煎糊了")
	var ink: Color = Color("852f1a") if scorched or risk>=game.Session.Thermal.TURN_NOW else UI.INK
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
	heat_note.visible = not note.is_empty()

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
	game._show_plating()
	var all_food: Array = []
	for b in game.world._foods.get_children():
		if b.get_meta("enrolled",false) and not b.is_queued_for_deletion():
			_pan_poses[b.get_instance_id()] = b.pan_rest_pose() if b.has_method("pan_rest_pose") else b.transform
			all_food.append(b)
	if not all_food.is_empty(): game._plate_bodies(all_food)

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

func request_close() -> bool:
	if phase=="feedback" and not _reply.is_empty():
		if _handoff: _handoff.kill()
		_open_reply()
		return true
	if game.modal.visible:
		if game._modal_kind=="pause":
			game._close_modal()
			return true
		if game._modal_kind in ["counter_order","counter_feedback"]:
			var talk = game.modal.get_node_or_null("GuestConversation")
			if is_instance_valid(talk): talk.finish()
			return true
		return false
	if phase=="basket" and is_instance_valid(basket) and basket.cancel_drag(): return true
	if phase=="pan" and rack.visible:
		rack.hide()
		return true
	if game.prep.cancel(): return true
	if phase=="board" and game.board_closeup._armed:
		game.board_closeup.stop_gesture()
		return true
	if phase=="pan" and game.pan_closeup.cancel_turner(): return true
	# The modal stops the stream clock. Mute the sound without discarding
	# the remainder of this order's water or issuing another full dose.
	if phase=="pan": game.world.audio.ui_dispense_mode = ""
	game._show_pause()
	return true

func _spice_button(item:Dictionary) -> void:
	if item.is_empty() or _spices.has(item.id): return
	var id := str(item.id)
	var button := Button.new()
	button.name = "Season_"+id
	button.custom_minimum_size = Vector2(90,90)
	PaperAction.style(button)
	button.tooltip_text = game.ingredient_label(id)
	button.accessibility_name = button.tooltip_text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_pour.bind(id))
	rack.add_child(button)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = Sprites.food(id)
	art.size = Vector2(82,82)
	art.position = Vector2(4,4)
	art.pivot_offset = art.size*.5
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
	_spices[id] = art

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
	if game.prep.cancel(): return
	game.pan_closeup.stop_gesture()
	rack.visible = not rack.visible
	game.world.audio.play_effect("paper",.42)

func _close_rack() -> void:
	rack.hide()
	_water_left = 0
	if pour_time>0:
		game.world.audio.ui_dispense_mode = ""
		pour_time = 0

func _pour(id:String) -> void:
	if pour_cooldown>0 or not rack.is_visible_in_tree(): return
	var w = game.world
	var bottle := _bottle(id)
	if not bottle: return
	var item:Dictionary = bottle.get_meta("definition")
	var dose := minf(float(item.get("dispense_mass",.012))*1000.0,12.0)
	var portion:RigidBody2D = w._dispense_seasoning(dose,bottle)
	if not is_instance_valid(portion):
		game.pan_closeup.note("加不进去了。","No more room.")
		return
	pour_time = .37
	pour_cooldown = .53
	w.audio.ui_dispense_id = id
	w.audio.ui_dispense_mode = w.get_dispense_mode(item)
	w.audio.ui_pressure = .85
	var art:TextureRect = _spices[id]
	var tween := art.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(art,"rotation",-.58,.1)
	tween.tween_property(art,"rotation",0,.20)
	var label:String = game.ingredient_label(id)
	game.pan_closeup.note(label,label)
	game.pan_closeup._splash = .7

func water_in() -> void:
	if phase!="pan" or _water_left>0 or game.modal.visible or pour_cooldown>0: return
	_close_rack()
	var w = game.world
	# One measure leaves the cup. The pan (including food displacement)
	# decides what stays and what reaches the lip.
	_water_left = 120.0
	w.audio.play_effect("drop_water",.72)
	w.audio.ui_dispense_id = "water"
	w.audio.ui_dispense_mode = "pour"
	w.audio.ui_pressure = .95
	pour_time = .5
	pour_cooldown = .55

func _process(delta:float) -> void:
	if game.modal.visible: return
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
	if phase=="board" and game.world.pan.rim_water_ml>.0001:
		# The board can open during a pour. Finish draining that measure
		# while the camera is away, without starting a second pour.
		game.world.pan.advance_water(delta)
	if phase!="pan": return
	var w = game.world
	var pouring := _water_left>0
	if pouring: _add_water(delta*240)
	w.pan.advance_water(delta)
	if pouring and _water_left<=0:
		if w.pan_free_ml()<.01:
			game.pan_closeup.note("锅满了。","Pan full.")
		else:
			var ml := roundi(w.pan.water_ml)
			game.pan_closeup.note("水 %d 毫升"%ml,"Water · %d ml"%ml)
	if pour_time>0:
		pour_time -= delta
		if pour_time<=0: w.audio.ui_dispense_mode = ""
	plate.disabled = not _can_plate()
	if game.pan_closeup.has_node("PreparedPortions"): rack.hide()

func _add_water(limit:float) -> void:
	var amount := minf(_water_left,limit)
	if amount<=0: return
	var pot = game.world.pan
	pot.water_heat = (pot.water_heat*pot.water_ml+22*amount)/(pot.water_ml+amount)
	pot.water_input_ml += amount
	pot.water_ml += amount
	pot.tap_aeration = .6
	game.pan_closeup._splash = .85
	_water_left = maxf(0,_water_left-amount)

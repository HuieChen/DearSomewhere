extends "res://tests/food_truck_cooking_input.gd"

# Replay the same root-viewport gestures with pre-fix and candidate packages.
# Only the initial day, clock and location are fixtures. Never create a food
# body, move one, change its flags, or set heating from the test.
func run() -> void:
	var day := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kitchen-day="): day = int(arg.get_slice("=", 1))
	var locale := "en" if "--english" in OS.get_cmdline_user_args() else "zh"
	root.size = Vector2i(1280,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(960,540)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	host = current_scene
	host.allow_display_changes = false
	host.size = Vector2(1600,900)
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen = true
	host.campaign.journey.state.day = day
	host.campaign.journey.state.minute = 780
	host.core.state.minute = 780
	host.preferences.values.language = locale
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await create_timer(.6).timeout
	host.walker.foot = Vector2(host._shop_fronts.food_truck.x,872)
	host._refresh_shop_fronts()
	await process_frame
	await click_root_control(host._shop_fronts.food_truck.door)
	await wait_for_truck_door()
	if check_entry_view(host.modal):
		await exercise_grip(host.modal)
	check(host.campaign.journey.state.day == day, "no day skip on the shared truck path")
	print("GRIP_RESULT ", JSON.stringify({"day":day, "locale":locale, "size":str(root.size), "checks":checks, "failures":failures}))
	if failures.is_empty(): host._close_window_after_save.call_deferred()
	else: quit.call_deferred(1)

func exercise_grip(view: Control) -> void:
	var game = view.kitchen
	var w = game.world
	await pick_painted_ingredient(view,"carrot",Vector2(.62,.60))
	var food: RigidBody2D = w._held
	check(is_instance_valid(food) and food.get_meta("id") == "carrot", "the painted carrot is in hand")
	if not is_instance_valid(food): return
	var board: Vector2 = w.cutting_board.rect().get_center()
	await pointer(view,board,"move")
	await create_timer(.42).timeout
	await pointer(view,board,"down")
	await pointer(view,board,"up")
	await create_timer(.9).timeout
	check(food.get_meta("on_board",false) and food.freeze, "the same carrot rests on the board")
	check(not game.toast_label.visible or game.toast_label.text != game._word("点台面放下。"), "the placement instruction disappears on landing")
	if not food.get_meta("on_board",false): return
	var contact := exposed_point(w,food)
	check(contact.is_finite(), "a visible off-centre grip exists")
	if not contact.is_finite(): return
	var tint := food.modulate
	var changes: Array[String] = []
	w.held_changed.connect(func(title: String): changes.append(title))
	var lift: AudioStreamPlayer = w.audio.effects.stock_lift
	var bus := AudioServer.get_bus_index("SolmereFoley")
	var recorder := AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus, recorder)
	recorder.set_recording_active(true)
	await pointer(view,contact,"move")
	await pointer(view,contact,"down")
	await pointer(view,contact+Vector2(4,3),"move")
	check(w._held == null and food.freeze and food.modulate != tint, "touch feedback before any lift")
	check(not lift.playing, "touch does not play a lift")
	await capture_pan("touch")
	await pointer(view,contact+Vector2(4,3),"up")
	for n in 2:
		await pointer(view,contact,"down")
		await pointer(view,contact,"up")
	print("BOARD_TOUCH_EVENTS ", changes)
	check(changes.is_empty() and food.modulate == tint and food.get_meta("on_board",false), "a tremor and double tap make no pickup or landing")
	await pointer(view,contact,"down")
	await send_escape()
	await pointer(view,Vector2(400,350),"move")
	await pointer(view,Vector2(400,350),"up")
	check(not game.modal.visible and food.modulate == tint and food.get_meta("on_board",false), "Escape cancels just the touch")
	await pointer(view,contact,"down")
	await pointer(view,Vector2(-10,contact.y),"up")
	await pointer(view,contact,"move")
	check(w._held == null and food.modulate == tint and not w._dragging, "release in the margin leaves no grip")
	if not food.get_meta("on_board", false) or game.modal.visible:
		recorder.set_recording_active(false)
		AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
		return
	var anchor := food.to_local(w.to_global(contact))
	changes.clear()
	await pointer(view,contact,"down")
	await pointer(view,contact-Vector2(0,16),"move")
	check(w._held == food and w._dragging and changes.size() == 1, "one real drag lifts once")
	check(w.held_grip.local_anchor.distance_to(anchor)<2.0, "the original contact stays under the hand")
	print("GRIP_AUDIO ", JSON.stringify({"focused":w.audio.focused, "lift":lift.playing, "ms":Time.get_ticks_msec()}))
	if w.audio.focused: check(lift.playing, "the intentional lift plays its material cue")
	var top: Vector2 = w.pan.point(Vector2(810,485))
	var inside: Vector2 = w.pan.point(Vector2(810,578))
	await pointer(view,top,"move")
	await create_timer(.5).timeout
	await capture_pan("lift")
	recorder.set_recording_active(false)
	var clip := recorder.get_recording()
	if clip: clip.save_to_wav(out.path_join("touch-then-lift.wav"))
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	await pointer(view,inside,"up")
	var deadline := Time.get_ticks_msec()+3500
	while (w._held != null or game.session.dish.is_empty()) and Time.get_ticks_msec() < deadline: await physics_frame
	await create_timer(.45).timeout
	check(changes.size()==2 and game.session.dish.size()==1 and food.get_meta("enrolled",false), "release without a last move puts the original carrot in the pan once")
	if game.session.dish.size()!=1: return
	var knob: Control = game._stove_knob
	await press_control(view,knob,(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[2])*32)/knob.size)
	check(game.session.heating and game.session.heat_level=="medium","the only ingredient is cooking on medium")
	contact = exposed_point(w,food)
	check(contact.is_finite(), "a visible carrot pixel in the pan is reachable")
	if not contact.is_finite(): return
	var removed := []
	w.food_removed_from_pan.connect(func(body): removed.append(body.get_instance_id()))
	changes.clear()
	await pointer(view,contact,"down")
	await pointer(view,contact+Vector2(3,-2),"move")
	check(game.session.heating and food.get_meta("enrolled",false) and food.modulate != tint, "a pan press keeps cooking")
	await pointer(view,contact,"up")
	await create_timer(.26).timeout
	print("PAN_TOUCH ", JSON.stringify({"removed":removed,"held_events":changes,"heating":game.session.heating,"portions":game.session.dish.size()}))
	check(removed.is_empty() and changes.is_empty() and game.session.heating and food.modulate == tint, "no false removal, re-entry or extinguished heat")
	check(game.session.dish.size()==1 and game.session.dish[0].physics_id==food.get_instance_id(), "the same dish entry survives")
	await capture_pan("pan-touch")
	await press_control(view,knob,(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[0])*32)/knob.size)
	check(not game.session.heating,"the knob can still switch off deliberately")
	await exercise_fridge(view)

func exercise_fridge(view: Control) -> void:
	var game = view.kitchen
	var room = game.truck_room
	var world = game.world
	await press_control(view,room.canvas.get_node("OpenFridge"))
	var slot: Control = room.buttons.zucchini
	var start := slot.get_global_transform_with_canvas() * (slot.size * Vector2(.53,.57))
	var count: int = world._foods.get_child_count()
	await pointer(view,start,"move")
	await pointer(view,start,"down")
	await pointer(view,start+Vector2(5,0),"move")
	room.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await pointer(view,start,"up")
	check(room.station=="fridge" and world._held==null and game._stock.get("zucchini",true), "simulated loss of focus cancels the shelf press")
	await pointer(view,start,"down")
	for dx in [5,6,7]:
		await pointer(view,start+Vector2(dx,0),"move")
		print("SHELF_TRAVEL ",dx," ",room.station," ",world._dragging)
		check(room.pending_slot==slot and world._held==null and room.station=="fridge","shelf stays open at "+str(dx))
	await pointer(view,start+Vector2(7,0),"up")
	await create_timer(.23).timeout
	var veg: RigidBody2D = world._held
	check(is_instance_valid(veg) and veg.get_meta("id")=="zucchini" and not world._dragging and not world._pending_drop, "a short shelf click carries the zucchini without dropping it")
	if not is_instance_valid(veg): return
	check(world._foods.get_child_count()==count+1 and not game._stock.zucchini, "only one physical vegetable leaves stock")
	await press_control(view,game._clear_action)
	check(game._stock_bodies.get("zucchini")==veg and world._held==null, "the paper tab returns that same vegetable")
	check(game.toast_label.visible and game.toast_label.text != game._word("点台面放下。"), "return feedback remains after the grip ends")
	await press_control(view,room.canvas.get_node("OpenFridge"))
	await pointer(view,start,"down")
	await pointer(view,start+Vector2(12,0),"move")
	check(world._dragging and world._held==veg and room.station=="room", "a longer pull transfers the original vegetable to the hand")
	await create_timer(.2).timeout
	await pointer(view,game._clear_action.get_global_rect().get_center(),"up")
	check(game._stock_bodies.get("zucchini")==veg and world._held==null, "fast release over the paper returns the original")
	await press_control(view,room.canvas.get_node("OpenFridge"))
	var board: Vector2 = world.cutting_board.rect().get_center()
	await pointer(view,start,"down")
	await pointer(view,board,"up")
	await create_timer(1.3).timeout
	check(veg.get_meta("on_board",false) and world._held==null and not game._stock.zucchini and world._foods.get_child_count()==count+1, "no-motion fast drag from the fridge places one original on the board")
	check(not game.toast_label.visible or game.toast_label.text != game._word("点台面放下。"), "fast drag also clears the stale placement instruction")
	await capture_pan("quick-shelf-drop")

func exposed_point(world, body: RigidBody2D) -> Vector2:
	for radius in [12,8,5,3,0]:
		for direction in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			var at: Vector2 = body.position + direction * radius
			if world._food_at(at) == body and world._food_at(at+Vector2(0,2)) == body: return at
	return Vector2.INF

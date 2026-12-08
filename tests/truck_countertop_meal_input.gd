extends "res://tests/authored_shop_and_kitchen_input.gd"
## Replay the working kitchen with a fresh shift. Ingredient, heat and water
## states are produced by ordinary input. Capture uses the live master mix.
var recording := AudioEffectRecord.new()
var phase := ""
var start_ms := 0
var last_capture := 0
var frames := 0
var times: Array = []
var phase_times := {}
var captured_water := 0.0
var kitchen
var w
var ingredient := ""

func run() -> void:
	while get_tree().current_scene == null: await get_tree().process_frame
	host = get_tree().current_scene
	get_window().size = Vector2i(960,540)
	if host.has_method("_world"):
		host.allow_display_changes = false
		host.preferences.values.language = lang
		host.core.new_game()
		host.campaign.journey.new_journey()
		host.campaign.journey.state.day = 2
		host.campaign.journey.state.intro_seen = true
		host.core.state.location = "food_truck"
		host._world("food_truck")
		await wait_s(.6)
		await place_at_door("food_truck",780)
		if not await accept_invitation("food_truck"): finish(); return
		await key_enter_shop()
	else:
		get_window().unfocusable=true
	await wait_s(.75)
	kitchen = host.modal.kitchen
	w = kitchen.world
	ingredient = OS.get_environment("MEAL") if OS.has_environment("MEAL") else "potato"
	AudioServer.add_bus_effect(0,recording)
	recording.set_recording_active(true)
	start_ms = Time.get_ticks_msec()
	step("stock")
	await click(kitchen.truck_room.open_service)
	await click(kitchen.truck_room.fridge_entry,Vector2(.54,.49))
	var slot: Control = kitchen.truck_room.buttons.get(ingredient)
	if not is_instance_valid(slot):
		verify(false,"ingredient is stocked in the fridge")
		return
	var uv := exposed(slot,kitchen.truck_room)
	await click(slot,uv)
	var body: RigidBody2D = w._held
	if not verify(is_instance_valid(body) and body.get_meta("id") == ingredient, "pick the original ingredient"):return
	var batch = body.get_meta("batch_uid")
	var board: Vector2 = w._stations.chop.get_center() + Vector2(45,0)
	await move(board,false)
	await wait_s(.35)
	await tap_world(board)
	await wait_s(.9)
	if not verify(body.get_meta("on_board", false), "food on chopping board"):return
	step("knife")
	var kg := body.mass
	var grip: Vector2 = w._knife_handle_rect().get_center()
	await mouse(grip,true)
	if not verify(w._knife_held, "knife gripped on the handle"):return
	await wait_s(.2)
	var arm: Vector2 = w._knife_visual.to_global(w.KNIFE_BLADE_MID) - grip
	var target: Vector2 = body.position
	var forward := Vector2.DOWN.rotated(w._knife_visual.global_rotation)
	var before := target - arm - forward * 75
	var after := target - arm + forward * 75
	await slide(grip,before,.50)
	await slide(before,after,.30)
	await mouse(after,false)
	await wait_s(.35)
	var parts: Array = []
	var mass := 0.0
	for food in w._foods.get_children():
		if food.get_meta("batch_uid","") == batch and food.get_meta("cut",false):
			parts.append(food); mass += food.mass
	if not verify(parts.size() >= 2 and absf(mass-kg)<.0001,"blade cut separate pieces with their original mass"):return
	await snap("cut-"+ingredient)
	# Move knife out of the way with Q, the supported rack shortcut.
	await key(KEY_Q)
	step("water")
	var valve := Vector2(416,732)
	await mouse(valve,true)
	await slide(valve,valve+Vector2(0,70),.37)
	await mouse(valve+Vector2(0,70),false)
	if not verify(w.pan.faucet_on,"actual faucet opened"):return
	var handle: Vector2 = w.pan.point(Vector2(1000,581))
	await mouse(handle,true)
	if not verify(w.pan.active, "pan lifted by the handle"):return
	var nozzle: Vector2 = w.pan.faucet_art.outlet()
	var center: Vector2 = w.pan.point(preload("res://modules/restaurant/world/pan_geometry.gd").CENTER)
	var dest := handle + Vector2(nozzle.x-center.x,lerpf(nozzle.y,w.pan.faucet_art.sink_surface_y(),.30)-center.y)
	var raised := handle - Vector2(0,150)
	await slide(handle,raised,.52)
	await slide(raised,dest-Vector2(0,150),1.1)
	await slide(dest-Vector2(0,150),dest,.52)
	var limit := Time.get_ticks_msec()+14000
	while w.pan.water_ml<120 and Time.get_ticks_msec()<limit:
		await get_tree().physics_frame
		if not w.pan.active and w.pan.water_ml<120:
			# A real window focus change releases the current implement. Regrip
			# its current handle and keep using the running tap.
			var again: Vector2 = w.pan.point(Vector2(1000,581))
			await mouse(again,true)
			if w.pan.active:
				var delta:Vector2 = w.pan.point(Vector2(810,582))-Vector2(nozzle.x,nozzle.y+14)
				dest=again-delta
				await slide(again,dest,.5)
	print("FILL ",w.pan.water_ml," nozzle ",nozzle," center ",center," offset ",w.pan.offset," impact ",w.pan.tap_impact())
	if not verify(w.pan.water_ml>=100,"water really enters the pan"):return
	captured_water=w.pan.water_ml
	await snap("water-"+ingredient)
	await slide(dest,dest-Vector2(0,150),.38)
	await slide(dest-Vector2(0,150),raised,1.0)
	await slide(raised,handle,.6)
	await mouse(handle,false)
	await mouse(valve,true)
	await slide(valve,valve-Vector2(0,75),.40)
	await mouse(valve-Vector2(0,75),false)
	await key(KEY_R)
	await wait_s(1.0)
	if not verify(not w.pan.faucet_on,"tap closed before lighting burner"):return
	step("heat")
	var mark := Vector2.INF
	for part in parts:
		print("FOOD ",part.position," board ",part.get_meta("on_board",false))
		for dy in range(-16,17,4):
			for dx in range(-16,17,4):
				var probe: Vector2 = part.position+Vector2(dx,dy)
				if w._food_at(probe) == part:
					mark=probe
					break
			if mark.is_finite():break
		if mark.is_finite():break
	if not verify(mark.is_finite(),"cut food can be picked by visible pixels"):return
	var pan_point: Vector2 = w.pan.point(Vector2(810,582))
	await mouse(mark,true)
	print("PICK ",mark," held ",w._held," group ",w._drag_group.size())
	if not verify(parts.has(w._held),"lift a real cut piece"):return
	var clear_rim := pan_point-Vector2(0,148)
	var lifted := mark-Vector2(0,145)
	await slide(mark,lifted,.53)
	await wait_s(.28)
	await slide(lifted,clear_rim,.85)
	await wait_s(.32)
	await slide(clear_rim,pan_point,.60)
	await wait_s(.28)
	await mouse(pan_point,false)
	for i in 20:
		await wait_s(.24)
		if kitchen.session.dish.size()==parts.size():break
	print("PAN batches ",kitchen.session.dish.size()," parts ",parts.size()," held ",w._held," actual ",parts[0].position," pan ",pan_point," on stove ",w.pan.on_stove()," active ",w._dragging," pending ",w._pending_drop)
	if not verify(kitchen.session.dish.size()==parts.size(),"cut pieces enter actual pan"):return
	await click_heat(kitchen._stove_knob,3)
	if not verify(kitchen.session.heating and kitchen.session.heat_level=="high","high flame"):return
	await wait_s(1.4)
	await click_heat(kitchen._stove_knob,2)
	if not verify(kitchen.session.heat_level=="medium" and kitchen.session.heating,"medium flame"):return
	step("stir")
	var tool = w._spatula
	var painted: Vector2 = tool.global_position
	for x in range(-33,22,3):
		var pos: Vector2 = tool.to_global(Vector2(x,0))
		if tool.can_pick(pos):
			painted=pos
			break
	await mouse(painted,true)
	if not verify(tool.active,"painted spatula handle lifts tool"):return
	var hand: Vector2 = painted
	var above: Vector2 = w.pan.point(Vector2(810,468))
	await slide(hand,hand-Vector2(0,110),.45)
	await slide(hand-Vector2(0,110),above,1.35)
	await wait_s(.4)
	hand=above
	for j in 7:
		var food: Vector2 = parts[j%parts.size()].global_position
		var reach: Vector2 = tool.to_global(tool.grip.local_anchor) - tool.global_position
		var bowl_center: Vector2 = w.pan.point(Vector2(810,582))
		var inward := signf(bowl_center.x-food.x)
		if is_zero_approx(inward): inward=1.0
		var left := food+reach-Vector2(35*inward,-4)
		var right := food+reach+Vector2(43*inward,-7)
		await slide(hand,left,.45)
		await slide(left,right,.48)
		hand=right
	print("STIR contacts ",tool._contacts.size())
	var touched := false
	for part in parts:
		if float(part.get_meta("thermal",{}).get("stir_work",0))>0: touched=true
	if tool.active:
		var mouth: Vector2 = tool.cup_mouth().get_center()
		await slide(hand,hand-Vector2(0,118),.48)
		await slide(hand-Vector2(0,118),mouth-Vector2(0,90),.9)
		await slide(mouth-Vector2(0,90),mouth,.48)
		await mouse(mouth,false)
	else:
		await mouse(hand,false)
	await wait_s(.85)
	if not verify(touched,"spatula actually contacted food"):return
	await snap("stir-"+ingredient)
	if not w.pan.on_stove():
		await key(KEY_R)
		await wait_s(.9)
	limit=Time.get_ticks_msec()+125000
	while not ready_to_serve(parts) and Time.get_ticks_msec()<limit: await wait_s(.2)
	for part in parts: print("COOKED ",part.position," heat ",part.get_meta("thermal",{}).get("cooked",0)," burner ",w.pan.on_stove()," offset ",w.pan.offset)
	if not verify(ready_to_serve(parts),"heat cooked all pieces through"):return
	await click_heat(kitchen._stove_knob,1)
	if not verify(kitchen.session.heat_level=="low","low flame"):return
	await click_heat(kitchen._stove_knob,0)
	if not verify(not kitchen.session.heating,"heat off"):return
	step("plate")
	var sauce_id := OS.get_environment("TRUCK_GARNISH")
	if not sauce_id.is_empty():
		await click(kitchen.truck_room.fridge_entry, Vector2(.54,.49))
		var bottle_slot: Control = kitchen.truck_room.buttons[sauce_id]
		await click(bottle_slot, exposed(bottle_slot, kitchen.truck_room))
		if not verify(is_instance_valid(w._held) and w._held.get_meta("id") == sauce_id, "take the sauce bottle for this dish"): return
		var counter_rest := Vector2(1220, 730)
		await move(counter_rest,false)
		await wait_s(.65)
		await key(KEY_Q)
		if not verify(not is_instance_valid(w._held), "set the bottle down before lifting the plate"): return
	await tap_world(w.plate.center)
	if not verify(kitchen._modal_kind=="plating","painted dish opens plating"):return
	for caption in ["汤碗","从锅盛汤（100 ml）","全部装盘（%d 块）" % parts.size(),"拍照并交给顾客"]:
		if not await action(caption):finish();return
		if caption == "从锅盛汤（100 ml）" and lang == "en":
			var broth_label: Label = null
			for label: Label in kitchen.modal_body.find_children("*","Label",true,false):
				if label.is_visible_in_tree() and label.text == "Added 100 ml of broth. The bowl holds 100 ml.": broth_label = label
			if not verify(broth_label != null, "the ladle receipt shows the poured and bowl quantities in English"): return
		if caption.begins_with("全部装盘"):
			if not verify(parts.all(func(p):return p.get_meta("plated",false)),"all original pieces are in the serving bowl"):return
			if not sauce_id.is_empty():
				if not await action("成品淋酱"): finish(); return
				var canvas: Control = kitchen._plating_canvas
				var start: Vector2 = canvas.get_global_transform_with_canvas() * (canvas.center() + Vector2(-.52,.44) * canvas.radius())
				var end: Vector2 = canvas.get_global_transform_with_canvas() * (canvas.center() + Vector2(.42,.37) * canvas.radius())
				await mouse(start,true)
				await slide(start,end,.64)
				await snap("bottle-"+ingredient)
				await mouse(end,false)
				if not verify(not kitchen.session.garnishes.is_empty() and kitchen.session.garnishes[0].id == sauce_id, "the measured drizzle belongs to the cooked dish"): return
				await snap("plated-"+ingredient)
	await wait_s(.5)
	if not verify(kitchen._modal_kind=="dish_showcase" and not kitchen._photo.is_empty(),"served photo exists"):return
	if not sauce_id.is_empty():
		if not verify(not kitchen._last_dish.presentation.strokes.is_empty() and kitchen._last_dish.presentation.strokes[0].id == sauce_id, "the photographed meal keeps the same sauce"): return
	await snap("served-"+ingredient)
	step("guest")
	if not await action("看看客人的反馈  →"):finish();return
	if not verify(not kitchen._letters.is_empty(),"guest received and rated dish"):return
	await wait_s(.5)
	finish()

func ready_to_serve(parts:Array) -> bool:
	for p in parts:
		if float(p.get_meta("thermal",{}).get("cooked",0)) < .99:return false
	return true

func _process(_dt:float)->void:
	if phase.is_empty() or Time.get_ticks_msec()-last_capture<170:return
	last_capture=Time.get_ticks_msec()
	var im=get_viewport().get_texture().get_image()
	if im==null or im.is_empty():return
	im.resize(640,360,Image.INTERPOLATE_BILINEAR)
	im.save_jpg(out+"frame-%04d.jpg"%frames,.78)
	times.append(last_capture-start_ms);frames+=1

func step(id:String)->void:
	phase=id
	phase_times[id]=Time.get_ticks_msec()-start_ms
	print("STEP ",id)

func mouse(at:Vector2,down:bool)->void:
	await move(at,not down)
	await world_button(at,down)
	await get_tree().physics_frame
func move(at:Vector2,held:bool)->void:
	var p := world_point(at)
	var e:=InputEventMouseMotion.new()
	e.position=p;e.global_position=p;e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame
func slide(a:Vector2,b:Vector2,sec:float)->void:
	var t:=Time.get_ticks_msec()
	while true:
		var u:=clampf((Time.get_ticks_msec()-t)/(sec*1000),0,1)
		await move(a.lerp(b,smoothstep(0,1,u)),true)
		if u>=1:return
func tap_world(at:Vector2)->void:
	await mouse(at,true);await mouse(at,false);await wait_s(.4)
func key(code:Key)->void:
	for press in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=press
		Input.parse_input_event(e);Input.flush_buffered_events();await get_tree().process_frame
func action(caption:String)->bool:
	for b:Button in kitchen.modal_body.find_children("*","Button",true,false):
		if b.text!=kitchen._word(caption) or not b.is_visible_in_tree():continue
		var parent=b.get_parent()
		while parent and not parent is ScrollContainer:parent=parent.get_parent()
		if parent:parent.ensure_control_visible(b)
		await get_tree().process_frame
		await click(b);return true
	check(false,"missing action "+caption);return false
func verify(ok:bool,description:String)->bool:
	check(ok,description)
	if not ok:finish()
	return ok
func finish()->void:
	phase=""
	if recording.is_recording_active():
		recording.set_recording_active(false)
		var wav:=recording.get_recording()
		if wav:wav.save_to_wav(out+"game-mix.wav")
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	var f:=FileAccess.open(out+"result.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":fails,"frames":times,"steps":phase_times,"ingredient":ingredient,"water_ml":captured_water,"sounds":w.audio._last_effect if is_instance_valid(w) else {}}))
	f.close()
	if fails.is_empty() and is_instance_valid(host) and host.has_method("_close_window_after_save"):
		host._close_window_after_save.call_deferred()
	else:get_tree().quit.call_deferred(0 if fails.is_empty() else 1)

extends SceneTree
## Seeded input on the actual embedded kitchen, with independent QA saves.
## --headless --fixed-fps 15 --script ... -- --qa-out=<existing directory> --final-save=user://qa/endurance.json
## The default run measures in-world service time. It is not a wall-clock benchmark.
const SEED := 12122026
const SHIFTS := 30
const STEPS := 34
var folder := ""
var host: Control
var rng := RandomNumberGenerator.new()
var failures: Array[String] = []
var samples: Array[Dictionary] = []
var counts := {}
var trace: FileAccess
var fast := false
var running := 0.0
var steps := 0
var start := 0
var checks := 0
var left := false
var cycle := 0
var meals := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): folder = arg.trim_prefix("--qa-out=")
		if arg == "--smoke": fast = true
	if folder.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	trace = FileAccess.open(folder.path_join("inputs.jsonl"), FileAccess.WRITE)
	if trace == null:
		quit(2)
		return
	call_deferred("run")

func verify(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		var label := "shift %d, gesture %d, %s" % [cycle, steps, why]
		printerr(label)
		failures.append(label)
	return ok

func frames(n: int) -> void:
	for tick in n: await process_frame

func mouse(view: Control, point: Vector2, kind: String) -> void:
	var xy: Vector2 = view.container.get_global_transform_with_canvas() * view.viewport.get_final_transform() * point
	var event: InputEventMouse
	if kind == "move":
		event = InputEventMouseMotion.new()
	else:
		left = kind == "down"
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = left
		event = button
	event.position = xy
	event.global_position = xy
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if left else 0
	root.push_input(event,true)
	await process_frame

func click(view: Control, at: Vector2) -> void:
	for action: String in ["move","down","up"]:
		await mouse(view,at,action)

func escape() -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		root.push_input(key,true)
		await process_frame

func turn(view: Control, level: int) -> void:
	var knob = view.kitchen._stove_knob
	await click(view,knob.get_global_transform_with_canvas() * (knob.CENTER + Vector2.UP.rotated(knob.DETENTS[level]) * 31.0))
	var session = view.kitchen.session
	verify(not knob.turning and (session.heat_level if session.heating else "off") == knob.LEVELS[level],"dial did not settle on "+knob.LEVELS[level])

func inspect_state(game: Node) -> void:
	var w = game.world
	var hands := int(is_instance_valid(w._held)) + int(w._knife_held) + int(w.pan.active) + int(w.plate.active) + int(w.lid.active) + int(w.sponge.active) + int(w.cloth.active)
	for tool in w.utensils: hands += int(tool.active)
	verify(hands <= 1, "more than one simultaneous hand owner")
	verify(is_finite(w.pan.water_ml) and w.pan.water_ml >= 0.0 and is_finite(w.reactions.pan_c), "invalid pan state")
	var ids := {}
	for item in game.session.dish:
		var id: int = item.physics_id
		var food := instance_from_id(id) as RigidBody2D
		verify(not ids.has(id) and is_instance_valid(food) and food.get_meta("enrolled",false) and food.get_parent()==w._foods,"invalid or duplicate dish member")
		ids[id] = true
	for food: RigidBody2D in w._foods.get_children():
		verify(food.transform.is_finite() and food.linear_velocity.is_finite() and is_finite(food.angular_velocity) and food.mass>0.0,"nonfinite food or invalid mass")
	for body: RigidBody2D in [w.pan.rigid,w._spatula.rigid]:
		verify(body.transform.is_finite() and body.linear_velocity.is_finite() and is_finite(body.angular_velocity),"nonfinite pan or tool")

func random_gesture(view: Control) -> void:
	var game = view.kitchen
	var w = game.world
	var action := rng.randi_range(0,7)
	var jitter := rng.randf_range(-1.0,1.0)
	var name: String = ["off","low","medium","high","fridge","pause","knife","spatula"][action]
	steps += 1
	counts[name] = counts.get(name,0)+1
	trace.store_line(JSON.stringify({"shift":cycle,"step":steps,"action":name,"jitter":jitter}))
	match action:
		0,1,2,3: await turn(view,action)
		4:
			var door: Control = game.truck_room.fridge_entry
			await click(view,door.get_global_transform_with_canvas() * (door.size * Vector2(.54,.49)))
			await create_timer(.47).timeout
			if not verify(game.truck_room.station=="fridge" and not game.truck_room.moving,"fridge open"): return
			await escape()
			await create_timer(.47).timeout
			verify(game.truck_room.station=="room" and not game.truck_room.moving,"fridge return")
		5:
			await escape()
			if not verify(game._modal_kind=="pause" and game.modal.visible,"pause via Escape"): return
			var at: float = game.session.elapsed
			var heat: float = w.reactions.pan_c
			await create_timer(.2 + .15 * (jitter + 1.0)).timeout
			verify(game.session.elapsed==at and w.reactions.pan_c==heat, "pause changed clock or heat")
			await escape()
			verify(not game.modal.visible,"resume via Escape")
		6:
			var knife = w._knife_visual
			var grip: Vector2 = knife.to_global(knife.GRIP)
			await mouse(view,grip,"move")
			await mouse(view,grip,"down")
			verify(w._knife_held,"knife grip")
			inspect_state(game)
			var release: Vector2 = grip + Vector2(-35 + jitter * 22,-35)
			await mouse(view,release,"move")
			await mouse(view,release,"up")
			verify(not w._knife_held,"knife release")
		7:
			var tool = w._spatula
			var grip: Vector2 = tool.to_global(Vector2(-24,0))
			await mouse(view,grip,"move")
			await mouse(view,grip,"down")
			verify(tool.active and not tool.docked,"spatula grip")
			inspect_state(game)
			await mouse(view,w.to_global(w.pan.point(Vector2(810+jitter*65,510))),"move")
			await create_timer(.38).timeout
			await mouse(view,w.to_global(tool.cup_mouth().get_center()),"up")
			for n in 300:
				if tool.docked: break
				await physics_frame
			verify(tool.docked and not tool.active and not tool.grip.enabled,"spatula return")
	inspect_state(game)
	verify(not left and w.controls_enabled and not game.modal.visible,"input left captured or blocked")

func cook_and_serve(view: Control) -> void:
	var game = view.kitchen
	var w = game.world
	await turn(view,0)
	var room = game.truck_room
	await click(view,room.fridge_entry.get_global_transform_with_canvas() * (room.fridge_entry.size * Vector2(.54,.49)))
	await create_timer(.47).timeout
	var slot: Control = room.buttons.carrot
	await click(view,slot.get_global_transform_with_canvas() * (slot.size * Vector2(.62,.60)))
	await create_timer(.50).timeout
	if not verify(is_instance_valid(w._held) and w._held.get_meta("id")=="carrot","painted fridge carrot after random input"): return
	var id: int = w._held.get_instance_id()
	w.drop_into_pan()
	await create_timer(1.1).timeout
	if not verify(game.session.dish.size()==1 and game.session.dish[0].physics_id==id,"physical carrot in pan"): return
	await turn(view,2)
	for n in 160:
		if game.session.plate().raw_count==0 and game.session.dish[0].thermal.cooked>=.99: break
		await create_timer(.4).timeout
		if not verify(game.session.dish.size()==1,"carrot stays in pan"): return
	await turn(view,0)
	inspect_state(game)
	if not verify(game.session.dish[0].thermal.cooked>=.99,"medium heat cooked carrot"): return
	game._show_plating()
	await frames(3)
	game._plate_bodies(w._foods.get_children())
	if not verify(game._serve_problem().is_empty() and w.plated,"plated food is ready"): return
	# The headless runner has no framebuffer. The photography boundary is
	# covered by truck_served_recipe_input.gd on the rendering build.
	var before: int = game._letters.size()
	game._serve()
	if not verify(game.session.served==1 and game._letters.size()==before+1 and game._last_dish.raw_count==0,"one cooked dish and one guest note"): return
	game._show_serve_feedback()
	await frames(3)
	verify(not is_instance_id_valid(id) and game.session.dish.is_empty() and game._food_by_physics.is_empty(),"served carrot no longer pickable")
	game._close_modal()
	meals += 1

func run() -> void:
	start=Time.get_ticks_usec()
	rng.seed=SEED
	seed(SEED)
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.unfocusable=true
	if current_scene==null:
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		await scene_changed
	host=current_scene
	host.allow_display_changes=false
	host.size=Vector2(1600,900)
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.core.state.location="food_truck"
	host.core.state.minute=780
	host.campaign.journey.state.minute=780
	host._world("food_truck")
	await create_timer(.6).timeout
	var street=host._street_road
	var rate:=Engine.physics_ticks_per_second
	var max_steps:=Engine.max_physics_steps_per_frame
	var visits:=2 if fast else SHIFTS
	for i in visits:
		cycle=i+1
		host.preferences.values.language="en" if i%2 else "zh"
		host.campaign.journey.state.day=1+i%5
		var before:Dictionary=host.campaign.journey.state.duplicate(true)
		await host._open_food_truck_kitchen(true)
		await create_timer(.6).timeout
		var view=host.modal
		if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","mount campaign kitchen"): break
		var game=view.kitchen
		var folder_path:String=view.storage_folder
		var session_id:String=game.session_id
		var refs:Array[WeakRef]=[]
		for node in [view,view.viewport,game,game.world,game.world.pan.rigid,game.world._spatula,game.world.audio]:refs.append(weakref(node))
		for player in game.world.find_children("*","AudioStreamPlayer",true,false):refs.append(weakref(player))
		verify(Engine.physics_ticks_per_second==120 and game.context.campaign_day==i%5+1,"embedded day and physics")
		var opening:Control=game.truck_room.open_service
		await click(view,opening.get_global_transform_with_canvas()*(opening.size*.5))
		if not verify(game.session.phase=="service","open the service counter"): break
		for j in STEPS:
			await random_gesture(view)
			if not failures.is_empty():break
		if not failures.is_empty():break
		if cycle==visits:await cook_and_serve(view)
		if not failures.is_empty():break
		if not fast:
			while game.session.elapsed<60.0:
				var at:float=game.session.elapsed
				await create_timer(.55).timeout
				if not verify(game.session.elapsed>at,"stalled simulation"):break
				inspect_state(game)
		running+=game.session.elapsed
		var seconds:float=game.session.elapsed
		game._request_exit()
		await create_timer(.45).timeout
		verify(not is_instance_valid(host.modal) and host._street_road==street and host.stage.visible,"return to same street")
		verify(host.campaign.journey.state==before,"optional cooking changed campaign")
		verify(Engine.physics_ticks_per_second==rate and Engine.max_physics_steps_per_frame==max_steps,"restore engine physics settings")
		for ref in refs:verify(ref.get_ref()==null,"kitchen reference survives exit")
		var ledger:Variant=JSON.parse_string(FileAccess.get_file_as_string(folder_path+"/shifts.json"))
		verify(ledger is Dictionary and ledger.has(session_id) and ledger.size()==cycle and ledger[session_id].served==(1 if cycle==visits else 0),"one receipt per shift")
		var sample:={"visit":cycle,"day":(i%5)+1,"lang":host.preferences.values.language,"service_s":seconds,"wall_s":(Time.get_ticks_usec()-start)*.000001,"nodes":get_node_count(),"orphan_nodes":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"static_bytes":OS.get_static_memory_usage(),"retired_refs":refs.size()}
		samples.append(sample)
		print("TRUCK_VISIT ",JSON.stringify(sample))
		trace.flush()
		if not failures.is_empty():break
	verify(steps==visits*STEPS and samples.size()==visits and meals==1,"all gestures, exits and final meal")
	if not fast:verify(running>=1800.0,"thirty minutes of combined in-world service")
	if samples.size()>=10:
		verify(samples.back().nodes<=samples[4].nodes+5 and samples.back().orphan_nodes<=samples[4].orphan_nodes+2,"scene node growth after warmup")
	var result:={"seed":SEED,"smoke":fast,"gestures":steps,"counts":counts,"samples":samples,"service_seconds":running,"wall_seconds":(Time.get_ticks_usec()-start)*.000001,"orders":meals,"checks":checks,"failures":failures}
	var file:=FileAccess.open(folder.path_join("endurance.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"  "))
	file.close()
	trace.close()
	print("TRUCK_ENDURANCE ",steps," gestures, ",samples.size()," exits, ",running," service s, ",meals," orders, ",checks," checks, failures ",failures)
	if failures.is_empty():host._close_window_after_save.call_deferred()
	else:quit(1)

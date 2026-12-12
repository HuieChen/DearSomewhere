extends SceneTree
## The production kitchen, original painted cup and real physics bodies.
## Only ingredient setup is direct. No teleporting or forcing a turn.
var kitchen
var world
var tool
var piece: RigidBody2D
var out := ""
var hz := 120
var count := 4
var target := "tofu"
var english := false
var failures: Array[String] = []
var checks := 0
var turns := 0
var picked := false
var stats := []
var screen := false
var hot := false
var interrupt := false
var temperatures := []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out = arg.trim_prefix("--qa-out=")
		if arg.begins_with("--hz="): hz = int(arg.trim_prefix("--hz="))
		if arg.begins_with("--turns="): count = int(arg.trim_prefix("--turns="))
		if arg.begins_with("--food="): target = arg.trim_prefix("--food=")
		if arg == "--english": english = true
		if arg == "--stills": screen = true
		if arg == "--hot": hot = true
		if arg == "--interrupt": interrupt = true
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("FAIL ",label)
	return ok

func mouse(point: Vector2, action: String) -> void:
	var e: InputEventMouse
	if action in ["down","up"]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		picked = action == "down"
		click.pressed = picked
		e = click
	else: e = InputEventMouseMotion.new()
	e.position = root.get_final_transform()*world.to_global(point)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if picked else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func wait_for(seconds: float) -> void:
	for tick in ceili(seconds*hz): await physics_frame

func drag(start: Vector2, end: Vector2, seconds: float) -> void:
	var total := ceili(seconds*hz)
	for i in total:
		mouse(start.lerp(end,float(i+1)/total),"move")
		await physics_frame

func snap(label: String) -> void:
	if not screen: return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.save_png(out.path_join(label+".png"))
	# The readback excludes window letterboxing; native input coordinates include it.
	var at: Vector2 = piece.get_global_transform_with_canvas().origin * Vector2(frame.get_size()) / root.get_visible_rect().size
	var crop := Rect2i(Vector2i(at)-Vector2i(190,115),Vector2i(380,230)).intersection(Rect2i(Vector2i.ZERO,frame.get_size()))
	frame.get_region(crop).save_png(out.path_join(label+"-detail.png"))
	print("FRAME ",label," ",frame.get_size()," food=",piece.position," visible=",piece.get_node("FoodArt").is_visible_in_tree()," face=",face()," scale=",piece.get_node("FoodArt").scale," proxy=",world.get_node("FloatingTools").copies.has(piece.get_node("FoodArt").get_instance_id()))

func face() -> int:
	return int(piece.get_meta("thermal",{}).get("contact_face",-1))

func run() -> void:
	root.size = Vector2i(1280,720) if not english else Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1600,900)
	root.unfocusable = true
	Engine.physics_ticks_per_second = hz
	kitchen = load("res://modules/restaurant/restaurant.tscn").instantiate()
	kitchen.configure({"food_truck":true,"shift_seconds":1200.0,"locale":"en" if english else "zh","repository_path":"user://qa/recipe.json","letters_path":"user://qa/letters.json","shift_log_path":"user://qa/shift.json"})
	root.add_child(kitchen)
	await process_frame
	kitchen._start_shift()
	world = kitchen.world
	tool = world._spatula
	await wait_for(.6)
	world.spawn_ingredient(kitchen._definition(target))
	piece = world._held
	if target=="egg":
		world._crack_egg(world.pan.point(Vector2(810,542)))
	else: world.drop_into_pan()
	await wait_for(1.5)
	if not check(piece.get_meta("enrolled",false) and face() == 0,"ingredient settled in the live pan"):
		await finish()
		return
	var identity := piece.get_instance_id()
	var mass := piece.mass
	if hot:
		kitchen._change_heat("medium")
		for n in 90:
			await wait_for(.35)
			if float(piece.get_meta("thermal").brown[0])>.24: break
		var state: Dictionary = piece.get_meta("thermal")
		temperatures.append(state.faces_c.duplicate())
		check(state.faces_c[0]>state.faces_c[1]+8.0 and state.brown[0]>state.brown[1],"first side actually heats and browns against metal")
	await snap("00-in-pan")
	var grip: Vector2 = world.to_local(tool.to_global(Vector2(-24,0)))
	mouse(grip,"hover")
	await process_frame
	mouse(grip,"down")
	await process_frame
	check(tool.active and not world.spawn_ingredient(kitchen._definition("bread")),"single hand, no second tool or food")
	var high := piece.position+Vector2(48,-103)
	mouse(high,"move")
	await wait_for(1.45)
	var start := piece.position+Vector2(-9,16)
	mouse(start,"move")
	await wait_for(.64)
	# A short tremor and a lateral stroke must not turn the food.
	await drag(start,start+Vector2(15,-4),.09)
	await drag(start+Vector2(15,-4),start,.08)
	await wait_for(.28)
	check(face()==0 and not piece.turning,"no turn on horizontal stirring or hand tremor")
	await snap("01-over-blade")
	for step in count:
		if step > 0:
			start = piece.position+Vector2(-9,16)
			mouse(start,"move")
			await wait_for(.53)
		var before := face()
		var last := before
		var changes := 0
		var arc := 0.0
		var original_y := piece.position.y
		var seen_air := false
		var seen_edge := false
		var min_scale := 1.0
		var steps := ceili(.20*hz)
		var end := start + Vector2(-34 if step%2 == 0 else 19,-82)
		for tick in ceili(.95*hz):
			if tick < steps: mouse(start.lerp(end,float(tick+1)/steps),"move")
			await physics_frame
			if piece.turning:
				if interrupt and not seen_air:
					await interrupt_flight()
					await finish()
					return
				seen_air = true
				arc = maxf(arc,original_y-piece.position.y)
				var scale: Vector2 = piece.get_node("FoodArt").scale
				min_scale = minf(min_scale,scale.y/scale.x)
				if not seen_edge and min_scale < .45:
					seen_edge = true
					if step==0: await snap("02-edge")
			if last != face():
				changes += 1
				last = face()
		stats.append([step+1,changes,snappedf(arc,.01),snappedf(min_scale,.01),face()])
		if not check(seen_air and seen_edge and arc>12.0 and arc<84.0 and changes==1 and face()!=before and not piece.turning,"one visible turn per stroke %d, stats %s"%[step+1,stats[-1]]): break
		if not check(world.pan.contains(piece.position) and piece.get_instance_id()==identity and world._foods.get_child_count()==1 and kitchen.session.dish.size()==1 and world.pan.on_stove(),"same piece landed in the same pan %d"%[step+1]): break
		turns += 1
		if step==0: await snap("03-turned")
		if turns%20==0: print("FLIPS ",turns)
	if hot:
		var current: Dictionary = piece.get_meta("thermal")
		var first_brown: float = current.brown[0]
		var next_temp: float = current.faces_c[1]
		await wait_for(3.0)
		kitchen._change_heat("off")
		temperatures.append(current.faces_c.duplicate())
		check(current.faces_c[1] > next_temp+5 and current.brown[0]>=first_brown,"second face heats without erasing first")
		check(absf(piece.mass+float(current.evaporated_kg)-mass)<.00005,"only evaporated water leaves this egg")
	else: check(turns==count and is_equal_approx(piece.mass,mass),"no missing, duplicated or consumed food")
	if turns==count:
		await carry_to_plate()
	await finish()

func interrupt_flight() -> void:
	await wait_for(.09)
	var at := piece.position
	var heat: Dictionary = piece.get_meta("thermal").duplicate(true)
	var progress: float = piece._flight
	var original_face := face()
	kitchen._show_pause()
	mouse(tool.position,"up")
	await wait_for(.65)
	check(not tool.active and not world.utensil_holds(piece),"pause releases utensil")
	check(piece._flight==progress and piece.position.distance_to(at)<.1 and piece.get_meta("thermal")==heat,"pause freezes the toss and both temperatures")
	kitchen._close_modal()
	await wait_for(1.15)
	check(not piece.turning and face()!=original_face and world.pan.contains(piece.position) and kitchen.session.dish.size()==1,"one turn resumes into the same pan after pause")
	var grab: Vector2 = world.to_local(tool.to_global(Vector2(-22,0)))
	mouse(grab,"hover")
	await process_frame
	mouse(grab,"down")
	await process_frame
	check(tool.active,"pick the same utensil up after pause")
	tool.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	mouse(grab,"up")
	await wait_for(.4)
	check(not tool.active and not tool.grip.enabled and not world.blade_supports(piece),"loss of focus clears hand and support")
	check(world._foods.get_child_count()==1,"single survivor across focus change")

func carry_to_plate() -> void:
	var before := face()
	var low := piece.position+Vector2(-9,16)
	mouse(low,"move")
	await wait_for(.62)
	var high := low+Vector2(0,-148)
	await drag(low,high,.94)
	await wait_for(.4)
	if not check(world.blade_supports(piece) and face()==before and not world.pan.contains(piece.position),"gentle lift supports the food without turning it, food %s blade %s" % [piece.position,tool.position]): return
	await snap("04-carry")
	var above: Vector2 = world.plate.center+Vector2(0,-225)
	await drag(high,above,1.9)
	await wait_for(.5)
	var let_go: Vector2 = world.plate.center+Vector2(0,-88)
	await drag(above,let_go,.9)
	await wait_for(.35)
	check(world.blade_supports(piece) and not piece.get_meta("plated",false),"still on blade above the real plate")
	mouse(let_go,"up")
	await wait_for(1.25)
	check(not tool.active and not world.utensil_holds(piece),"releasing the utensil clears its grip")
	check(piece.get_meta("plated",false) and kitchen.session.dish.size()==1 and int(kitchen.session.dish[0].physics_id)==piece.get_instance_id(),"plate accepts the same food exactly once at %s, plate %s" % [piece.position,world.plate.center])
	check(absf(piece.position.y-world.plate.center.y)<26.0 and world.plate.hits(piece.position),"food has landed inside the dish, clear of its back rim")
	if target=="egg": check(piece.get_node("FoodArt").scale.x>.88,"opened white fills its actual collider")
	await snap("05-plate")

func finish() -> void:
	if not await preload("res://tests/kitchen_legacy/truck_test_teardown.gd").retire(kitchen,self): failures.append("sound device still holds a kitchen voice")
	var report := {"turns":turns,"hz":hz,"target":target,"checks":checks,"failures":failures,"shots":stats,"faces_c":temperatures}
	FileAccess.open(out.path_join("blade.json"),FileAccess.WRITE).store_string(JSON.stringify(report))
	print("BLADE hz=%d completed=%d checks=%d failures=%s" % [hz,turns,checks,failures])
	quit(0 if failures.is_empty() else 1)

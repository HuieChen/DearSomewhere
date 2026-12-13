extends SceneTree
## Isolated kitchen. Stage the ingredients on the real board, then inject only
## window-space pointer input. Measure release separately from resting in the pan.
var game
var kitchen
var pan
var out_dir := ""
var checks := 0
var failures: Array[String] = []
var observations: Array = []

func _initialize() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--qa-out="): out_dir = option.trim_prefix("--qa-out=")
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		print("FAIL ", message)

func tick(count: int) -> void:
	for index in count: await physics_frame

func mouse(at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = root.get_final_transform() * kitchen.get_global_transform_with_canvas() * at
	ev.global_position = ev.position
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	ev.pressed = pressed
	root.push_input(ev)

func move(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * kitchen.get_global_transform_with_canvas() * at
	ev.global_position = ev.position
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(ev)

func capture(label: String) -> void:
	if out_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(label + ".png"))

func stage(id: String, cuts: bool) -> Array:
	var parts := []
	if not kitchen.spawn_ingredient(game._definition(id)): return parts
	var food: RigidBody2D = kitchen._held
	food.position = kitchen.cutting_board.rect().get_center()
	kitchen.drop_held(false, false)
	await tick(3)
	if cuts:
		for first in kitchen.split_food(food, Vector2.RIGHT):
			var pair: Array = kitchen.split_food(first, Vector2.DOWN)
			if pair.is_empty(): parts.append(first)
			else: parts.append_array(pair)
	else: parts.append(food)
	await tick(18)
	return parts

func aim_for(parts: Array) -> Vector2:
	for part in parts:
		if not is_instance_valid(part): continue
		for radius in [0, 4, 8, 13, 18, 23, 28]:
			for a in 8:
				var p: Vector2 = part.position + Vector2.from_angle(a * TAU / 8.0) * radius
				if kitchen._food_at(p) == part: return p
	return Vector2.INF

func count_inside(parts: Array) -> int:
	var count := 0
	for part in parts:
		if is_instance_valid(part) and pan.contains(part.position) and part.get_meta("enrolled", false): count += 1
	return count

func load_pan(label: String, id: String, cuts: bool, aim: Vector2, frames: int, reset: bool = true) -> void:
	if reset:
		game.session.clear_dish()
		kitchen.clear_workspace()
		game._food_by_physics.clear()
		await tick(3)
	var parts := await stage(id, cuts)
	var source := aim_for(parts)
	check(source.is_finite() and (not cuts or parts.size() >= 3), label + " reachable board portion")
	if not source.is_finite(): return
	var destination: Vector2 = pan.point(aim)
	if frames < 0:
		# Same carry state as the end of a tap on the cold shelf.
		kitchen._pickup(parts[0])
		mouse(destination, true)
	else:
		mouse(source, true)
	for i in maxi(0, frames):
		move(source.lerp(destination, float(i+1) / frames))
		await physics_frame
	mouse(destination, false)
	var wait := 0
	while is_instance_valid(kitchen._held) and wait < 3 * Engine.physics_ticks_per_second:
		await physics_frame
		wait += 1
	var peak := 0.0
	var positions := []
	for part in parts:
		if is_instance_valid(part):
			positions.append(str(pan.local_point(part.position)))
			peak = maxf(peak, absf(part.linear_velocity.x))
	check(wait < Engine.physics_ticks_per_second, label + " hand released within one second")
	check(peak < 110.0, label + " sideways speed is controlled")
	await tick(Engine.physics_ticks_per_second)
	var arrived := count_inside(parts)
	var settled := []
	for part in parts:
		if is_instance_valid(part): settled.append(str(pan.local_point(part.position)))
	var record := {"label":label, "parts":parts.size(), "landed":arrived, "wait_ticks":wait, "vx":peak, "release":positions, "settled":settled}
	print(JSON.stringify(record))
	observations.append(record)
	check(arrived == parts.size(), label + " every piece landed and stayed registered")
	check(pan.on_stove(), label + " no accidental pan grab")
	if cuts or arrived < parts.size(): await capture(label)

func carry(label: String, target: Vector2, in_sink: bool, parts: Array) -> void:
	var handle: Vector2 = pan.point(Vector2(1000, 580))
	var start: Vector2 = pan.rigid.position
	mouse(handle, true)
	check(pan.active, label + " grab painted handle")
	mouse(handle + target - start, false)
	check(not pan.active and pan.rigid.position.distance_to(start) < 5.0, label + " let go without snapping")
	var trace := []
	for step in (3 * Engine.physics_ticks_per_second):
		await physics_frame
		if step % 6 != 0: continue
		for part in parts:
			if not is_instance_valid(part) or part.get_meta("id", "") != "mushroom": continue
			trace.append([step, str(pan.rigid.position), str(pan.local_point(part.position)), str(part.linear_velocity - pan.rigid.linear_velocity), part.get_contact_count()])
	var arrived := count_inside(parts)
	var record := {"trace":trace, "label":label, "target":str(target), "center":str(pan.rigid.position), "angle":pan.angle, "landed":arrived}
	print(label, " on support ", pan.rigid.position, " parts ", arrived)
	observations.append(record)
	check(pan.under_tap() if in_sink else pan.on_stove(), label + " seats on support")
	check(arrived == parts.size(), label + " level transport keeps ingredients")
	await capture(label)

func tap_knob() -> void:
	# Open and close the live faucet at the painted left knob.
	# The back strip is above the food. The old lower target now points
	# into the middle of the loaded vessel, where a slice has priority.
	var p: Vector2 = pan.faucet_art.TAP_LEFT
	check(not pan.contains(p) and pan.faucet_art.hits_handle(p), "handle remains clear of a loaded pan")
	mouse(p,true)
	mouse(p,false)

func check_stream() -> void:
	tap_knob()
	check(pan.faucet_on, "painted knob opens the tap with the pan in place")
	await tick(28)
	var impact: Vector2 = pan.tap_impact()
	check(impact.is_finite() and pan.contains(impact) and pan.water_ml > 5.0, "visible stream lands inside the bowl and fills it")
	await capture("running")
	if "--check-towels" in OS.get_cmdline_user_args():
		for tool in [kitchen.sponge, kitchen.cloth]:
			check(tool.z_index < pan.pan_back.z_index or not pan.contains(tool.position), "parked cleaning tools do not float over food")
	var handle: Vector2 = pan.point(Vector2(1000,580))
	mouse(handle,true)
	await tick(6)
	check(pan.active and pan.under_tap(), "a stationary held pan keeps catching water")
	await capture("held")
	check(pan.pan_back.visible and pan.faucet_art.visible, "spout stays in front while catching water")
	mouse(handle,false)
	await tick(10)
	tap_knob()
	check(not pan.faucet_on, "tap closes without draining or grabbing")
	await tick(5)
	var level: float = pan.water_ml
	await tick(14)
	check(absf(pan.water_ml-level) < .5, "no phantom stream after closing")

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.unfocusable = true
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true, "repository_path":"user://pan-landing/book.json", "shift_seconds":600.0, "locale":"en" if "--english" in OS.get_cmdline_user_args() else "zh"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	if "--bare" in OS.get_cmdline_user_args(): game.truck_room.hide()
	kitchen = game.world
	kitchen.set_controls_enabled(true)
	pan = kitchen.pan
	pan.move_to(pan.home_offset())
	await tick(20)
	print("VIEWPORT ", root.get_texture().get_size(), " ", game.context.get("locale"))
	check(pan.on_stove(), "initial level stove")
	if "--overhead" in OS.get_cmdline_user_args():
		check(kitchen.cutting_board.rect().size.y > 105.0, "the extended worktop uses the matching deep cutting surface")
		var frame: Transform2D = kitchen.get_global_transform_with_canvas()
		check(frame.x.is_equal_approx(.9*Vector2.RIGHT) and frame.y.is_equal_approx(.9*Vector2.DOWN) and (frame * kitchen.cutting_board.rect().get_center()).distance_to(Vector2(773.5,719.8)) < 1, "the counter preserves aspect and the projected board centre")
		check(pan.faucet_art.TRUCK_TAP.size.x >= 64.0, "real enlarged tap is loaded")
	var handle: Vector2 = pan.point(Vector2(1046,580))
	var start: Vector2 = pan.rigid.position
	mouse(handle,true)
	check(pan.active, "far end of handle accepts a click")
	move(handle + Vector2(-4,2))
	await tick(12)
	mouse(handle + Vector2(-4,2), false)
	await tick(30)
	check(pan.rigid.position.distance_to(start) < 5.0 and pan.on_stove(), "small tremor leaves pan at rest")
	# Near the right wall, the stream must hit the bowl above the front lip.
	var tap: Vector2 = pan.faucet_art.outlet()
	const mouth = preload("res://modules/restaurant/world/pan_geometry.gd")
	pan.move_to(Vector2(tap.x - 810.3 - 156.0, pan.sink_offset().y))
	var impact: Vector2 = pan.tap_impact()
	var contact: Vector2 = pan.local_point(impact)
	check(impact.is_finite() and contact.y < mouth.front_y(contact.x), "off-centre stream ends behind the front lip")
	pan.move_to(pan.home_offset())
	await tick(10)
	await load_pan("click","mushroom",false,Vector2(805,590),-1)
	await load_pan("left-rim","carrot",false,Vector2(690,580),0)
	await load_pan("right-rim","chicken",false,Vector2(929,582),7)
	await load_pan("near-rim","carrot",true,Vector2(810,624),13)
	await load_pan("batch","carrot",true,Vector2(707,565),0)
	await load_pan("add","mushroom",false,Vector2(780,596),22,false)
	check(count_inside(kitchen._foods.get_children()) == kitchen._foods.get_child_count(), "second addition preserves previous slices")
	if not "--full-pan" in OS.get_cmdline_user_args():
		await load_pan("center","carrot",false,Vector2(810,582),6)
	else:
		check(kitchen._foods.get_child_count() == 5, "all five pieces still present before carrying two portions")
	var parts: Array = kitchen._foods.get_children()
	check(not parts.is_empty() and count_inside(parts) > 0, "loaded pan before transfer")
	await carry("sink",pan.PIVOT + pan.sink_offset() + Vector2(45,-58),true,parts)
	await check_stream()
	await carry("stove",pan.PIVOT + pan.home_offset() + Vector2(-55,18),false,parts)
	if not out_dir.is_empty():
		var receipt := FileAccess.open(out_dir.path_join("pan.json"),FileAccess.WRITE)
		receipt.store_string(JSON.stringify({"checks":checks,"failures":failures,"physics_hz":Engine.physics_ticks_per_second,"size":str(root.get_texture().get_size()),"locale":game.context.get("locale"),"samples":observations}, "  "))
		receipt.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)

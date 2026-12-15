extends SceneTree

const Restaurant := preload("res://modules/restaurant/restaurant.tscn")
const Turner := preload("res://modules/restaurant/world/spatula_tool.gd")
var out := ""
var failures: Array[String] = []
var checks := 0
var angles := {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out = arg.trim_prefix("--qa-out=")
	run.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		printerr(message)

func input(at: Vector2, kind: String) -> void:
	var event: InputEventMouse
	if kind == "move":
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = kind == "down"
		event = button
	event.position = at
	event.global_position = at
	root.push_input(event,true)

func sweep(from: Vector2, to: Vector2, steps: int) -> void:
	input(from,"down")
	for i in range(1,steps+1):
		input(from.lerp(to,i/float(steps)),"move")
		await process_frame

func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))

func finish(game: Node) -> void:
	var report := FileAccess.open(out.path_join("turner.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"angles_degrees":angles}, "  "))
	report.close()
	print("TURNER checks=", checks, " failures=", failures)
	game.world.audio.stop_all()
	game.queue_free()
	await process_frame
	quit(int(not failures.is_empty()))

func run() -> void:
	var english := "--english" in OS.get_cmdline_user_args()
	root.size = Vector2i(960,540) if english else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var game := Restaurant.instantiate()
	game.configure({"food_truck":true,"locale":"en" if english else "zh","repository_path":"user://qa/turner.json"})
	root.add_child(game)
	for yaw: float in [-.32,.65,1.40]:
		for pose_angles: Vector2 in [Vector2(Turner.STIR_PITCH,Turner.STIR_ROLL),
				Vector2(Turner.LIFT_PITCH,Turner.LIFT_ROLL)]:
			var orientation := Turner._turner_basis(yaw,pose_angles.x,pose_angles.y)
			check(is_equal_approx(orientation.x.angle_to(Turner._handle_axis(orientation)),Turner.NECK_ANGLE),
				"the neck is rigid through the wrist motion")
			var face := Turner.turner_projection(yaw,pose_angles.x,pose_angles.y,0.0,1.0)
			var handle := Turner.turner_handle_pose(face,51.0,yaw,pose_angles.x,pose_angles.y,0.0,1.0)
			check((face*Vector2(51,4)).distance_to(handle*Vector2(51,4))<.001,
				"the painted shoulder meets along its full width")
			check(handle.x.length()>.82,"the working pose retains the handle length")
			var left := Turner.neck_center(face,handle,50.5,51.0,20.0)
			var middle := Turner.neck_center(face,handle,51.0,51.0,20.0)
			var right := Turner.neck_center(face,handle,51.5,51.0,20.0)
			check(absf((middle-left).angle_to(right-middle)) < .03,
				"the visible neck turns smoothly across its center")
	await create_timer(.35).timeout
	var world: Node2D = game.world
	check(world.spawn_ingredient(game._definition("carrot")), "take a real carrot")
	var carrot: RigidBody2D = world._held
	world.drop_into_pan()
	await create_timer(1.18).timeout
	check(world.pan.contains_food(carrot),"carrot rests on the actual skillet")
	var lens: Control = game.pan_closeup
	lens.enter()
	await create_timer(.31).timeout
	check(lens.visible and lens.pieces.has(carrot.get_instance_id()),"same ingredient in the overhead shot")
	if not lens.pieces.has(carrot.get_instance_id()): await finish(game);return
	await capture("resting-on-cloth")
	var rest_grip: Vector2 = Turner.metal_point(Vector2(178,0),lens._neck(),lens.PARK_ANGLE,
		lens.REST_PITCH,lens.REST_ROLL,lens.CAMERA_ELEVATION,lens.REST_SCALE)+lens.PARK
	check(lens._tool_hit(rest_grip) and lens._rest_grip(rest_grip,0.0).distance_to(Vector2(178,0))<.01,
		"pickup uses the same intact handle seen on the towel")
	input(rest_grip,"down")
	await create_timer(.15).timeout
	await capture("grip-from-cloth")
	check(lens._lifting and lens._painted_head.distance_to(lens.PARK)<40.0,
		"lifting from the grip keeps the head close to the cloth")
	input(rest_grip,"up")
	await create_timer(.28).timeout
	var part: Dictionary = lens.pieces[carrot.get_instance_id()]
	var at: Vector2 = part.art.position
	var dry: float = carrot.get_meta("thermal",{}).get("stir_work",0.0)
	var empty: Vector2 = lens.CENTER+Vector2(-195,-126)
	await sweep(empty,empty+Vector2(70,0),8)
	input(empty+Vector2(70,0),"up")
	check(float(carrot.get_meta("thermal",{}).get("stir_work",0.0))==dry,"empty sweep cannot agitate the food")
	await sweep(at-Vector2(68,0),at+Vector2(32,0),12)
	await capture("low-sweep")
	angles.push_roll = rad_to_deg(lens._wrist_roll)
	var push_yaw: float = lens._turner_angle(lens._painted_head)
	var push_pose := Turner.turner_projection(push_yaw,lens._wrist_pitch,lens._wrist_roll,lens.CAMERA_ELEVATION,1.0)
	var push_handle := Turner.turner_handle_pose(push_pose,lens._neck(),push_yaw,
		lens._wrist_pitch,lens._wrist_roll,lens.CAMERA_ELEVATION,1.0)
	angles.push_face = rad_to_deg(push_pose.x.angle())
	angles.push_handle = rad_to_deg(push_handle.x.angle())
	check(angles.push_face >= -65.0 and angles.push_face <= -38.0,
		"the blade enters at an angle across the food")
	check(angles.push_handle >= -30.0 and angles.push_handle <= -9.0 and push_handle.x.length()>.82,
		"the pushing grip angles up and right like the reference")
	check(float(carrot.get_meta("thermal",{}).get("stir_work",0.0))>dry,"low sweep moves the actual food")
	check(lens._last_flip.is_empty() and not carrot.get("turning"),"horizontal sweep never launches a piece")
	check(lens._turner_on_pan() and lens._blade_below_food.get_index()<part.art.get_index(),"food can overlap the working face")
	input(at+Vector2(32,0),"up")
	await create_timer(.38).timeout
	at = part.art.position
	var forward: Vector2 = lens._scoop_direction(at)
	var entry := at-forward*60.0
	var exit := at+forward*59.0
	input(entry,"down")
	var open_face: float = absf(lens._wrist_roll)
	for step in range(1,15):
		input(entry.lerp(exit,step/14.0),"move")
		await process_frame
		open_face = minf(open_face,absf(lens._wrist_roll))
	angles.scoop_roll = rad_to_deg(open_face)
	check(angles.scoop_roll < 33.0,"the leading edge lowers below food before the turn")
	var lifted: bool = lens._last_flip.has(carrot.get_instance_id())
	check(lifted,"a loaded forward scoop can lift and turn the same carrot")
	await create_timer(.08).timeout
	await capture("loaded-lift")
	angles.lift_roll = rad_to_deg(lens._wrist_roll)
	var lift_yaw: float = lens._turner_angle(lens._painted_head)
	var lift_pose := Turner.turner_projection(lift_yaw,lens._wrist_pitch,lens._wrist_roll,lens.CAMERA_ELEVATION,1.0)
	var lift_handle := Turner.turner_handle_pose(lift_pose,lens._neck(),lift_yaw,
		lens._wrist_pitch,lens._wrist_roll,lens.CAMERA_ELEVATION,1.0)
	angles.lift_handle = rad_to_deg(lift_handle.x.angle())
	if lifted:
		check(absf(angles.lift_roll) <= 24.0 and angles.lift_handle >= -35.1 and angles.lift_handle <= -8.0,
			"the face opens to support food while the grip stays in the right hand")
	input(at+forward*59.0,"up")
	await create_timer(.82).timeout
	check(world.pan.contains_food(carrot) and not carrot.get("turning"),"flipped piece lands back in the skillet")
	check(lens._painted_head.distance_to(lens.PARK)<2.0,"release puts the turner back on the towel")
	lens.leave(true)
	await create_timer(.12).timeout
	var tool: Node2D = world._spatula
	var from: Vector2 = world.to_local(tool.to_global(Vector2(-7,0)))
	check(tool.can_pick(from),"counter still has the original physical turner")
	# Match the click pickup in truck_interior. A drag without a held button
	# ends as soon as Windows delivers a hover, even during a screenshot.
	tool.take(from,true)
	check(tool.active and tool.click_carry,"click pickup holds the turner without a drag")
	await create_timer(.45).timeout
	await capture("counter-grip")
	angles.counter_roll = rad_to_deg(tool._metal_roll)
	check(tool.active and absf(tool._metal_roll) >= deg_to_rad(37),
		"counter grip keeps the same raised working blade")
	tool.release_tool()
	await finish(game)

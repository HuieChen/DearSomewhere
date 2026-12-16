extends SceneTree

var Restaurant: PackedScene
var Turner: GDScript
var out := ""
var failures: Array[String] = []
var checks := 0
var angles := {}

func _initialize() -> void:
	var patch := OS.get_environment("TURNER_PATCH")
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	Turner = load("res://modules/restaurant/world/spatula_tool.gd")
	Restaurant = load("res://modules/restaurant/restaurant.tscn")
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
			var orientation: Basis = Turner._turner_basis(yaw,pose_angles.x,pose_angles.y)
			check(is_equal_approx(asin(orientation.x.z),pose_angles.x),
				"the whole shaft rises as one piece")
			var pose: Transform2D = Turner.turner_projection(yaw,pose_angles.x,pose_angles.y,0.0,1.0)
			var along_blade := (pose*Vector2(36,0))-(pose*Vector2(-36,0))
			var along_grip := (pose*Vector2(211,0))-(pose*Vector2(70,0))
			check(absf(along_blade.angle_to(along_grip))<.001,
				"blade and shaft stay aligned through both poses")
			check(pose.x.length()<.82 and pose.x.length()>.48,
				"raising the whole tool visibly foreshortens its length")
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
	var rest_grip: Vector2 = lens._rest_pose(0.0)*Vector2(178,0)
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
	await sweep(at+Vector2(68,0),at-Vector2(32,0),12)
	await capture("low-sweep")
	angles.push_pitch = rad_to_deg(lens._wrist_pitch)
	var press_contact: Vector2 = lens._last
	var push_pose = lens._working_pose(press_contact)
	# Place the *projected* neck under this whole ingredient without
	# moving the food. The top layer must begin beyond its silhouette.
	var covered_pose = lens._working_pose(at)
	covered_pose.origin += at-covered_pose.face(Vector2(lens.Hand.NECK,0))
	var seam:float = lens._shaft_start(covered_pose)
	check(seam>lens.Hand.NECK and seam<lens.Hand.TIP,"whole food covers the root, not the entire grip")
	for y:float in [-8,0,8]:
		check(not Geometry2D.is_point_in_polygon(covered_pose.face(Vector2(seam,y)),part.surface),
			"raised strip starts clear of food at "+str(y))
	var tip := Vector2(230,0)
	var grip_vec:Vector2 = push_pose.face(tip)-push_pose.face(lens.BLADE_LIP)
	var neck := Vector2(lens.Hand.NECK,0)
	angles.push_blade = push_pose.face(neck).distance_to(push_pose.face(lens.BLADE_LIP))
	angles.push_shaft = push_pose.face(neck).distance_to(push_pose.face(tip))
	var diameter:float = lens.RIM*2
	check(angles.push_blade>diameter*.097 and angles.push_blade<diameter*.115,"working blade supports a tenth of the pan")
	check(angles.push_shaft>diameter*.50 and angles.push_shaft<diameter*.58,"grip remains in reach without covering the pan")
	angles.push_handle = rad_to_deg(grip_vec.angle())
	angles.push_length = grip_vec.length()/((lens.Hand.TIP-lens.BLADE_LIP.x)*lens.Hand.FLAT_SIZE.x)
	angles.push_height = push_pose.end_height()
	angles.push_rendered_pitch = rad_to_deg(asin(push_pose.axes.x.z))
	check(angles.push_pitch>=68.0 and angles.push_pitch<=70.0 and angles.push_height>460.0,
		"grip rises high above the pan")
	angles.flat = (lens._rest_pose(0.0)*tip).distance_to(lens._rest_pose(0.0)*lens.BLADE_LIP)
	angles.push = grip_vec.length()
	angles.push_clearance = push_pose.face(tip).distance_to(lens.CENTER)-lens.RIM
	check(angles.flat>diameter*.58 and angles.flat<diameter*.60 and angles.push_length>1.02 and angles.push_length<1.32,
		"the high handle looks bigger as it comes closer")
	check(angles.push_clearance>30,"grip crosses the near rim")
	check(push_pose.face(lens.BLADE_LIP).distance_to(press_contact)<.01,
		"the spatula lip, not its middle, reaches the drag point")
	check(angles.push_handle>=42.5 and angles.push_handle<=88.0 and grip_vec.y>absf(grip_vec.x),
		"the grip points toward the near edge of the skillet")
	var far_radius:float = push_pose.project(Vector3(0,14,0)).distance_to(push_pose.project(Vector3(0,-14,0)))
	var near_radius:float = push_pose.project(Vector3(355,14,0)).distance_to(push_pose.project(Vector3(355,-14,0)))
	angles.near_magnification = near_radius/far_radius
	check(angles.near_magnification>1.10 and angles.near_magnification<1.32,
		"subtle perspective keeps the painted grip slim while raised")
	var breadth:float=push_pose.face(Vector2(0,31.5)).distance_to(push_pose.face(Vector2(0,-31.5)))
	check(breadth>diameter*.17 and breadth<diameter*.20,"blade stays visible without hiding neighbouring food")
	# Measure the projected model, not just the desired wrist angle.
	var saved_pitch:float=lens._wrist_pitch
	var upright = lens._working_pose(lens.CENTER)
	lens._wrist_pitch=lens.SCOOP_PITCH
	var dipped = lens._working_pose(lens.CENTER)
	lens._wrist_pitch=saved_pitch
	angles.centre_dip=rad_to_deg(asin(upright.axes.x.z)-asin(dipped.axes.x.z))
	check(angles.centre_dip>4.0 and dipped.face(neck).distance_to(lens.CENTER)>upright.face(neck).distance_to(lens.CENTER)+8.0,
		"the blade visibly dips at centre without losing the mouse anchor")
	for at_pan:Vector2 in [lens.CENTER+Vector2(-230,0),lens.CENTER+Vector2(230,0),lens.CENTER+Vector2(0,-230),lens.CENTER+Vector2(0,230)]:
		var near_pose = lens._working_pose(at_pan)
		var v:Vector2 = near_pose.face(tip)-near_pose.face(lens.BLADE_LIP)
		check(v.y>0 and v.angle()>.74 and near_pose.end_height()>400,"cook stays on near side around pan")
	for i in 32:
		var rim:Vector2 = lens._head_point(lens.CENTER+Vector2.RIGHT.rotated(i*TAU/32.0)*lens.RIM)
		var rim_pose = lens._working_pose(rim)
		var inside := true
		for section:Vector2 in [Vector2(230,-8),Vector2(230,8),Vector2(222,-8),Vector2(222,8)]:
			for point:Vector2 in [rim_pose.face(section),rim_pose.face(section,-lens.Hand.EDGE_DEPTH)]:
				if not Rect2(Vector2.ZERO,lens.size).has_point(point): inside=false
				if lens.HEAT_LABEL.has_point(point): inside=false
				if point.distance_to(Vector2(1326,673))<110.0: inside=false
		check(inside and rim_pose.face(lens.BLADE_LIP).distance_to(rim)<.01,
			"complete end cap stays on screen without moving contact at rim "+str(i))
	check(float(carrot.get_meta("thermal",{}).get("stir_work",0.0))>dry,"low sweep moves the actual food")
	check(lens._last_flip.is_empty() and not carrot.get("turning"),"horizontal sweep never launches a piece")
	check(lens._turner_on_pan() and lens._blade_below_food.get_index()<part.art.get_index(),"food can overlap the working face")
	input(at-Vector2(32,0),"up")
	await create_timer(.38).timeout
	at = part.art.position
	var forward: Vector2 = lens._scoop_direction(at)
	var entry := at-forward*60.0
	var exit := at+forward*59.0
	input(entry,"down")
	var lowest_pitch: float = lens._wrist_pitch
	for step in range(1,15):
		input(entry.lerp(exit,step/14.0),"move")
		await process_frame
		lowest_pitch = minf(lowest_pitch,lens._wrist_pitch)
		if step==6: await capture("scoop-entry")
	angles.scoop_pitch = rad_to_deg(lowest_pitch)
	check(angles.scoop_pitch>=48.0 and angles.scoop_pitch<=54.0,
		"the lip reaches under the food while the handle remains raised")
	var lifted: bool = lens._last_flip.has(carrot.get_instance_id())
	check(lifted,"a loaded forward scoop can lift and turn the same carrot")
	await create_timer(.08).timeout
	await capture("loaded-lift")
	angles.lift_pitch = rad_to_deg(lens._wrist_pitch)
	var lift_pose = lens._working_pose(lens._last)
	var lifted_grip:Vector2 = lift_pose.face(tip)-lift_pose.face(lens.BLADE_LIP)
	angles.lift_handle = rad_to_deg(lifted_grip.angle())
	angles.lift_blade = lift_pose.face(neck).distance_to(lift_pose.face(lens.BLADE_LIP))
	check(angles.lift_blade>diameter*.09 and angles.lift_blade<diameter*.11,"lift keeps a visible supporting face")
	angles.lift_shaft = lift_pose.face(neck).distance_to(lift_pose.face(tip))
	# The projected length varies as the wrist comes up. Check the same
	# rigid model at the measured pitch and guard the visible scale too.
	var grip_model = lens.Hand.new(lens._turner_angle(lens._last),lens._working_pitch(lens._last),lens._wrist_roll,Vector2.ZERO)
	var projected:float = grip_model.face(neck).distance_to(grip_model.face(tip))
	check(absf(angles.lift_shaft-projected)<.15 and absf(angles.lift_shaft/angles.push_shaft-1.0)<.04,
		"raised handle has a continuous rigid projection and stays within four percent of the push")
	angles.lift = lifted_grip.length()
	angles.lift_height = lift_pose.end_height()
	angles.lift_rendered_pitch = rad_to_deg(asin(lift_pose.axes.x.z))
	angles.lift_clearance = lift_pose.face(tip).distance_to(lens.CENTER)-lens.RIM
	check(angles.lift_clearance>24 and angles.lift>angles.flat,"lift still projects beyond the rim")
	check(angles.lift_pitch>angles.push_pitch and angles.lift_pitch<=73.0 and
		angles.lift_handle>=42.5 and angles.lift_handle<=88.0 and lift_pose.end_height()>angles.push_height,
		"the straight grip comes up towards the eye for the toss")
	if lifted:
		check(carrot.get("turning") and part.art.z_index>lens._top.z_index,
			"the physical bite is in the air and drawn above the raised shaft")
	input(at+forward*59.0,"up")
	await create_timer(.82).timeout
	check(world.pan.contains_food(carrot) and not carrot.get("turning"),"flipped piece lands back in the skillet")
	check(lens._hover_carry and not lens._turner_on_pan(),"tap pickup stays in hand after a stroke")
	input(rest_grip,"down")
	input(rest_grip,"up")
	await create_timer(.32).timeout
	check(lens._painted_head.distance_to(lens.PARK)<2.0,"tap on the towel puts the turner back")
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
	angles.counter_pitch = rad_to_deg(tool._metal_pitch)
	check(tool.active and absf(tool._metal_pitch) >= deg_to_rad(40),
		"counter grip keeps the same raised working blade")
	tool.release_tool()
	await finish(game)

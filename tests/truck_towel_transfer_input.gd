extends SceneTree
## Feed actual mouse events into the skillet at small and wide sizes.
## Change packet density without changing the path or rendered frame budget.
var out := OS.get_environment("SHOP_QA_DIR")
var english := OS.get_environment("SHOP_QA_LANG")=="en"
var issues:Array[String] = []
var checks := 0
var lens:Control
var game:Node
var food:RigidBody2D
var samples := {}

func _initialize() -> void:
	var patch := OS.get_environment("SHOP_QA_PATCH")
	if out.is_empty() or not "--final-save=user://qa/shops.json" in OS.get_cmdline_user_args():
		quit(2)
		return
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	create_timer(64).timeout.connect(func():quit(8))
	run.call_deferred()

func check(ok:bool, label:String) -> void:
	checks += 1
	if not ok:
		issues.append(label)
		printerr("MISS ",label)

func pointer(at:Vector2, kind:String) -> void:
	var e: InputEventMouse
	if kind in ["drag","move"]:
		e = InputEventMouseMotion.new()
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_RIGHT if kind.begins_with("right") else MOUSE_BUTTON_LEFT
		b.pressed = kind in ["down","right-down"]
		e = b
	if kind in ["down","drag"]: e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = at
	e.global_position = at
	root.push_input(e,true)

func snap(tag:String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(tag+".png"))==OK,"captured "+tag)

func fresh() -> void:
	game = load("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en" if english else "zh","repository_path":"user://qa/gesture.json"})
	root.add_child(game)
	await create_timer(.35).timeout
	check(game.world.spawn_ingredient(game._definition("carrot")), "take carrot")
	food = game.world._held
	game.world.drop_into_pan()
	await create_timer(1.18).timeout
	lens = game.pan_closeup
	lens.enter()
	await create_timer(.35).timeout
	check(lens.pieces.has(food.get_instance_id()),"project same carrot")

func close_scene() -> void:
	lens.leave(true)
	game.world.audio.stop_all()
	game.queue_free()
	await process_frame

func work() -> float:
	return food.get_meta("thermal").stir_work

func position_of_bite() -> Vector2:
	return lens.pieces[food.get_instance_id()].art.position

func pickup_without_swivel() -> void:
	for x:float in [0.0,115.0,211.0]:
		var p:Vector2 = lens._rest_pose(0.0)*Vector2(x,0)
		pointer(p,"move")
		await create_timer(.16).timeout
		var parked:Transform2D = lens._rest_pose(lens._hover_height)
		pointer(p,"down")
		var deviation := 0.0
		for j in 14:
			await RenderingServer.frame_post_draw
			var model = lens._carry_pose()
			for end in [lens.Hand.LIP,Vector2(230,0),Vector2(-20,-27),Vector2(18,28)]:
				deviation = maxf(deviation,(parked*end).distance_to(model.face(end)))
		check(deviation<.025,"stationary grip stays flat over cloth at "+str(x))
		samples["deviation_"+str(x)]=deviation
		pointer(p,"right-down")
		pointer(p,"right-up")
		pointer(p,"up")
		await create_timer(.27).timeout

func drag_from_towel() -> void:
	var center:Vector2 = lens.CENTER
	var first:Vector2 = lens._rest_pose(0.0)*Vector2(210,0)
	var target := position_of_bite()
	var dry := work()
	pointer(first,"move")
	await create_timer(.11).timeout
	pointer(first,"down")
	var min_gap := INF
	var tail_gap := INF
	for i in 9:
		await RenderingServer.frame_post_draw
		var held=lens._carry_pose()
		for x:float in [222.0,230.0]:
			for y:float in [-8.0,8.0]:
				for d:float in [0.0,-lens.Hand.EDGE_DEPTH]:
					tail_gap=minf(tail_gap,lens.PAN_ACTIONS_AT.x-held.face(Vector2(x,y),d).x)
		for corner in [Vector2(-40,31.5),Vector2(-40,-31.5)]:
			var y:float=held.face(corner).y
			min_gap=minf(min_gap,y-lens.back.get_rect().end.y)
	check(min_gap>4.0,"raised tip clears back throughout lift")
	samples["clearance"]=min_gap
	samples["tail_clearance"]=tail_gap
	check(tail_gap>4.0,"raised grip clears oil controls throughout lift")
	await snap("01-pickup")
	check(lens._lifting and lens._painted_head.distance_to(lens.PARK)<30,"far grip stays over towel on pickup")
	var raised = lens._carry_pose()
	check(is_zero_approx(raised.end_height()) and is_equal_approx(lens._carry_angle,lens.PARK_ANGLE),"waiting at pickup preserves the resting pitch and yaw")
	var flat_length:float = lens.Hand.FLAT_SIZE.x*(lens.Hand.TIP-lens.Hand.LIP.x)
	check(absf(raised.face(lens.Hand.LIP).distance_to(raised.face(Vector2(lens.Hand.TIP,0)))-flat_length)<.01,"no magnification at pickup")
	check(raised.face(lens._from_grip).distance_to(first)<3.0,"hovered grip remains in hand")
	samples["pickup_error"] = raised.face(lens._from_grip).distance_to(first)
	var prev:Vector2 = lens._painted_head
	var backwards := 0.0
	var longest := 0.0
	var prev_min := 9999.0
	var trace:Array = []
	var approach := Vector2(center.x-lens.LIP_RANGE-2.0,center.y)
	for i in range(1,25):
		var cursor := first.lerp(approach,i/24.0)
		pointer(cursor,"drag")
		await process_frame
		if i in [7,13,17,24]: await snap("02-transfer-%02d"%i)
		var head:Vector2 = lens._last
		var model=lens._carry_pose()
		longest=maxf(longest,model.face(lens.Hand.LIP).distance_to(model.face(Vector2(lens.Hand.TIP,0))))
		trace.append([cursor.x,cursor.y,head.x,head.y,lens._carry_angle])
		backwards = maxf(backwards,prev.x-head.x)
		prev_min = minf(prev_min,head.y)
		prev = head
	samples["max_reach_ratio"]=longest/flat_length
	check(longest/flat_length<1.116,"no perspective spike during transfer")
	check(lens._lifting and work()==dry,"no invisible stir over rim")
	check(backwards<1.0 and prev_min>60.0,"forward movement does not hook back or leave frame")
	var inside := approach+Vector2(6,0)
	pointer(inside,"drag")
	await process_frame
	await snap("03-rim")
	var rim_error:float = lens._painted_head.distance_to(prev)
	check(rim_error<12.0 and not lens._lifting,"blade keeps contact on entry")
	check(work()==dry,"small rim crossing does not touch distant food")
	samples["transfer"] = {"backwards":backwards,"rim_error":rim_error,"trace":trace}
	var stop := target+Vector2(20,0)
	var start_x := food.position.x
	for i in range(1,17):
		pointer(inside.lerp(stop,i/16.0),"drag")
		await process_frame
	await snap("04-push")
	check(work()>dry and not food.turning,"cloth to bite under one press")
	await create_timer(.14).timeout
	check(absf(food.position.x-start_x)>.5,"actual lateral push")
	pointer(stop,"right-down")
	pointer(stop,"right-up")
	pointer(stop,"up")
	await create_timer(.34).timeout
	await snap("05-rest")
	check(lens.visible and lens._painted_head.distance_to(lens.PARK)<1 and not food.turning,"right click settles on cloth")
	var before := work()
	pointer(first,"down")
	pointer(Vector2(288,285),"drag")
	await process_frame
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	pointer(target,"up")
	await create_timer(.31).timeout
	check(lens._painted_head.distance_to(lens.PARK)<1 and work()==before,"focus loss before entry releases without a stroke")
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)

func stroke(label:String, offset:Vector2, packets:int, frames:int, flip:bool) -> float:
	var target := position_of_bite()
	var start := target-offset*.5
	var dry := work()
	var face:int = food.get_meta("thermal").contact_face
	var id := food.get_instance_id()
	var finish := start+offset
	var gain := 0.0
	pointer(start,"move")
	pointer(start,"down")
	for f in frames:
		for i in range(1,packets+1):
			pointer(start.lerp(finish,(f*packets+i)/float(packets*frames)),"drag")
		if frames>1: await process_frame
		if label=="draw" and f==5: await snap("06-under")
	if frames==1 and packets==1:
		# The final motion and release share a frame.
		pointer(finish,"up")
	gain = work()-dry
	var lifted:bool = lens._last_flip.has(id)
	check(lifted==flip,label+" physical takeoff")
	if flip:
		await create_timer(.065).timeout
		await snap("07-"+label)
		if lifted: check(food.turning and lens.pieces[id].art.z_index>lens._top.z_index,label+" lifted above handle")
	if frames!=1 or packets!=1: pointer(finish,"up")
	await create_timer(.84).timeout
	var after:int = food.get_meta("thermal").contact_face
	check(after!=face if flip else after==face,label+" actual change of side")
	check(game.world.pan.contains_food(food) and not food.turning and lens.pieces.has(id),label+" landed in same pan")
	check(lens._painted_head.distance_to(lens.PARK)<1,label+" returned to towel")
	check(gain>0.0,label+" measurable contact")
	samples[label]={"gain":gain,"lifted":lifted,"before":face,"after":after}
	if label=="draw":await snap("08-landing")
	return gain

func tap_one() -> void:
	var p:Vector2 = lens._rest_pose(0.0)*Vector2(170,0)
	pointer(p,"down")
	pointer(p,"up")
	await process_frame
	var at:=position_of_bite()
	var before:int=food.get_meta("thermal").contact_face
	pointer(at,"move")
	await create_timer(.18).timeout
	check(lens._poised==food.get_instance_id() and lens._under.is_finite() and position_of_bite().y<at.y and not food.turning,"lip slips underneath without moving or flipping a bite")
	await snap("tap-aim")
	pointer(at,"down")
	pointer(at,"up")
	check(food.turning and food.get_meta("thermal").contact_face==before,"tap lifts the intended bite without exchanging faces early")
	await create_timer(.16).timeout
	await snap("tap-edge")
	await create_timer(.55).timeout
	check(not food.turning and food.get_meta("thermal").contact_face!=before and game.world.pan.contains_food(food),"tap lands once on the other face in the pan")
	pointer(at,"right-down")
	pointer(at,"right-up")

func run() -> void:
	root.size = Vector2i(960,540) if english else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await fresh()
	await pickup_without_swivel()
	await drag_from_towel()
	await close_scene()
	await fresh()
	await tap_one()
	await close_scene()
	var low := 0.0
	for n:int in [1,12]:
		await fresh()
		var gain := await stroke("flat-"+str(n),Vector2(-64,0),n,1,false)
		if n==1: low=gain
		else: check(absf(gain-low)<.012,"identical push with one or twelve packets")
		await close_scene()
	# A complete slow scoop is intentional too. A shallow version of
	# that same stroke, with the same duration, must stay on the pan.
	for mode:String in ["draw","fast","dense","slow","brush"]:
		await fresh()
		var direction:Vector2=lens._scoop_direction(position_of_bite())
		var frames := 1 if mode=="fast" else (40 if mode in ["slow","brush"] else 12)
		var span := 34.0 if mode=="brush" else 119.0
		await stroke(mode,direction*span,5 if mode=="dense" else 1,frames,mode!="brush")
		await close_scene()
	var file := FileAccess.open(out.path_join("stroke.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"issues":issues,"metrics":samples},"  "))
	file.close()
	print("GRIP_RESULT ",checks," ",issues)
	quit(int(not issues.is_empty()))

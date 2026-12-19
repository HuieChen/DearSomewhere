extends SceneTree
## Real physics and rendered frames. Only ingredient setup is direct.
## SHOP_QA_PATCH may mount a versioned build before the first scene loads.
var out := OS.get_environment("SHOP_QA_DIR")
var english := OS.get_environment("SHOP_QA_LANG") == "en"
var errors: Array[String] = []
var checks := 0
var reports := {}
var game: Node
var lens: Control
var food: RigidBody2D

func _initialize() -> void:
	if out.is_empty() or not "--final-save=user://qa/shops.json" in OS.get_cmdline_user_args():
		quit(2)
		return
	var patch := OS.get_environment("SHOP_QA_PATCH")
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	create_timer(85).timeout.connect(func(): quit(8))
	run.call_deferred()

func check(ok:bool, message:String) -> bool:
	checks += 1
	if not ok:
		printerr("MISS ", message)
		errors.append(message)
	return ok

func stroke(at:Vector2, action:String) -> void:
	var e: InputEventMouse
	if action=="drag":
		e=InputEventMouseMotion.new()
	else:
		var press:=InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT
		press.pressed=action=="down"
		e=press
	e.position=at
	e.global_position=at
	if action!="up": e.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,true)

func check_loaded_scripts() -> void:
	var patch:=OS.get_environment("SHOP_QA_PATCH")
	if patch.is_empty():return
	var archive:=ZIPReader.new()
	if not check(archive.open(patch)==OK,"update readable"):return
	var hand=lens._working_pose(lens.CENTER)
	for target in [food,lens,hand]:
		var script:GDScript=target.get_script()
		var file:=script.resource_path.trim_prefix("res://")
		var bytes:=archive.read_file(file)
		check(not bytes.is_empty() and script.source_code.to_utf8_buffer()==bytes,"loaded from update "+file)
		print("LIVE ",file," ",script.source_code.sha256_text())
	archive.close()

func start_food(item:String) -> bool:
	game=load("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en" if english else "zh","repository_path":"user://qa/flight.json"})
	root.add_child(game)
	await create_timer(.32).timeout
	if not check(game.world.spawn_ingredient(game._definition(item)),item+" taken"):return false
	food=game.world._held
	game.world.drop_into_pan()
	await create_timer(1.14).timeout
	lens=game.pan_closeup
	lens.enter()
	await create_timer(.34).timeout
	if item=="carrot":check_loaded_scripts()
	return check(lens.pieces.has(food.get_instance_id()), item+" in pan")

func blade_under(piece:Dictionary) -> bool:
	if not food.turning or not lens._turner_on_pan(): return false
	var lip:Vector2=lens._last if lens._last.is_finite() else lens._finish_point()
	var blade:PackedVector2Array=lens._blade_sweep(lip,lip)
	return not Geometry2D.intersect_polygons(piece.surface,blade).is_empty()

func try_turn(label:String, single:bool, save_frames:bool) -> void:
	var id:=food.get_instance_id()
	var piece:Dictionary=lens.pieces[id]
	var at:Vector2=piece.art.position
	var forward:Vector2=lens._scoop_direction(at)
	var from:=at-forward*60.0
	var to:=at+forward*60.0
	var side:=int(food.get_meta("thermal").contact_face)
	var mass:=food.mass
	var before:=float(food.get_meta("thermal").stir_work)
	var first_y:=food.position.y
	var trace: Array=[]
	var previous:=1.0
	var max_change:=0.0
	var minimum:=1.0
	var rise:=0.0
	var frames:=0
	var supported_frames:=0
	var swaps:=0
	var high:=0
	var left_pan:=false
	var buried:=false
	var last_side:=side
	var previous_pos:=at
	var max_jump:=0.0
	stroke(from,"down")
	if not single:
		# Make the continuous sweep take 0.2 seconds on both 30 and 60 Hz
		# renderers. The other two tries deliver just the press and release.
		var steps := clampi(roundi(.2/maxf(.001, lens.get_process_delta_time())), 2, 48)
		for step in range(1,steps+1):
			stroke(from.lerp(to,float(step)/steps),"drag")
			await RenderingServer.frame_post_draw
			if blade_under(piece): supported_frames+=1
			var during:Vector2=piece.art.position
			max_jump=maxf(max_jump,during.distance_to(previous_pos))
			previous_pos=during
			if food.height_above_pan()>5 and piece.art.z_index<=lens._top.z_index: buried=true
			if label=="carrot-1":
				check(root.get_texture().get_image().save_png(out.path_join("under-%02d.png"%step))==OK,"held snapshot")
	stroke(to,"up")
	var contact:=float(food.get_meta("thermal").stir_work)
	var start:float=lens._time
	for i in 100:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(food) or not lens.pieces.has(id):
			check(false,label+" lost projected food at "+str(i))
			break
		var h:=first_y-food.position.y
		var ratio:=float(food._roll_scale)
		var current:Vector2=piece.art.position
		var head:Vector2=lens._painted_head
		var face:=int(food.get_meta("thermal").contact_face)
		var supported:=blade_under(piece)
		if supported:supported_frames+=1
		if face!=last_side:swaps+=1
		if food.turning:
			frames+=1
			if h>5:
				high+=1
				if piece.art.z_index<=lens._top.z_index:buried=true
		if not food.get_meta("enrolled",false):left_pan=true
		max_jump=maxf(max_jump,previous_pos.distance_to(current))
		max_change=maxf(max_change,absf(previous-ratio))
		rise=maxf(rise,h)
		minimum=minf(minimum,ratio)
		trace.append([lens._time-start,current.x,current.y,head.x,head.y,h,ratio,food.linear_velocity.y,food.turning,face,food.get_meta("thermal").stir_work,supported])
		if save_frames and i in [0,2,4,6,8,10,12,14,16,18,20,22,24,28,32,38]:
			check(root.get_texture().get_image().save_png(out.path_join("%s-%02d.png"%[label,i]))==OK,"snapshot")
		previous=ratio
		previous_pos=current
		last_side=face
		if lens._time-start>.82:break
	check(frames>0 and high>0,label+" physically lifted")
	check(supported_frames>0,label+" blade visible under lifted food")
	check(not buried,label+" risen food above blade")
	check(not left_pan and game.world.pan.contains_food(food),label+" never billed or removed twice")
	check(swaps==1 and last_side!=side,label+" turned exactly once")
	check(is_equal_approx(food.mass,mass),label+" same food mass")
	check(not food.turning and is_equal_approx(food._roll_scale,1.),label+" settled shape")
	check(minimum>=(.68 if label.begins_with("mushroom") else .86),label+" whole ingredient retains volume")
	check(contact>before and is_equal_approx(contact,float(food.get_meta("thermal").stir_work)),label+" no extra stirring while airborne")
	check(lens._painted_head.distance_to(lens.PARK)<1.0,label+" turner put back")
	check(game.session.dish.size()==1,label+" one order portion")
	reports[label]={"trace":trace,"min_ratio":minimum,"rise":rise,"max_jump":max_jump,"max_roll_change":max_change,"swaps":swaps,"supported_frames":supported_frames}
	print("FLIGHT ",label," rise=",rise," ratio=",minimum," delta=",max_change," jump=",max_jump," swaps=",swaps)

func check_return(item:String) -> void:
	# A push towards the cook leaves a depth offset in the overhead view.
	# Reopening the skillet in the same tick must retain that exact offset.
	var id:=food.get_instance_id()
	var at:Vector2=lens.pieces[id].art.position
	var side:=int(food.get_meta("thermal").contact_face)
	stroke(at-Vector2(0,45),"down")
	stroke(at,"drag")
	await process_frame
	stroke(at+Vector2(0,45),"up")
	await create_timer(.46).timeout
	var record:Dictionary=lens.pieces[id]
	var before:Vector2=record.art.position
	check(record.depth>5.0 and food.get_meta("thermal").contact_face==side,item+" low push, no lift")
	lens.leave(true)
	lens.enter()
	if not check(lens.pieces.has(id),item+" same bite after view change"):return
	var after:Vector2=lens.pieces[id].art.position
	print("REOPEN ",item," from ",before," to ",after)
	check(after.distance_to(before)<1.,item+" stays in place on return")
	await create_timer(.23).timeout

func mixed_batch() -> void:
	# The second piece may sit on the first. Repeated fast changes of
	# direction must not multiply ingredients or leave a pending throw.
	if not await start_food("potato"):return
	lens.leave(true)
	if not check(game.world.spawn_ingredient(game._definition("mushroom")),"second ingredient"):return
	var second:RigidBody2D=game.world._held
	game.world.drop_into_pan()
	await create_timer(1.4).timeout
	lens.enter()
	await create_timer(.25).timeout
	var batch: Array[RigidBody2D]=[food,second]
	var initial:=food.mass+second.mass
	var lifted:Dictionary={}
	var gone:=false
	var outside:=false
	var count:=0
	for turn in 36:
		var item:=batch[turn%2]
		if not is_instance_valid(item) or not lens.pieces.has(item.get_instance_id()):
			gone=true
			break
		var at:Vector2=lens.pieces[item.get_instance_id()].art.position
		var forward:Vector2=lens._scoop_direction(at)
		if turn%3==1:forward=Vector2.RIGHT if turn%2 else Vector2.LEFT
		if turn%3==2:forward=-forward
		var a:=at-forward*63
		var b:=at+forward*72
		stroke(a,"down")
		if turn%4!=0:
			for j in range(1,5):
				stroke(a.lerp(b,j*.2),"drag")
				await process_frame
		stroke(b,"up")
		count+=1
		var until:float=lens._time+(.42 if turn%3==2 else .12)
		while lens._time<until:
			await RenderingServer.frame_post_draw
			for piece in batch:
				if not is_instance_valid(piece) or not piece.get_meta("enrolled",false) or not lens.pieces.has(piece.get_instance_id()):
					gone=true
					break
				var projected:Dictionary=lens.pieces[piece.get_instance_id()]
				if piece.height_above_pan()>5:lifted[piece.get_instance_id()]=true
				for vertex in projected.surface:
					if vertex.distance_to(lens.CENTER)>lens.RIM:outside=true
			if gone:break
		if gone:break
		if turn in [2,17,35]:check(root.get_texture().get_image().save_png(out.path_join("batch-%02d.png"%turn))==OK,"mixed snapshot")
	await create_timer(.8).timeout
	print("MIXED strokes=",count," lifted=",lifted.size()," gone=",gone," outside=",outside)
	if not check(count==36 and not gone and not outside,"rapid turns stay inside the pan"):return
	check(lifted.size()==2,"each ingredient lifted on contact")
	check(is_equal_approx(food.mass+second.mass,initial),"combined cold mass")
	check(game.session.dish.size()==2 and lens.pieces.size()==2,"two distinct pieces")
	for part in batch:
		check(not part.turning and game.world.pan.contains_food(part),"each piece settled")
	check(lens._painted_head.distance_to(lens.PARK)<1,"turner back on towel")

func last_landing_ms() -> int:
	var latest := -1
	for key in ["drop","drop_dry","pan_contact"]:
		latest = maxi(latest, int(game.world.audio._last_effect.get(key,-1)))
	return latest

func quiet_pan(item:String) -> int:
	# Wait past the audible landing and any real rebound. Watch the audio
	# event, not just velocity: a resting contact can report a nonzero speed.
	await create_timer(.92).timeout
	var began := last_landing_ms()
	var point:Vector2 = food.position
	await create_timer(1.1).timeout
	print("REST ",item," shift=",food.position.distance_to(point)," last=",began," -> ",last_landing_ms())
	check(last_landing_ms()==began,item+" no further drop while resting")
	return began

func run() -> void:
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for item:String in ["carrot","mushroom","potato","onion","tomato"]:
		if await start_food(item):
			var listen := "--landing-audio" in OS.get_cmdline_user_args()
			var before := -1
			if listen:before=await quiet_pan(item)
			for trial in 3:
				await try_turn(item+"-"+str(trial),trial!=1,trial==0 and item in ["carrot","potato"])
				if not is_instance_valid(food) or not lens.pieces.has(food.get_instance_id()):break
			if listen and is_instance_valid(food):
				check(last_landing_ms()>before,item+" a new landing still sounds")
				await quiet_pan(item+" after tosses")
			if is_instance_valid(food) and lens.pieces.has(food.get_instance_id()):await check_return(item)
			lens.leave(true)
		game.world.audio.stop_all()
		game.queue_free()
		await process_frame
	await mixed_batch()
	if is_instance_valid(game):
		if is_instance_valid(lens):lens.leave(true)
		game.world.audio.stop_all()
		game.queue_free()
		await process_frame
	var report:=FileAccess.open(out.path_join("flight.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"issues":errors,"metrics":reports}))
	report.close()
	print("GRIP_RESULT ", checks, " ", errors)
	quit(int(not errors.is_empty()))

extends "res://tests/food_truck_cooking_input.gd"
const Mount=preload("res://tests/kitchen_legacy/test_truck_render_scale.gd")

func press_at(view:Control,p:Vector2)->void:
	for kind:String in ["move","down","up"]:await pointer(view,p,kind)

func run()->void:
	var en:bool="--english" in OS.get_cmdline_user_args()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(960,540)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.unfocusable=true
	host=Mount.FixtureHost.new()
	host.preferences.values.language="en" if en else "zh"
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view=Mount.Adapter.new()
	view.host=host
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await create_timer(.65).timeout
	var game=view.kitchen
	var w=game.world
	var room=game.truck_room
	var frame:Transform2D=w.get_global_transform_with_canvas()
	var board:Rect2=frame*w.cutting_board.rect()
	check(board.get_center().distance_to(Vector2(773.5,719.8))<1 and room.table.board.is_equal_approx(board),"board stays centred on its working surface")
	check(frame.x.is_equal_approx(.9*Vector2.RIGHT) and frame.y.is_equal_approx(.9*Vector2.DOWN),"food, pan, knife and tools keep their proportions through rotation")
	var paint:TextureRect=room.canvas.get_node("TruckWindowPainting")
	check(paint.position==Vector2.ZERO and paint.size==Vector2(1600,900) and view.container.position.length()<1,"complete authored room and awning, no viewport gutters")
	check(board.encloses(room.table.painted_board) and absf(room.table.painted_board.size.aspect()-455.0/113.0)<.001,"plank keeps its original projection with room for a forgiving grip")
	var plate:Rect2=frame*w.plate.hit_rect()
	check(plate.position.x>=0 and absf(plate.size.aspect()-Vector2(w.plate.plate_mask.get_size()).aspect())<.01,"unclipped plate uses the original ceramic proportions")
	check(w.plate.hits(w.plate.center) and not w.plate.hits(w.plate.hit_rect().position),"plate picks the centre and ignores the transparent corner")
	var stove:TextureRect=room.canvas.get_node("GasRange")
	check(absf(stove.size.aspect()-stove.texture.get_size().aspect())<.01,"stove uses the painted aspect ratio")
	var ring:=stove.position+stove.size*Vector2(.5,95.0/273.0)
	check(ring.distance_to(frame*w.truck_burner.CENTER)<1,"the flame stays centred on the grate")
	var knob:Control=game._stove_knob
	check((knob.get_global_transform_with_canvas()*knob.CENTER).distance_to(stove.position+stove.size*room.BURNER_DIAL_UV)<1,"dial clicks on the painted knob")
	print("DIMENSIONS ",root.size," work area ",board," view ",frame)
	check(root.size==Vector2i(960,540),"small window")
	const PanShape=preload("res://modules/restaurant/world/pan_geometry.gd")
	check(w.pan.contains(w.pan.point(Vector2(794.42,539.75))),"a mushroom supported by the carrot just inside the rear lip is in the pan")
	check(not w.pan.contains(w.pan.point(Vector2(710,540))) and not w.pan.contains(w.pan.point(Vector2(810,537))),"the corners and space beyond the curved lip stay outside")
	var back_lip:Vector2=frame*w.pan.point(PanShape.CENTER-Vector2(0,PanShape.RADIUS.y))
	check(room.window_note.get_global_rect().end.y+8.0<=back_lip.y,"the order text clears the painted rear lip by at least eight pixels")
	check(w.lid.HOME.x<600 and w.lid.HOME.y<620,"lid rack is well clear of the grip")
	var shelf:Rect2=room.table.SILL
	var foot:Rect2=frame*Rect2(w.lid._stand.position-Vector2(59,8),Vector2(118,15))
	check(foot.get_center().distance_to(Vector2(530,646))<1,"the bracket rests on the painted window ledge")
	check(shelf.encloses(foot),"the whole metal base stays within the painted sill")
	check(foot.end.y+12<board.position.y and foot.end.x<board.position.x,"the bracket stays above the sink and clear of the board")
	check(room.window_guest.size.y==610 and room.window_note.size==Vector2(159,208),"original guest and painted order")
	check(room.window_note.first_dish_offer,"orders available without blocking practice")
	await shot_worktop("prep")
	var lens = game.pan_closeup
	var click_pan: Vector2 = frame*w.pan.point(PanShape.CENTER)
	await pointer(view,click_pan,"down")
	await pointer(view,click_pan+Vector2(-38,32),"move")
	await pointer(view,click_pan,"up")
	check(not lens.visible and not game.session.heating,"a stray sweep neither heats nor enters the skillet")
	var lens_frames: Array = []
	var capture_sequence := "--capture-lens" in OS.get_cmdline_user_args()
	var observe_lens := func():
		if not is_instance_valid(lens) or not lens.visible: return
		lens_frames.append([lens.scale, lens.modulate.a, lens._leaving,
			root.get_texture().get_image() if capture_sequence else null])
	RenderingServer.frame_post_draw.connect(observe_lens)
	await press_at(view,click_pan)
	await create_timer(.30).timeout
	check(lens.visible and not game.session.heating and w.simulation_running and not w.controls_enabled,"empty pan click enters closeup without igniting it")
	if lens.visible:
		check(lens.backdrop!=null and lens.backdrop.get_size().aspect()>1.74,"separate wide overhead artwork")
		await shot_worktop("near")
		await press_control(view,lens.back)
		await create_timer(.30).timeout
		check(not lens.visible and w.controls_enabled and w.pan.on_stove(),"return to the same physical pan")
	RenderingServer.frame_post_draw.disconnect(observe_lens)
	var opaque_full_frame := not lens_frames.is_empty()
	for i in lens_frames.size():
		var sample: Array = lens_frames[i]
		var zoom: Vector2 = sample[0]
		if not is_equal_approx(zoom.x, zoom.y) or zoom.x < .99999 or sample[1] < .99999:
			opaque_full_frame = false
		if capture_sequence:
			print("SHOT ",i," exit=",sample[2]," alpha=",sample[1]," scale=",zoom)
			sample[3].save_png(out.path_join("shot-%02d.png"%i))
	check(opaque_full_frame,"every close shot covers the room with one opaque, uniform view")
	lens_frames.clear()
	await shot_worktop("back")
	var lid=w.lid
	var knob_on_lid:Vector2=frame*lid.to_global(Vector2(0,-32))
	await pointer(view,knob_on_lid,"down")
	check(lid.active,"the visible grip lifts the lid")
	var seat:Vector2=frame*(w.pan.point(PanShape.CENTER)-Vector2(0,8))
	await pointer(view,seat-Vector2(0,150),"move")
	await create_timer(.4).timeout
	await pointer(view,seat,"move")
	await pointer(view,seat,"up")
	var deadline:=Time.get_ticks_msec()+4800
	while (lid.seating or not lid.covered) and Time.get_ticks_msec()<deadline:await physics_frame
	await create_timer(.4).timeout
	var offset:Vector2=lid.position-w.pan.point(PanShape.CENTER)
	print("SEATED ",offset," gap=",lid.gap," contacts=",lid.rigid.get_contact_count())
	check(lid.covered and lid.z_index>w.pan.pan_front.z_index and lid.rigid.get_colliding_bodies().has(w.pan.rigid) and offset.length()<8,"lid settles on the physical rim without a visible gap")
	await shot_worktop("covered")
	await pointer(view,frame*lid.to_global(Vector2(0,-32)),"down")
	await pointer(view,frame*(lid.HOME-Vector2(0,115)),"move")
	await create_timer(.3).timeout
	await pointer(view,frame*lid.HOME,"move")
	await pointer(view,frame*lid.HOME,"up")
	deadline=Time.get_ticks_msec()+5000
	while not lid.parked and Time.get_ticks_msec()<deadline:await physics_frame
	check(lid.parked and lid._stand.z_index<lid.z_index and lid.z_index<lid._stand_lip.z_index,"lid slots back into the original rack")
	await shot_worktop("returned")
	await press_at(view,frame*Vector2(395,731))
	check(w.pan.faucet_on,"near the left tap opens water")
	await create_timer(.36).timeout
	await shot_worktop("water")
	await press_at(view,frame*Vector2(470,728))
	check(not w.pan.faucet_on,"right handle closes water")
	var home:Vector2=w.pan.offset
	w.pan.offset=w.pan.sink_offset()
	w.pan.active=true
	w.pan.water_ml=100
	w.pan.faucet_on=true
	game.session.set_heating(false)
	game._notify(game.session.last_notice)
	check(not game.toast_label.visible and game.hint_label.text.contains("stop filling" if en else "关水"),"turning off an empty stove cannot cover running water with a plating prompt")
	w.pan.faucet_on=false
	check(game._first_dish_step().contains("burner" if en else "炉架"),"a filled pan in hand goes back to the burner")
	w.pan.active=false
	game.session.dish.append({"id":"carrot","heat":0.0})
	w.pan.offset=w.pan.home_offset()+Vector2(-110,0)
	check(game._first_dish_step().contains("back on the burner" if en else "放回炉架"),"a pan off the heat must be seated first")
	w.pan.offset=w.pan.home_offset()
	check(game._first_dish_step().contains("knob" if en else "旋钮"),"food already in water on the stove only needs the dial")
	game.session.heating=true
	check(game._first_dish_step().contains("simmer" if en else "煮一会儿"),"simmering does not suggest refilling the pan or serving")
	game.session.heating=false
	w.pan.water_ml=0
	check(game._first_dish_step().contains("knob" if en else "旋钮"),"dry pan can go straight to low heat as well")
	game.session.dish.clear()
	w.pan.offset=home
	await press_control(view,room.fridge_entry)
	if room.moving:await room.motion.finished
	await shot_worktop("stock")
	await press_control(view,room.buttons.carrot,Vector2(.62,.60))
	check(is_instance_valid(w._held) and w._held.get_meta("id","")=="carrot","the painted fridge supplies one carrot")
	check(not game._stock.get("carrot",true) and not room.buttons.carrot.moving_art.visible,"counter and fridge share stock")
	if is_instance_valid(w._held):
		var landing:=board.get_center()+Vector2(36,3)
		await pointer(view,landing,"move")
		await create_timer(.30).timeout
		await press_at(view,landing)
		await create_timer(.55).timeout
		check(w._held==null and w._foods.get_child(0).get_meta("on_board",false),"carrot settles on the painted board")
		await shot_worktop("cut")
		var before:String=game.hint_label.text
		game._notify("加入了番茄。")
		game._notify("加入了番茄。")
		check(not game.toast_label.visible and game.hint_label.text==before,"repeat success cannot displace next action")
		game._notify("先关火。")
		await create_timer(.26).timeout
		var left:float=game.toast_time
		game._notify("先关火。")
		check(game.toast_time<=left and game.toast_label.visible,"same warning cannot restart its timer")
	await press_control(view,room.fridge_entry)
	check(room.station=="fridge","open fridge on the right")
	check(room.fridge.get_parent()==game.layer and room.fridge.mouse_filter==Control.MOUSE_FILTER_STOP and not w.controls_enabled,"the open door blocks the worktop")
	check(room.table.visible and w.visible and room.counter_only.all(func(control):return control.visible),"the left side of the counter stays live")
	await shot_worktop("fridge")
	await press_control(view,room.back)
	check(room.station=="room" and room.table.visible and room.counter_only.all(func(control):return control.visible),"back from storage restores the work area")
	view.queue_free()
	await process_frame
	host.queue_free()
	await process_frame
	for failure in failures:push_error(failure)
	print("WORKTOP ",checks," failures ",failures.size())
	quit(0 if failures.is_empty() else 1)

func shot_worktop(tag:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(tag+".png"))

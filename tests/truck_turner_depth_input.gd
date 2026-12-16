extends "res://tests/truck_counter_service_input.gd"
## Reproduce a physical mouse run. The potato halves started stacked in the
## counter's cross-section. Push one across the pan before trying to lift it.
## Points in the capture are 960 x 540 client coordinates.
const PUSHES := [
	Vector4(401,276,471,276), Vector4(426,276,536,279), Vector4(459,276,599,276),
	Vector4(476,271,629,273), Vector4(492,276,587,276), Vector4(515,273,611,271),
	Vector4(537,271,641,274), Vector4(548,279,671,276), Vector4(570,273,671,271),
	Vector4(584,276,671,276), Vector4(659,273,554,274),
]

func gesture(start:Vector2, end:Vector2, quick:bool) -> void:
	var begin := start/.6
	var finish := end/.6
	var hover := InputEventMouseMotion.new()
	hover.position = begin
	hover.global_position = begin
	root.push_input(hover,true)
	await process_frame
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.position = begin
	down.global_position = begin
	root.push_input(down,true)
	if not quick: await process_frame
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = finish
	move.global_position = finish
	root.push_input(move,true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = finish
	up.global_position = finish
	root.push_input(up,true)

func check_depth() -> void:
	var state=host.campaign.journey.state
	state.day=1
	state.minute=780
	host.core.state.minute=780
	host.core.state.location=host.campaign._district("food_truck")
	host._world("food_truck")
	await create_timer(.30).timeout
	host.walker.foot=Vector2(float(host._shop_fronts["food_truck"].x),872)
	host._refresh_shop_fronts()
	await create_timer(.75).timeout
	key(KEY_E)
	await settle()
	var view:Control=host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","truck mounted"):return
	var flow=view.kitchen.service
	if not await wait_stage(flow,"order"):return
	await create_timer(.74).timeout
	if not await finish_line(view,"order"):return
	if not await wait_stage(flow,"ready"):return
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"):return
	# Keep the original two drags. Tap-to-add uses a different placement.
	await gesture(Vector2(527,132),Vector2(147,261),false)
	await create_timer(1.12).timeout
	await gesture(Vector2(542,231),Vector2(212,273),false)
	await create_timer(1.12).timeout
	await click_at(Vector2(174,465)/.6)
	if not await wait_stage(flow,"board"):return
	await create_timer(1.12).timeout
	await click_at(Vector2(869,351)/.6)
	await create_timer(1.12).timeout
	await gesture(Vector2(249,177),Vector2(423,336),false)
	await create_timer(1.12).timeout
	await click_at(Vector2(83,81)/.6)
	await create_timer(1.12).timeout
	await click_at(Vector2(78,205)/.6)
	if not await wait_stage(flow,"pan"):return
	await create_timer(4.0).timeout
	var pan=view.kitchen.pan_closeup
	var parts:Array=pan.pieces.values()
	if not verify(parts.size()==2,"two real pieces"):return
	parts.sort_custom(func(a,b):return a.art.position.y>b.art.position.y)
	var lower:Dictionary=parts[0]
	var upper:Dictionary=parts[1]
	for part in parts:
		print("PREP ",part.body.get_meta("id")," ",part.body.get_meta("cut",false)," ",part.art.position)
		if not verify(part.body.get_meta("id")=="potato" and part.body.get_meta("cut",false),"real cut potato"):return
	await click_at(Vector2(60,295)/.6)
	await create_timer(.7).timeout
	for step:Vector4 in PUSHES:
		await gesture(Vector2(step.x,step.y),Vector2(step.z,step.w),true)
		await create_timer(.86).timeout
	var from:Vector2=upper.art.position
	var target:Vector2=lower.art.position
	print("DEPTH ",target," ",from," side ",lower.body.position," ",upper.body.position," velocity ",upper.body.linear_velocity," ",upper.pending)
	verify(lower.body.get_colliding_bodies().has(upper.body),"side view has a stack")
	verify(Geometry2D.intersect_polygons(lower.surface,upper.surface).is_empty(),"visible pieces separated")
	verify(target.distance_to(Vector2(1014,441))<37,"right piece came back from rim")
	var side:int=lower.body.get_meta("thermal").contact_face
	var work:float=upper.body.get_meta("thermal").stir_work
	var changes:=0
	var rise:=0.0
	var drift:=0.0
	var over:=true
	var present:=true
	await snap("before")
	await gesture(Vector2(611,318),Vector2(545,192),true)
	for i in 66:
		await RenderingServer.frame_post_draw
		present=present and pan.pieces.size()==2
		if not present:break
		var height:float=lower.body.height_above_pan()
		if height>5. and lower.art.z_index<=pan._top.z_index:over=false
		var current:int=lower.body.get_meta("thermal").contact_face
		if current!=side:changes+=1
		side=current
		rise=maxf(rise,height)
		drift=maxf(drift,from.distance_to(upper.art.position))
		if i in [0,1,4,11,22,43,65]:
			print("NEIGHBOR ",i," drift ",upper.art.position-from," position ",upper.body.position," glide ",upper.pending," work ",upper.body.get_meta("thermal").stir_work-work," launch ",lower.body.lane_height())
		if i in [0,5,11,18,26,42,65]:
			verify(root.get_texture().get_image().save_png(out.path_join("rim-%02d.png"%i))==OK,"capture lift")
	print("LIFT height ",rise," drift ",drift," swaps ",changes)
	verify(present and not lower.body.turning and lower.body.height_above_pan()==0,"both landed")
	verify(over and rise>5 and changes==1,"one real turn above the blade")
	verify(upper.body.get_meta("thermal").stir_work==work and drift<8,"no distant kick")
	verify(is_equal_approx(lower.body._roll_scale,1.),"settled shape")

func run() -> void:
	tag="rim"
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(960,540) if lang=="zh" else Vector2i(1280,720)
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	await check_depth()
	print("GRIP_RESULT ",count," ",issues)
	host.queue_free()
	await process_frame
	await process_frame
	quit(int(not issues.is_empty()))

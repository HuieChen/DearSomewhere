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

func gesture(start:Vector2, end:Vector2, quick:bool, clear_report:RigidBody2D = null) -> void:
	var begin := start/.6
	var finish := end/.6
	var hover := InputEventMouseMotion.new()
	hover.position = begin
	hover.global_position = begin
	root.push_input(hover,true)
	await process_frame
	if clear_report!=null:
		# One input tick without a previous contact report. Leave shapes,
		# masks, current transforms and the physics solver untouched.
		clear_report.contact_monitor=false
		clear_report.contact_monitor=true
		verify(clear_report.get_colliding_bodies().is_empty(),"missing contact sample")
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

# Fifth OS run, two pieces of the same potato. The gap variant checks
# whether a missed contact sample during heating can spoil the next scoop.
# Keep the original time under heat. Move the aim with the actual slice so
# that different frame rates and changes to push strength hit the same piece.
func hot_scoop(view:Control,lower:Dictionary,upper:Dictionary) -> void:
	var game = view.kitchen
	var pan = game.pan_closeup
	for delta:Vector2 in [Vector2(75,0),Vector2(43,0),Vector2(-72,-111)]:
		var origin:Vector2 = lower.art.position*.6-delta*.5
		await gesture(origin,origin+delta,true)
		await create_timer(.86).timeout
	await heat(view,2)
	var start:float=game.world.reactions.clock
	for stroke:Vector3 in [Vector3(8.23,108,0),Vector3(14.65,127,0),Vector3(21.49,-52,-109)]:
		while game.world.reactions.clock-start<stroke.x:await process_frame
		var delta:=Vector2(stroke.y,stroke.z)
		var origin:Vector2=lower.art.position*.6-delta*.5
		await gesture(origin,origin+delta,true)
	while game.world.reactions.clock-start<37.11:await process_frame
	var other:Vector2=upper.art.position
	var work:float=upper.body.get_meta("thermal").stir_work
	var side:int=lower.body.get_meta("thermal").contact_face
	var touching:bool=lower.body.get_colliding_bodies().has(upper.body)
	var clear:bool=Geometry2D.intersect_polygons(lower.surface,upper.surface).is_empty()
	print("HOT separated ",clear," contact ",touching," lane ",pan._separate_lane(lower)," centres ",lower.art.position," ",other)
	if not verify(clear and game.session.heating,"heated halves are visibly separate"):return
	await snap("hot-before")
	var center:Vector2=lower.art.position*.6
	var missing:bool="--contact-gap" in OS.get_cmdline_user_args()
	await gesture(center+Vector2(36,62),center-Vector2(22,58),true,lower.body if missing else null)
	var drift:=0.0
	var height:=0.0
	for i in 66:
		await RenderingServer.frame_post_draw
		drift=maxf(drift,upper.art.position.distance_to(other))
		height=maxf(height,lower.body.height_above_pan())
		if i in [2,6,12,32,65]:
			root.get_texture().get_image().save_png(out.path_join("hot-%02d.png"%i))
	print("HOT height ",height," drift ",drift," turned ",side!=lower.body.get_meta("thermal").contact_face)
	verify(height>5 and side!=lower.body.get_meta("thermal").contact_face,"hot target actually flips")
	verify(drift<8 and upper.body.get_meta("thermal").stir_work==work,"hot neighbour stays put")
	verify(not lower.body.turning and pan.pieces.size()==2,"both hot pieces land in the pan")
	await heat(view,0)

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
	await wait_for_chef()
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
	# AddPrep transfers the entire board now. Use one potato, so this
	# remains a two-piece contact test with no third body in the skillet.
	var basket=flow.basket
	var slot:Button=basket.slots.get_node("potato")
	var pick:=slot.get_rect().get_center()
	var drop:Vector2=basket.DROP.get_center()
	await swipe(view,[pick,pick.lerp(drop,.5),drop])
	await create_timer(.32).timeout
	if not verify(basket.selected.size()==1 and basket.selected.has("potato"),"one potato in basket"):return
	await click(basket.next,view)
	if not await wait_stage(flow,"board"):return
	await create_timer(1.12).timeout
	var board=view.kitchen.board_closeup
	if not verify(board.faces.size()==1,"one potato on board"):return
	var spud:RigidBody2D=board.faces.values()[0].body
	var centre:Vector2=board.project(spud.position,spud)
	await click_at(board.handle_point(),view)
	var args:=OS.get_cmdline_user_args()
	var cut_offset:=Vector2(-6 if "--cut-left" in args else (6 if "--cut-right" in args else 0),0)
	await click_at(centre+cut_offset/.6,view)
	await create_timer(1.12).timeout
	if not verify(board.faces.size()==2,"cut once before the bulk transfer"):return
	await click(board.get_node("AddPrep"),view)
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
	# Fit the starting gesture to the actual landing. Do not push the
	# left slice through its neighbour and then expect zero contact.
	var abreast:bool=absf(lower.art.position.y-upper.art.position.y)<80.0
	if abreast and upper.art.position.x>lower.art.position.x:
		lower=parts[1]
		upper=parts[0]
	print("LAYOUT side by side ",abreast," cut offset ",cut_offset)
	if "--hot-scoop" in args:
		await hot_scoop(view,lower,upper)
		return
	var rightmost:float=lower.art.position.x
	for step:Vector4 in PUSHES:
		if abreast:
			var mid:Vector2=lower.art.position*.6
			var travel:=Vector2(step.z-step.x,step.w-step.y)
			await gesture(mid-travel*.5,mid+travel*.5,true)
		else:
			await gesture(Vector2(step.x,step.y),Vector2(step.z,step.w),true)
		await create_timer(.86).timeout
		rightmost=maxf(rightmost,lower.art.position.x)
	var from:Vector2=upper.art.position
	var target:Vector2=lower.art.position
	print("DEPTH ",target," ",from," side ",lower.body.position," ",upper.body.position," velocity ",upper.body.linear_velocity," ",upper.pending)
	if abreast:
		verify(target.x-from.x>140 and not lower.body.get_colliding_bodies().has(upper.body),"clear gap between side-by-side slices")
	else:
		verify(lower.body.get_colliding_bodies().has(upper.body),"side view has a stack")
	verify(Geometry2D.intersect_polygons(lower.surface,upper.surface).is_empty(),"visible pieces separated")
	# The turner's outward push now slows on the curved rim. Measure
	# actual outward and return travel, not a previous version's endpoint.
	print("RIM farthest ",rightmost," returned ",rightmost-target.x)
	verify(rightmost>1030 and rightmost-target.x>18 and target.x>900 and absf(target.y-441)<37,"right piece came back from rim")
	var side:int=lower.body.get_meta("thermal").contact_face
	var work:float=upper.body.get_meta("thermal").stir_work
	var changes:=0
	var rise:=0.0
	var drift:=0.0
	var over:=true
	var present:=true
	await snap("before")
	var start:Vector2=target*.6+Vector2(33,63) if abreast else Vector2(611,318)
	await gesture(start,start-Vector2(66,126),true)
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
	# Closing the game also retires the running pan and mixer voices.
	if issues.is_empty():
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		quit(1)

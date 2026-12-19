extends "res://tests/truck_counter_service_input.gd"

## Use the live projected fruit and replay identical corners at sparse and
## dense sampling rates. All input goes through the kitchen viewport.
var measure_wall:bool="--wall-timing" in OS.get_cmdline_user_args()

func roll(view:Control,at:Vector2,index:MouseButton)->void:
	for down in [true,false]:
		var w:=InputEventMouseButton.new()
		w.button_index=index
		w.pressed=down
		w.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*at
		w.global_position=w.position
		root.push_input(w,true)

func pull(view:Control,at:Vector2)->void:
	var m:=InputEventMouseMotion.new()
	m.button_mask=MOUSE_BUTTON_MASK_LEFT
	m.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*at
	m.global_position=m.position
	root.push_input(m,true)

func check_board_scale(board:Control)->void:
	for face in board.faces.values():
		var body:RigidBody2D=face.body
		var id:String=body.get_meta("id")
		var source:Node2D=body.get_node("FoodArt")
		var scale_on_board:Vector2=Vector2(face.art.transform.x.length()/source.transform.x.length(),face.art.transform.y.length()/source.transform.y.length())
		var ratio:Vector2=scale_on_board/board._zoom
		var expected:=.95 if id=="carrot" else 1.0
		print("PREP_SCALE ",id," cut=",body.get_meta("cut",false)," ratio=",ratio)
		verify(ratio.is_equal_approx(Vector2.ONE*expected),"only the carrot is reduced uniformly "+id)
		var vertex:Vector2=body.get_meta("fragment_polygon")[0]
		var displayed:Vector2=face.outline[0]
		var contact:Vector2=body.to_global(vertex*body.get_meta("thermal_shape",Vector2.ONE))
		verify(board.unproject(displayed,body).distance_to(contact)<.001,"edge matches ingredient contour "+id)

# Sample the actual drawn edge per frame, including the first and last
# increments. Measuring only the final heading misses a snap on release.
func check_turn(view:Control,board:Control,at:Vector2,direction:MouseButton)->void:
	await process_frame
	var sign_requested:=1.0 if direction==MOUSE_BUTTON_WHEEL_DOWN else -1.0
	var bearing:Vector2=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL)
	var degrees:=PackedFloat32Array()
	var drift:=0.0
	var elapsed:=0.0
	var ticks: Array[int]=[Time.get_ticks_usec()]
	roll(view,at,direction)
	for i in 32:
		await RenderingServer.frame_post_draw
		ticks.append(Time.get_ticks_usec())
		elapsed+=board.get_process_delta_time()
		var pose:Transform2D=board._knife_pose()
		drift=maxf(drift,(pose*board.EDGE_CENTRE).distance_to(at))
		var current:Vector2=pose.basis_xform(board.EDGE_TIP-board.EDGE_HEEL)
		degrees.append(rad_to_deg(bearing.angle_to(current))*sign_requested)
		bearing=current
		if not board._turning:break
	var peak:=0.0
	var smallest:=0.0
	for d in degrees:
		peak=maxf(d,peak)
		smallest=minf(d,smallest)
	if measure_wall:
		# The first reported delta may include a PNG export before the
		# wheel event. Count only time after the input on a live clock.
		print("WALL ticks=",ticks)
		elapsed=float(ticks[-1]-ticks[0])*.000001
	print("MOTION degrees=",degrees," ms=",1000*elapsed," drift=",drift)
	verify(degrees[0]>.1 and degrees[0]<peak*.88,"start immediately and ease into the turn")
	verify(degrees[-1]<peak*.55 and smallest>-.01 and drift<.5,"finish softly around the same point")
	verify(not board._turning and elapsed<.156,"quarter turn has no long tail")

func visit(day:int,place:String,minute:int)->void:
	tag="%d-edge"%day
	host.campaign.journey.state.day=day
	host.campaign.journey.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location=host.campaign._district(place)
	host._world(place)
	await create_timer(.32).timeout
	host.walker.foot=Vector2(float(host._shop_fronts[place].x),872)
	host._refresh_shop_fronts()
	await wait_for_chef()
	key(KEY_E)
	await settle()
	var view:Control=host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","enter kitchen"):return
	var service=view.kitchen.service
	var board=view.kitchen.board_closeup
	if not await wait_stage(service,"order"):return
	await create_timer(.75).timeout
	if not await finish_line(view,"order") or not await wait_stage(service,"ready"):return
	await click(service.start,view)
	if not await wait_stage(service,"basket"):return
	for id in ["tomato","carrot"]:
		await click(service.basket.slots.get_node(id),view)
		await create_timer(.24).timeout
	await click(service.basket.next,view)
	if not await wait_stage(service,"board"):return
	await create_timer(.32).timeout
	if not verify(board.faces.size()==2,"two items on board"):return
	check_board_scale(board)
	var center:=Vector2.ZERO
	var weight:=0.0
	for face in board.faces.values():
		weight+=face.body.mass
		if face.body.get_meta("id")=="tomato":center=board.project(face.body.position,face.body)
	var pickup:Vector2=board.handle_point()
	# The old narrow trapezoid excluded painted wood near the rounded end.
	var tip:Vector2=board._knife_pose()*board.EDGE_TIP
	await click_at(tip,view)
	verify(not board._armed,"a click on the blade cannot pick it up")
	await click_at(pickup+Vector2(49,4),view)
	verify(not board._armed,"a click clear of the handle is ignored")
	for offset:Vector2 in [Vector2(-26,48),Vector2(25,40),Vector2(-8,89)]:
		await click_at(pickup+offset,view)
		verify(board._armed and board.faces.size()==2,"grab the sides and rounded end "+str(offset))
		key(KEY_SPACE)
		await process_frame
	turner_pointer(view,pickup,"hover")
	await create_timer(.18).timeout
	await snap("handle")
	await click_at(pickup,view)
	await create_timer(.25).timeout
	var from_grip:Vector2=board.handle_point()
	turner_pointer(view,pickup+Vector2(-2,1),"hover")
	await process_frame
	verify(board.handle_point().distance_to(from_grip)<9 and board.faces.size()==2,"tiny motion stays in hand")
	var near:=center+Vector2(80,35)
	if not verify(board._food_hit(near),"use real food at near edge"):return
	turner_pointer(view,near,"hover")
	await create_timer(.20).timeout
	var error:float=(board._knife_pose()*board.EDGE_CENTRE).distance_to(near)
	print("NEAR_EDGE ",near," gap=",error)
	verify(error<2,"near food has exact aim before mouse-down")
	await snap("near")
	turner_pointer(view,near,"down")
	await process_frame
	verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(near)<2,"no jump onto food")
	key(KEY_SPACE)
	turner_pointer(view,near,"up")
	await process_frame
	verify(not board._armed and board.faces.size()==2,"space cancels a press without cutting")
	await click_at(board.handle_point(),view)
	turner_pointer(view,center,"hover")
	await create_timer(.25).timeout
	var original:float=board._angle
	if measure_wall:
		for rep in 6:
			await check_turn(view,board,center,MOUSE_BUTTON_WHEEL_UP)
			await check_turn(view,board,center,MOUSE_BUTTON_WHEEL_DOWN)
	for direction:MouseButton in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var start:float=board._angle
		await check_turn(view,board,center,direction)
		var amount:=angle_difference(start,board._angle)
		print("WHEEL ",direction," signed degrees=",rad_to_deg(amount))
		verify(absf(amount-(-PI*.5 if direction==MOUSE_BUTTON_WHEEL_UP else PI*.5))<.03,"wheel respects direction")
		verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(center)<2,"turn stays on target")
		await snap("turn-"+str(direction))
	verify(absf(angle_difference(original,board._angle))<.03 and board.faces.size()==2,"opposite turns return with no cut")
	for reverse:bool in [false,true]:
		var start:float=board._angle
		var key_sent:=Time.get_ticks_usec()
		for down:bool in [true,false]:
			var r:=InputEventKey.new()
			r.keycode=KEY_R
			r.shift_pressed=reverse
			r.pressed=down
			root.push_input(r,true)
		if measure_wall:
			# A game timer started from frame_post_draw can include the
			# screenshot before key-down. Use the same live clock as the wheel.
			var first:=0.0
			var frames:=0
			var old_timer:=create_timer(.24)
			var timer_angle:=INF
			for frame in 24:
				await RenderingServer.frame_post_draw
				frames+=1
				var step:=angle_difference(start,board._angle)
				if frame==0:first=absf(step)
				if old_timer.time_left<=0.0 and is_inf(timer_angle):timer_angle=step
				if not board._turning or Time.get_ticks_usec()-key_sent>156000:break
			var elapsed_us:=Time.get_ticks_usec()-key_sent
			print("KEY_DRAW reverse=",reverse," first=",rad_to_deg(first)," us=",elapsed_us," draws=",frames," total=",rad_to_deg(angle_difference(start,board._angle))," timer_angle=",rad_to_deg(timer_angle))
			verify(first>.001 and first<.35,"keyboard starts without a jump")
			verify(not board._turning and elapsed_us<156000,"keyboard completes in the wheel budget")
		else:
			await create_timer(.24).timeout
		var amount:=angle_difference(start,board._angle)
		verify(absf(amount-(-PI*.5 if reverse else PI*.5))<.03,"keyboard turns in both directions")
		verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(center)<2,"keyboard turn stays on target")
	verify(absf(angle_difference(original,board._angle))<.03 and board.faces.size()==2,"keyboard restores grip")
	verify(not board._locked_axis,"turning back releases the fixed angle")
	# Reverse before the first turn finishes. The very next rendered
	# step must obey the new direction and never overshoot the free axis.
	await process_frame
	roll(view,center,MOUSE_BUTTON_WHEEL_DOWN)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var partial:=angle_difference(original,board._angle)
	roll(view,center,MOUSE_BUTTON_WHEEL_UP)
	await RenderingServer.frame_post_draw
	var reversed:=angle_difference(original,board._angle)
	verify(partial>.01 and reversed>=-.001 and reversed<partial,"reverse mid-turn on the next frame")
	await create_timer(.18).timeout
	verify(absf(angle_difference(original,board._angle))<.01 and not board._locked_axis,"reverse leaves no queued wheel movement")
	# Two quick notches must turn the long way requested, even if both
	# arrive in one frame. Checking the end angle alone misses a reversal.
	for direction:MouseButton in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		var before:float=board._angle
		var sign_requested:=1.0 if direction==MOUSE_BUTTON_WHEEL_DOWN else -1.0
		roll(view,center,direction)
		roll(view,center,direction)
		var swept:=0.0
		var reverse:=0.0
		for frame in 30:
			await process_frame
			var step:=sign_requested*angle_difference(before,board._angle)
			swept+=step
			reverse+=maxf(-step,0.0)
			before=board._angle
			if not board._turning:break
		print("DOUBLE_TURN ",direction," swept=",rad_to_deg(swept)," reverse=",rad_to_deg(reverse))
		verify(absf(swept-PI)<.02 and reverse<.001,"two quick turns respect the requested direction "+str(direction))
		verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(center)<2,"rapid turn holds the edge centre")
	verify(not board._locked_axis and board.faces.size()==2,"rapid return frees the blade with no cut")
	# A release over bare wood is a carry. It must neither interrupt the
	# commanded quarter-turn nor leave an invisible fixed cutting axis.
	key(KEY_SPACE)
	var wood:=Vector2(800,705)
	turner_pointer(view,board.handle_point(),"down")
	var held:float=board._angle
	pull(view,wood)
	roll(view,wood,MOUSE_BUTTON_WHEEL_DOWN)
	turner_pointer(view,wood,"up")
	await create_timer(.30).timeout
	print("WOOD_DROP degrees=",rad_to_deg(angle_difference(held,board._angle))," locked=",board._locked_axis)
	verify(board._armed and board.faces.size()==2,"fast turn over wood does not cut")
	verify(absf(angle_difference(held+PI*.5,board._angle))<.02,"release on wood finishes the turn")
	verify(board.handle_point().distance_to(wood)<1,"turn over wood keeps the handle in place")
	roll(view,wood,MOUSE_BUTTON_WHEEL_UP)
	await create_timer(.25).timeout
	verify(not board._locked_axis,"opposite notch after handle release unlocks")
	key(KEY_SPACE)
	await click_at(board.handle_point(),view)
	# Begin in clear wood. A bent path must never cut along the diagonal
	# connecting the ends. Repeat the same path with different event densities.
	var u:=center+Vector2(-197,-204)
	var corner:=center+Vector2(197,-204)
	var end:=center+Vector2(197,204)
	if not verify(board.BOARD_AREA.has_point(end),"turn is on board"):return
	for density:int in [1,12,48]:
		if density>1:
			key(KEY_SPACE)
			await click_at(board.handle_point(),view)
		turner_pointer(view,u,"hover")
		turner_pointer(view,u,"down")
		for i in range(1,density+1):pull(view,u.lerp(corner,float(i)/density))
		for i in range(1,density+1):pull(view,corner.lerp(end,float(i)/density))
		turner_pointer(view,end,"up")
		await create_timer(.26).timeout
		var heading:Vector2=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL).normalized()
		print("TURN_WOOD ",density," parts=",board.faces.size()," axis=",heading)
		verify(board.faces.size()==2,"corner on clear wood never cuts food "+str(density))
		verify(absf(heading.y)>.995,"follow the last leg "+str(density))
	await snap("clear-corner")
	if board.faces.size()!=2:return
	# Same first leg. This time turn down the centre of the tomato.
	var top:=Vector2(center.x,corner.y)
	var bottom:=Vector2(center.x,end.y)
	turner_pointer(view,u,"hover")
	turner_pointer(view,u,"down")
	pull(view,top)
	await process_frame
	pull(view,bottom)
	turner_pointer(view,bottom,"up")
	await create_timer(.31).timeout
	verify(board.faces.size()==3,"one vertical cut after corner")
	var after:=0.0
	for face in board.faces.values():
		after+=face.body.mass
		if face.body.get_meta("id")=="tomato":
			var normal:Vector2=face.body.get_meta("cut_axis",Vector2.ZERO)
			verify(absf(normal.x)>.99,"actual cut follows last leg")
		else:verify(not face.body.get_meta("cut",false),"neighbour untouched")
	verify(absf(after-weight)<.00001,"mass conserved")
	await snap("vertical")
	# The vertical edge crosses the caption with the actual grip below it.
	var low:=Vector2(790,716)
	turner_pointer(view,low,"hover")
	await create_timer(.24).timeout
	verify(board.handle_point().y>board.size.y and board.hint.modulate.a<.02,"edge clears caption with handle below screen")
	verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(low)<2,"hint never shifts the edge")
	await snap("low")
	# With the larger knife the butt still covers the lettering when
	# the edge is back over the tomato. Clear the whole handle first.
	turner_pointer(view,center,"hover")
	await create_timer(.24).timeout
	var butt:Vector2=board._knife_pose()*Vector2(10,144)
	print("HANDLE_CLEARANCE butt=",butt," caption=",board.hint.get_rect())
	verify(board.hint.get_rect().grow(52).has_point(butt) and board.hint.modulate.a<.02,"wood over the caption still clears it")
	await snap("wood-cover")
	turner_pointer(view,center-Vector2(0,200),"hover")
	await create_timer(.24).timeout
	verify((board._knife_pose()*Vector2(10,144)).y<board.hint.position.y-52,"entire grip is clear")
	await snap("wood-clear")
	verify(board.hint.modulate.a>.98 and board.faces.size()==3,"moving away restores caption without slicing")
	key(KEY_SPACE)
	await settle()
	# Both frame rates release on the same carrot. Derive the target from
	# the painted edge and pivot, independent of image size or food layout.
	var carrot:=Vector2.INF
	var at_cut:=0.0
	for face in board.faces.values():
		if face.body.get_meta("id")=="carrot":
			carrot=board.project(face.body.position,face.body)
			at_cut=face.body.rotation
	if not verify(carrot.is_finite(),"whole carrot still available"):return
	var grip:Vector2=board.handle_point()
	turner_pointer(view,grip,"down")
	var pose:Transform2D=board._knife_pose()
	var offset:=pose.basis_xform(board.EDGE_CENTRE-board.GRIP).rotated(-PI*.5)
	var target:=carrot-offset
	var expected:Vector2=pose.basis_xform(board.EDGE_TIP-board.EDGE_HEEL).normalized().rotated(-PI*.5)
	pull(view,target)
	roll(view,target,MOUSE_BUTTON_WHEEL_UP)
	if "--wait-turn" in OS.get_cmdline_user_args():await create_timer(.28).timeout
	var incoming:float=board._angle
	var before_drop:=Time.get_ticks_usec()
	turner_pointer(view,target,"up")
	var landing_cost:=Time.get_ticks_usec()-before_drop
	var snap_angle:=absf(angle_difference(incoming,board._angle))
	print("LAND input_us=",landing_cost," jump_deg=",rad_to_deg(snap_angle))
	verify(snap_angle<.001,"release does not teleport a turning blade")
	verify(board._bounce>0 and board._armed,"no extra wait to register contact")
	# A root vegetable takes longer to release, not longer to react.
	var count_frames:=[0]
	var drop_clock:=func():
		if count_frames[0]<10:print("AFTER_DROP ",Time.get_ticks_usec())
		count_frames[0]+=1
	if measure_wall:
		print("LAND_TIME ",before_drop)
		RenderingServer.frame_post_draw.connect(drop_clock)
	var first_depth:=0.0
	for frame in 2:
		await process_frame
		first_depth=maxf(first_depth,(board.handle_point()-target).y)
	print("DOWN first_depth=",first_depth)
	verify(first_depth>2 and first_depth<5.5,"grip responds within two frames")
	# Wheel notches during the lift must not reset the contact envelope.
	var during_lift:Transform2D=board._knife_pose()
	roll(view,target,MOUSE_BUTTON_WHEEL_DOWN)
	roll(view,target,MOUSE_BUTTON_WHEEL_UP)
	var resumed:Transform2D=board._knife_pose()
	verify((resumed*board.EDGE_TIP).distance_to(during_lift*board.EDGE_TIP)<.1,"opposite notches keep the lifting tip continuous")
	await create_timer(.35).timeout
	verify(absf(angle_difference(board._angle,board._travel_angle))<.01,"wrist finishes the requested turn after landing")
	if measure_wall:RenderingServer.frame_post_draw.disconnect(drop_clock)
	var cuts:=0
	var mass:=0.0
	for face in board.faces.values():
		mass+=face.body.mass
		if face.body.get_meta("id")!="carrot" or not face.body.get_meta("cut",false):continue
		cuts+=1
		# Pieces spin independently as they separate. The normal is stored
		# in the local coordinates of the original carrot.
		var actual:Vector2=face.body.get_meta("cut_axis").rotated(at_cut)
		verify(absf(actual.dot(expected))<.02,"carrot cut matches the chosen angle")
	print("TURN_DROP centre=",carrot," grip=",target," parts=",cuts," heading=",board._angle)
	verify(cuts==2 and board.faces.size()==4,"one carrot cut after a turn and release")
	verify(absf(weight-mass)<.00001,"mass conserved after grip release")
	check_board_scale(board)
	await snap("drop")
	# Clicking on the held wood is not a request to move the edge to the
	# mouse. Exercise both stationary and short corrections after a drop.
	for correction:Vector2 in [Vector2.ZERO,Vector2(4,-1),Vector2(-19,4)]:
		var grab:Vector2=board.handle_point()+correction
		turner_pointer(view,grab,"hover")
		await process_frame
		var pose_before:Transform2D=board._knife_pose()
		turner_pointer(view,grab,"down")
		var pose_after:Transform2D=board._knife_pose()
		var jump:float=(pose_after*board.EDGE_TIP).distance_to(pose_before*board.EDGE_TIP)
		print("REGRIP offset=",correction," tip_delta=",jump)
		verify(board._grip_mode and jump<.1,"retake the grip without moving the tip")
		verify((pose_after*board.GRIP).distance_to(pose_before*board.GRIP)<.1,"retake keeps the grip still")
		turner_pointer(view,grab,"up")
		await process_frame
		verify(board._armed and board.faces.size()==4 and board._bounce<=0.0,"a second grip cannot cut or park the knife")
	key(KEY_SPACE)
	await settle()
	key(KEY_ESCAPE)
	await settle()

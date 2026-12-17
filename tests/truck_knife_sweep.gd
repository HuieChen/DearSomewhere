extends "res://tests/truck_counter_service_input.gd"

## Use the live projected fruit and replay identical corners at sparse and
## dense sampling rates. All input goes through the kitchen viewport.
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
	for direction:MouseButton in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var start:float=board._angle
		roll(view,center,direction)
		await create_timer(.24).timeout
		var amount:=angle_difference(start,board._angle)
		print("WHEEL ",direction," signed degrees=",rad_to_deg(amount))
		verify(absf(amount-(-PI*.5 if direction==MOUSE_BUTTON_WHEEL_UP else PI*.5))<.03,"wheel respects direction")
		verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(center)<2,"turn stays on target")
		await snap("turn-"+str(direction))
	verify(absf(angle_difference(original,board._angle))<.03 and board.faces.size()==2,"opposite turns return with no cut")
	for reverse:bool in [false,true]:
		var start:float=board._angle
		for down:bool in [true,false]:
			var r:=InputEventKey.new()
			r.keycode=KEY_R
			r.shift_pressed=reverse
			r.pressed=down
			root.push_input(r,true)
		await create_timer(.24).timeout
		var amount:=angle_difference(start,board._angle)
		verify(absf(amount-(-PI*.5 if reverse else PI*.5))<.03,"keyboard turns in both directions")
		verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(center)<2,"keyboard turn stays on target")
	verify(absf(angle_difference(original,board._angle))<.03 and board.faces.size()==2,"keyboard restores grip")
	verify(not board._locked_axis,"turning back releases the fixed angle")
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
	turner_pointer(view,center,"hover")
	await create_timer(.24).timeout
	verify(board.hint.modulate.a>.98 and board.faces.size()==3,"moving away restores caption without slicing")
	key(KEY_SPACE)
	await settle()
	key(KEY_ESCAPE)
	await settle()

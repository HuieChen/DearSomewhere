extends "res://tests/truck_counter_service_input.gd"
## Real counter controls on a staged, isolated street arrival. Odd days hold
## over one tomato. Even days sweep across two foods without a second press.

func visit(day:int,place:String,minute:int) -> void:
	tag = "%d-knife"%day
	host.campaign.journey.state.day = day
	host.campaign.journey.state.minute = minute
	host.core.state.minute = minute
	host.core.state.location = host.campaign._district(place)
	host._world(place)
	await create_timer(.30).timeout
	host.walker.foot = Vector2(float(host._shop_fronts[place].x),872)
	host._refresh_shop_fronts()
	await wait_for_chef()
	key(KEY_E)
	await settle()
	var view:Control = host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounted"): return
	var game = view.kitchen
	var flow = game.service
	var board = game.board_closeup
	if not await wait_stage(flow,"order"): return
	await create_timer(.74).timeout
	if not await finish_line(view,"order") or not await wait_stage(flow,"ready"): return
	await snap("cupboard")
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"): return
	for id in ["tomato","carrot"]:
		await click(flow.basket.slots.get_node(id),view)
		await create_timer(.22).timeout
	await click(flow.basket.next,view)
	if not await wait_stage(flow,"board"): return
	await create_timer(.37).timeout
	if not verify(board.faces.size()==2,"two whole foods"): return
	var kg := 0.0
	var aim := Vector2.ZERO
	for record in board.faces.values():
		kg += record.body.mass
		if record.body.get_meta("id")=="tomato": aim = board.project(record.body.position,record.body)
	turner_pointer(view,board.handle_point(),"hover")
	await create_timer(.15).timeout
	verify(board.handle_point().y<board.REST.y and not board._armed,"subtle hover without picking up")
	await click_at(board.handle_point(),view)
	if not verify(board._armed,"click picks up the knife"): return
	var grip0:Vector2=board.handle_point()
	turner_pointer(view,grip0+Vector2(-2,0),"hover")
	await process_frame
	verify(board.handle_point().distance_to(grip0)<12,"no centre jump after grip")
	if day==4 or day==1:
		# Traverse both sides of the old diagonal singularity on bare wood.
		var at:=Vector2(433,145)
		var delta:=Vector2(-70,66)
		await board_swipe(view,[at,at+delta,at+Vector2(-70,74)])
		await create_timer(.22).timeout
		var direction:Vector2=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL)
		await board_swipe(view,[at,at+Vector2(-72,67)])
		await create_timer(.22).timeout
		var final_dir:Vector2=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL)
		verify(direction.normalized().dot(final_dir.normalized())>.97 and board.faces.size()==2,"no reversed handle or phantom hit at 45 degrees")
		await right_click_at(view,at)
		if not verify(not board._armed and board.visible and not game.modal.visible,"right click rests the knife without leaving the board"): return
		await click_at(board.handle_point(),view)
		if not verify(board._armed,"pick up the rested knife again"): return
		await create_timer(.23).timeout
	if day%2==1:
		turner_pointer(view,aim,"hover")
		turner_pointer(view,aim,"down")
		await create_timer(.88).timeout
		turner_pointer(view,aim,"up")
		await process_frame
		verify(board.faces.size()>=4,"held press chops more than once")
		verify(board.faces.values().filter(func(f):return f.body.get_meta("id")=="carrot").size()==1,"no neighbour cut")
	else:
		await board_swipe(view,[Vector2(295,445),Vector2(1290,445)])
		await create_timer(.34).timeout
		verify(board.faces.size()==4,"one sweep crosses two ingredients")
		var finish:Vector2 = board._knife_pose()*board.EDGE_CENTRE
		verify(finish.distance_to(Vector2(1290,445))<3,"no snap back over the last slice")
	var count_at_release:int = board.faces.size()
	await create_timer(.43).timeout
	if not verify(board.faces.size()==count_at_release and board._armed,"release stops repeat but retains the knife"): return
	await snap("slices")
	var largest:RigidBody2D
	for record in board.faces.values():
		var part:RigidBody2D = record.body
		if part.get_meta("id")=="tomato" and (largest==null or largest.mass<part.mass): largest = part
	if not verify(largest!=null,"tomato remains on board"): return
	aim = board.project(largest.position,largest)
	turner_pointer(view,aim,"hover")
	await process_frame
	var previous:float = board._angle
	var largest_angle := largest.rotation
	var expected:Vector2 = largest.get_meta("cut_axis")
	var preview:Vector2 = board._press_axis(largest)
	verify(absf(preview.dot(expected.rotated(largest.rotation)))>.999,"tap preview crosses previous slice")
	if day!=2:
		if day==4:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP
			wheel.pressed = true
			wheel.position = view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*aim
			wheel.global_position = wheel.position
			root.push_input(wheel,true)
			var lifted := wheel.duplicate() as InputEventMouseButton
			lifted.pressed = false
			root.push_input(lifted,true)
		else: key(KEY_R)
		var anchor:Vector2=board._knife_pose()*board.EDGE_CENTRE
		var saw_arc:=false
		for frame in 15:
			await process_frame
			var turn:=absf(angle_difference(previous,board._angle))
			if turn>.04 and turn<1.52:
				if not saw_arc: await snap("wrist-turn")
				saw_arc=true
			verify((board._knife_pose()*board.EDGE_CENTRE).distance_to(anchor)<.5,"turn around the cut point")
			if not board._turning: break
		verify(saw_arc,"wrist turns through intermediate poses")
		verify(absf(cos(board._angle-previous))<.05,"rotate ninety degrees")
		preview = board._press_axis(largest)
		var turned:Vector2 = (board.EDGE_TIP-board.EDGE_HEEL).rotated(board._angle).normalized()
		verify(absf(preview.dot(turned))>.999,"explicit turn overrides automatic direction")
	await click_at(aim,view)
	await create_timer(.42).timeout
	var diced:Array = board.faces.values().filter(func(f):return f.body.get_meta("cut_style","")=="dice")
	verify(diced.size()==2,"crosscut makes two dice")
	for face in diced:
		var normal:Vector2 = face.body.get_meta("cut_axis")
		verify(absf(preview.dot(normal.rotated(largest_angle)))<.001,"actual split follows the preview")
	await snap("dice")
	key(KEY_SPACE)
	await process_frame
	verify(not board._armed and board.visible and not game.modal.visible,"keyboard rest")
	await click_at(board.handle_point(),view)
	await click_at(Vector2(310,124),view)
	verify(not board._armed and board.visible and not game.modal.visible,"left click rest")
	var parts := []
	var total := 0.0
	for face in board.faces.values():
		parts.append(face.body)
		total += face.body.mass
	verify(absf(kg-total)<.00001,"weight preserved")
	var add_button:Button=board.get_node("AddPrep")
	var events := []
	add_button.pressed.connect(func():events.append("transfer"))
	await click(add_button,view)
	if not verify(events.size()==1,"one release reaches the transfer button"):
		await snap("miss-release")
		return
	if flow.phase!="pan":
		print("TRANSFER ",tag," ",game.prep.batches().size()," ",board.hint.text," settling ",game.prep._settling)
	if not await wait_stage(flow,"pan"): return
	var deadline := Time.get_ticks_msec()+8000
	while (not game.prep.pending.is_empty() or game.prep._settling>0) and Time.get_ticks_msec()<deadline:
		await process_frame
	await create_timer(.35).timeout
	verify(game.prep.batches().is_empty() and game.prep.pending.is_empty(),"one action empties board")
	for part in parts:
		verify(is_instance_valid(part) and part.get_meta("enrolled",false) and game.world.pan.contains_food(part),"physical piece inside pan")
		verify(game.session.dish.filter(func(d):return d.get("physics_id")==part.get_instance_id()).size()==1,"one registration per piece")
	await snap("all-in")
	if day==4:
		await click(game.pan_closeup.get_node("SeasonFromPan"),view)
		await create_timer(.2).timeout
		var samples := ["ketchup","honey","cumin","soy_sauce"]
		if OS.get_environment("SHOP_QA_ALL_JARS")=="1":
			samples.append_array(["mustard","oil","vinegar","pepper","salt","sugar","chili_sauce","mayonnaise","sesame_oil","curry","honey-rim"])
		for probe:String in samples:
			var jar_id:=probe.trim_suffix("-rim")
			var jar:Control=flow.rack.get_node("Season_"+jar_id)
			var pickup:Vector2=jar.get_global_transform_with_canvas()*(jar.size*.5)
			var at:Vector2=game.pan_closeup.CENTER+Vector2.from_angle(jar.get_index()*1.45)*175
			var steady := jar.get_rect()
			var art:TextureRect=flow._spices[jar_id]
			if jar_id=="mustard": at=game.pan_closeup.CENTER+Vector2(0,-game.pan_closeup.RIM+25)
			if probe=="honey-rim": at=game.pan_closeup.CENTER+Vector2(0,-game.pan_closeup.RIM+5)
			turner_pointer(view,pickup,"down")
			var move:=InputEventMouseMotion.new()
			move.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*at
			move.global_position=move.position
			move.button_mask=MOUSE_BUTTON_MASK_LEFT
			root.push_input(move,true)
			if jar_id=="ketchup":
				# A single mouse packet can cross the shelf before one process tick.
				var tsize:=art.texture.get_size()
				var drawn_height:=minf(art.size.x/tsize.x,art.size.y/tsize.y)*tsize.y
				verify(art.scale.y*drawn_height>=300,"fast pickup leaves the small shelf pose immediately")
			await create_timer(.225).timeout
			var tex:=art.texture.get_size()
			var drawn:=tex*minf(art.size.x/tex.x,art.size.y/tex.y)
			var lens:Control=game.pan_closeup
			var xform:Transform2D=lens.get_global_transform_with_canvas().affine_inverse()*art.get_global_transform_with_canvas()
			var screen_length:=xform.y.length()*drawn.y
			var spout:Vector2=xform*(art.size*.5+drawn*(flow.pours.Held.mouth(jar_id)-Vector2(.5,.5)))
			if probe=="honey-rim":
				verify(screen_length>=163 and screen_length<190,"wide jar clears back rim")
			else:
				verify(screen_length>=199 and screen_length<=lens.RIM*1.02 and absf(screen_length-flow.pours.Held.length_for(jar_id))<1,"visible height "+jar_id)
			verify(absf(spout.x-at.x)<2 and at.y-spout.y>=10 and at.y-spout.y<40 and spout.distance_to(flow.pours._mouth)<2,"lip tracks target "+jar_id)
			var bounds:Rect2=xform*Rect2((art.size-drawn)*.5,drawn)
			verify(Rect2(Vector2.ZERO,lens.size).encloses(bounds),"whole bottle in frame "+jar_id)
			await snap("pour-"+probe)
			turner_pointer(view,at,"up")
			await create_timer(.26).timeout
			verify(game.session.dish.any(func(d):return d.id==jar_id),"pan takes "+jar_id)
			verify(art.visible and jar.get_rect()==steady and not flow.pours.busy(),"one jar returned to its shelf "+jar_id)
		await snap("pan-flavours")
		await click(game.pan_closeup.get_node("SeasonFromPan"),view)
	key(KEY_ESCAPE)
	await create_timer(.28).timeout
	# With no tool in hand, Escape already opens the pause sheet. The
	# corner button would dismiss it and leave EndShift hidden.
	if not game.modal.visible:
		await click(view.get_node("CloseCooking"))
		await create_timer(.26).timeout
	if not verify(game.modal.visible and game._modal_kind=="pause","one visible pause sheet"): return
	var close:Button = game.modal_body.find_child("EndShift",true,false)
	if not verify(is_instance_valid(close) and close.is_visible_in_tree(),"end shift"): return
	await click(close,view)
	await create_timer(.26).timeout
	if not verify(game._modal_kind=="result","end shift at tally"): return
	await click(view.get_node("CloseCooking"))
	await settle()
	verify(host.view=="world" and not is_instance_valid(host.modal),"return to street")

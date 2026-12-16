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
		await process_frame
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

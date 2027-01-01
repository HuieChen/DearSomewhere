extends "res://tests/truck_counter_service_input.gd"

## Both ways to start on a fresh board, using actual kitchen viewport events.
func pull(view:Control,at:Vector2)->void:
	var m:=InputEventMouseMotion.new()
	m.button_mask=MOUSE_BUTTON_MASK_LEFT
	m.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*at
	m.global_position=m.position
	root.push_input(m,true)

func visit(day:int,place:String,minute:int)->void:
	tag="%d-direct"%day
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
	var game=view.kitchen
	var service=game.service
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
	var at:=Vector2.ZERO
	var mass:=0.0
	for face in board.faces.values():
		mass+=face.body.mass
		if face.body.get_meta("id")=="tomato":at=board.project(face.body.position,face.body)
	var expected:="Click food to cut · Hold to chop · Swipe handle up" if lang=="en" else "点食材切一刀 · 按住连切 · 握柄上划"
	verify(board.hint.text==expected and board.hint.get_line_count()==1,"both controls on one line")
	var grip:Vector2=board.handle_point()
	await board_swipe(view,[at+Vector2(0,-300),at,at+Vector2(0,300)])
	await create_timer(.21).timeout
	verify(not board._armed and board.faces.size()==2,"no pickup from bare wood")
	if "--switch-food" in OS.get_cmdline_user_args() and day in [1,3,5]:
		await switch_food(view,board,day,at,mass)
		await finish_board(view,game)
		return
	if day==2 and "--pause-on-wood" in OS.get_cmdline_user_args():
		await pause_on_wood(view,board,mass)
		await finish_board(view,game)
		return
	if "--repeat-taps" in OS.get_cmdline_user_args():
		await repeat_taps(view,board,day,at,mass)
		await finish_board(view,game)
		return
	var carrot:=0
	if day in [3,4]:
		turner_pointer(view,grip,"down")
		var pose:Transform2D=board._knife_pose()
		var edge:=pose.basis_xform(board.EDGE_TIP-board.EDGE_HEEL).normalized()
		var start:=at-pose.basis_xform(board.EDGE_CENTRE-board.GRIP)-edge*28.0
		pull(view,start)
		await process_frame
		verify(board.faces.size()==2 and board._grip_mode,"sideways carry is not a chop")
		var finish:=start+(Vector2.UP if day==4 else edge)*406.0
		var steps:=1 if day==4 else 16
		for i in steps:
			pull(view,start.lerp(finish,float(i+1)/steps))
			await process_frame
		await process_frame
		verify(board.faces.size()==3 and board._grip_mode,"draw cuts before release, even past the food")
		turner_pointer(view,finish,"up")
		await create_timer(.37).timeout
		verify(board.faces.size()==3 and board._armed,"release cannot repeat a draw")
		await snap("draw")
	else:
		if day==1:
			await snap("ready")
			turner_pointer(view,at,"down")
			key(KEY_SPACE)
			turner_pointer(view,at,"up")
			await create_timer(.33).timeout
			verify(not board._armed and board.faces.size()==2,"cancel before contact")
		# A timer fires after processing and before that frame is drawn.
		# Inject before the next board tick to measure its first actual step.
		await process_frame
		var prior:Transform2D=board._knife_pose()
		var rest:Vector2=prior*board.EDGE_CENTRE
		turner_pointer(view,at,"down")
		verify(board._armed and (board._knife_pose()*board.EDGE_CENTRE).distance_to(rest)<1,"press takes the existing knife without jumping")
		if day==1:
			turner_pointer(view,at,"up")
			turner_pointer(view,at+Vector2(360,0),"hover")
		elif day==5:
			# The landing point follows a small correction while reaching.
			at+=Vector2(0,8)
			pull(view,at)
		await RenderingServer.frame_post_draw
		var moving:Vector2=board._knife_pose()*board.EDGE_CENTRE
		print("REACH ",tag," fraction=",rest.distance_to(moving)/rest.distance_to(at)," pieces=",board.faces.size())
		verify(rest.distance_to(moving)>1.0 and moving.distance_to(at)>1.0 and board.faces.size()==2,"first frame moves without early split")
		if day==1:await snap("reach")
		await create_timer(.17).timeout
		verify(board.faces.size()==3,"one cut on contact")
		if day==5:verify(board._blade.distance_to(at)<1,"press tracks the finger during pickup")
		if day==1:
			await snap("tap")
			await create_timer(.48).timeout
			verify(board.faces.size()==3 and not board._stroke,"quick tap cuts once and ignores later hover")
			var next:=Vector2.ZERO
			for f in board.faces.values():
				if f.body.get_meta("id")=="tomato":next=board.project(f.body.position,f.body)
			turner_pointer(view,next,"hover")
			turner_pointer(view,next,"down")
			turner_pointer(view,next,"up")
			await create_timer(.37).timeout
			verify(board.faces.size()==4,"second tap makes exactly one more cut")
		else:
			await create_timer(.65).timeout
			turner_pointer(view,at,"up")
			await process_frame
			var total:int=board.faces.size()
			verify(total>=4,"holding a fresh press advances across the same ingredient")
			await create_timer(.42).timeout
			verify(board.faces.size()==total and not board._stroke,"release stops chopping")
			await snap("hold")
	var after:=0.0
	for f in board.faces.values():
		after+=f.body.mass
		if f.body.get_meta("id")=="carrot":carrot+=1
	verify(carrot==1 and absf(after-mass)<.00001,"neighbour intact and mass conserved")
	await finish_board(view,game)

func switch_food(view:Control,board:Control,day:int,tomato:Vector2,mass:float)->void:
	var carrot:=Vector2.INF
	var wood:=Vector2(320,146)
	for face in board.faces.values():
		if face.body.get_meta("id")=="carrot":carrot=board.project(face.body.position,face.body)
	if not verify(carrot.is_finite() and board._food_hit(carrot) and board._food_hit(tomato) and not board._food_hit(wood),"switch targets on food and bare wood"):return
	# Interrupt an approach and a queued press. The physical up arrives after the key.
	if day==1:
		for cancel_key in [KEY_SPACE,KEY_ESCAPE]:
			turner_pointer(view,tomato,"down")
			turner_pointer(view,tomato,"up")
			turner_pointer(view,carrot,"down")
			key(KEY_R)
			verify(board._next_held and board._turning,"turn while the second press is held")
			key(cancel_key)
			turner_pointer(view,carrot,"up")
			await create_timer(.32).timeout
			verify(not board._armed and not board._next_tap.is_finite() and not board._next_held and board.faces.size()==2 and not view.kitchen.modal.visible,"key cancellation wins over late mouse up")
	# The next click starts at the first point and moves to the other food.
	# Day 1 loses the motion sample. Day 3 supplies it. Day 5 backs out onto wood.
	var start:=carrot if day==5 else tomato
	var end:=wood if day==5 else carrot
	turner_pointer(view,tomato,"down")
	turner_pointer(view,tomato,"up")
	turner_pointer(view,start,"down")
	if day==3:pull(view,end)
	turner_pointer(view,end,"up")
	turner_pointer(view,wood,"hover")
	verify(board._next_tap.distance_to(end)<1 and not board._next_held,"keep the release point and ignore later hover")
	await create_timer(.63).timeout
	var pieces:={"tomato":0,"carrot":0}
	var after:=0.0
	for face in board.faces.values():
		pieces[face.body.get_meta("id")]+=1
		after+=face.body.mass
	print("SECOND_RELEASE ",tag," start=",start," end=",end," pieces=",pieces)
	verify(pieces.tomato==2 and pieces.carrot==(1 if day==5 else 2) and absf(after-mass)<.00001,"only the intended ingredient is cut, with no loss")
	key(KEY_SPACE)
	await snap("switch")
	if day!=5 or pieces.carrot!=1:return
	# Let a held chop run out of wide pieces. Returning through the basket
	# must preserve the actual fragments without carrying the old gesture.
	turner_pointer(view,carrot,"down")
	await create_timer(2.6).timeout
	var n:int=board.faces.size()
	await create_timer(.54).timeout
	verify(n>3 and board.faces.size()==n and not board._next_piece(carrot,board._held_batch,true).is_finite(),"last wide piece is finished")
	turner_pointer(view,carrot,"up")
	var half:=Vector2.INF
	for face in board.faces.values():
		if face.body.get_meta("id")=="tomato":
			var center:Vector2=board.project(face.body.position,face.body)
			if board._food_hit(center):half=center
	if not verify(half.is_finite(),"a tomato half remains available after the last carrot slice"):return
	turner_pointer(view,half,"hover")
	turner_pointer(view,half,"down")
	key(KEY_SPACE)
	turner_pointer(view,half,"up")
	await create_timer(.32).timeout
	verify(not board._armed and board.faces.size()==n,"cancel a switch before contact, preserving earlier cuts")
	await click_at(half,view)
	await create_timer(.42).timeout
	verify(board.faces.size()==n+1 and view.kitchen.world.audio.last_cut_profile.get("ingredient")=="tomato","a new mouse tap cuts only the tomato")
	await click(board.get_node("BoardStock"),view)
	var service=view.kitchen.service
	if not await wait_stage(service,"basket"):return
	verify(not board._armed and not board._stroke and not board._next_tap.is_finite() and service.basket.saved,"returning to the basket parks the knife")
	await click(service.basket.next,view)
	if not await wait_stage(service,"board"):return
	await create_timer(.47).timeout
	after=0.0
	var tomatoes:=0
	for face in board.faces.values():
		after+=face.body.mass
		if face.body.get_meta("id")=="tomato":tomatoes+=1
	verify(board.faces.size()==n+1 and tomatoes==3 and not board._armed and absf(after-mass)<.00001,"basket round trip preserves every cut without a repeat")
	await snap("after-basket")

func pause_on_wood(view:Control,board:Control,mass:float)->void:
	# Draw up through a tomato, stopping on the wood just above it.
	# The near slice is still within automatic chopping distance.
	var bounds:=Rect2()
	for f in board.faces.values():
		if f.body.get_meta("id")!="tomato":continue
		bounds=Rect2(f.outline[0],Vector2.ZERO)
		for v:Vector2 in f.outline:bounds=bounds.expand(v)
	if not verify(bounds.has_area(),"fresh tomato on board"):return
	var x:=bounds.position.x+bounds.size.x*.32
	var start:=Vector2(x,bounds.end.y+18.0)
	var stop:=Vector2(x,bounds.position.y-8.0)
	if not verify(board.BOARD_AREA.has_point(start) and board.BOARD_AREA.has_point(stop) and not board._food_hit(start) and not board._food_hit(stop),"wood on both sides"):return
	await click_at(board.handle_point(),view)
	turner_pointer(view,start,"hover")
	turner_pointer(view,start,"down")
	pull(view,stop)
	await create_timer(.18).timeout
	var audio=view.kitchen.world.audio
	var sound:int=audio._last_effect.get("chop_juicy",-1)
	verify(board.faces.size()==3 and board._stroke and board._hits==1,"one crosscut before the pause")
	verify(not board._food_hit(stop) and stop.distance_to(board._last_contact)<156,"close enough to repeat but over bare wood")
	verify(audio.last_cut_profile.get("ingredient")=="tomato" and sound>=0,"tomato contact on first stroke")
	await snap("crosscut")
	await create_timer(.74).timeout
	var after_sound:int=audio._last_effect.get("chop_juicy",-1)
	print("WOOD_PAUSE ",tag," at=",stop," distance=",stop.distance_to(board._last_contact)," hits=",board._hits," pieces=",board.faces.size()," sound=",sound," -> ",after_sound)
	verify(board._hits==1 and board.faces.size()==3 and not board._food_hit(stop),"no automatic cut on bare wood")
	verify(after_sound==sound,"no second tomato sound")
	key(KEY_SPACE)
	turner_pointer(view,stop,"up")
	await create_timer(.35).timeout
	verify(not board._armed and not board._stroke and board.faces.size()==3,"putting down the knife cancels a delayed release")
	var after:=0.0
	for f in board.faces.values():after+=f.body.mass
	verify(absf(after-mass)<.00001,"no portion lost")
	await snap("rest")
	# Tiny corrections during pickup still count as holding the carrot.
	var at:=Vector2.INF
	for f in board.faces.values():
		if f.body.get_meta("id")=="carrot":at=board.project(f.body.position,f.body)
	if not verify(at.is_finite() and board._food_hit(at),"carrot still under its own outline"):return
	turner_pointer(view,at,"down")
	pull(view,at+Vector2(2,1))
	await create_timer(.86).timeout
	turner_pointer(view,at+Vector2(2,1),"up")
	var carrots:=0
	for f in board.faces.values():
		if f.body.get_meta("id")=="carrot":carrots+=1
	verify(carrots>=3 and board.faces.size()==carrots+2,"intentional hold chops the carrot alone")

func finish_board(view:Control,game)->void:
	key(KEY_SPACE)
	await settle()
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

func repeat_taps(view:Control,board:Control,day:int,at:Vector2,mass:float)->void:
	tag="%d-repeat"%day
	var target:=at
	if day in [3,4]:
		for f in board.faces.values():
			if f.body.get_meta("id")=="carrot":target=board.project(f.body.position,f.body)
		if day==4:at=target
	if day==5:
		for i in 2:
			turner_pointer(view,at,"down")
			turner_pointer(view,at,"up")
			await process_frame
		key(KEY_SPACE)
		await create_timer(.48).timeout
		verify(not board._armed and board.faces.size()==2,"rest cancels both taps before arrival")
	await process_frame
	turner_pointer(view,at,"down")
	turner_pointer(view,at,"up")
	# A separated seam, rapid second click, retarget in flight, or
	# a repeat during recovery. Use render ticks to bracket the press.
	var wait:float=[0.,.38,.06,.06,.18,.06][day]
	var elapsed:=0.0
	while elapsed<wait:
		await RenderingServer.frame_post_draw
		elapsed+=board.get_process_delta_time()
	var pose:Transform2D=board._knife_pose()
	var seam:bool=not board._food_hit(at)
	turner_pointer(view,target,"hover")
	turner_pointer(view,target,"down")
	if day!=5:turner_pointer(view,target,"up")
	var jump:float=(board._knife_pose()*board.EDGE_TIP).distance_to(pose*board.EDGE_TIP)
	print("TAPS ",tag," delay=",elapsed," seam=",seam," tip_jump=",jump)
	verify(jump<.1,"another tap cannot snap the blade out of its arc")
	if day in [2,3,5]:verify(board.faces.size()==2,"no split before the first knife arrives")
	if day==3:await snap("crossing")
	if day==5:
		await create_timer(.88).timeout
		turner_pointer(view,target,"up")
	await create_timer(.52).timeout
	var tomato:=0
	var carrot:=0
	var total:=0.0
	for f in board.faces.values():
		total+=f.body.mass
		if f.body.get_meta("id")=="carrot":carrot+=1
		else:tomato+=1
	print("PARTS ",tag," tomato=",tomato," carrot=",carrot," armed=",board._armed)
	verify(board._armed and not board._stroke,"stay in hand after the last tap")
	verify(absf(total-mass)<.00001,"repeat conserves both ingredients")
	if day==3:verify(tomato==2 and carrot==2,"one tap per ingredient lands in order")
	elif day==4:verify(tomato==1 and carrot==3,"two taps on a firmer carrot")
	elif day==5:verify(tomato>=4 and carrot==1,"a held second click keeps chopping")
	else:verify(tomato==3 and carrot==1,"two taps make two cuts in the same ingredient")
	turner_pointer(view,Vector2(822,140),"hover")
	await create_timer(.22).timeout
	await snap("done")
	await click_at(Vector2(320,146),view)
	await create_timer(.36).timeout
	verify(not board._armed and board.faces.size()==tomato+carrot,"bare wood away from the seam still parks the knife")

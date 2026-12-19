extends "res://tests/truck_counter_service_input.gd"
## Visit each day's actual service counter. No forced egg state or pan entry.
func visit(day:int,place:String,minute:int)->void:
	tag="%d-egg"%day
	host.campaign.journey.state.day=day
	host.campaign.journey.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location=host.campaign._district(place)
	host._world(place)
	await create_timer(.3).timeout
	host.walker.foot=Vector2(float(host._shop_fronts[place].x),872)
	host._refresh_shop_fronts()
	await wait_for_chef()
	key(KEY_E)
	await settle()
	var view:Control=host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounted"):return
	var game=view.kitchen
	var flow=game.service
	var w=game.world
	var pan=game.pan_closeup
	var board=game.board_closeup
	if not await wait_stage(flow,"order"):return
	await create_timer(.74).timeout
	if not await finish_line(view,"order") or not await wait_stage(flow,"ready"):return
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"):return
	var basket=flow.basket
	if day==1:
		check_stock(basket,false)
		await snap("fridge")
		food_mix.clear_buffer()
		await click(basket.slots.get_node("carrot"),view)
		await create_timer(.2).timeout
		listen("basket-carrot")
		verify(w.audio.effects.basket_contact.stream!=null,"the basket uses its own soft contact")
		await snap("chosen")
		for item in ["tomato","egg"]:
			await click(basket.slots.get_node(item),view)
			await create_timer(.21).timeout
		verify(basket.selected.size()==3,"three ingredients fit")
		await snap("basket-full")
		for item in ["carrot","tomato"]:
			await click(basket.slots.get_node(item),view)
			await create_timer(.21).timeout
		verify(basket.selected==["egg"],"keep the egg only")
	else:
		await click(basket.slots.get_node("egg"),view)
	await create_timer(.2).timeout
	if day in [2,5]:
		await click(basket.slots.get_node("tomato"),view)
		await create_timer(.2).timeout
	await snap("basket")
	await click(basket.next,view)
	if not await wait_stage(flow,"board"):return
	await create_timer(.35).timeout
	if not verify(board.hint.text.contains("egg" if lang=="en" else "鸡蛋"),"egg instructions at board"):return
	var egg:RigidBody2D
	for face in board.faces.values():
		if w._is_whole_egg(face.body): egg=face.body
	if not verify(is_instance_valid(egg),"whole egg"):return
	var kg:=egg.mass
	var whole_art:Node2D=egg.get_node("FoodArt")
	var intact_scale:=whole_art.scale
	var pos:Vector2=board.faces[egg.get_instance_id()].art.position
	await snap("board")
	if day==1:
		await click_at(board.handle_point(),view)
		await click_at(pos,view)
		verify(not egg.get_meta("cut",false) and w._is_whole_egg(egg) and not w._board_cut_candidate(egg),"a knife cannot open the shell")
		board.stop_gesture()
	if day==5:
		# A mixed board still accepts a direct cut on the vegetable.
		var tomato:=Vector2.INF
		for face in board.faces.values():
			if face.body.get_meta("id")=="tomato":tomato=board.project(face.body.position,face.body)
		if not verify(tomato.is_finite() and not board._armed,"tomato beside egg, knife parked"):return
		await click_at(tomato,view)
		await create_timer(.35).timeout
		verify(board._armed and board.faces.size()==3 and w._is_whole_egg(egg),"click cuts the tomato only")
		await snap("mixed-cut")
	if day in [2,5]:
		food_mix.clear_buffer()
		await click(board.get_node("AddPrep"),view)
		if not verify(flow.phase=="pan" and not board.has_node("PreparedPortions"),"single tap tips tomato and reserves egg"):return
		await create_timer(1.1).timeout
		listen("pan-tomato-%d"%day)
		verify(w.audio.last_landing=="tomato:juicy","tomato has its own pan contact: "+w.audio.last_landing)
		if not verify(game.session.dish.any(func(d):return d.id=="tomato"),"tomato in pan"):return
		verify(game.prep.pending.size()==1 and game.prep.pending.front()==egg,"only the unbroken egg waits for a rim strike")
	elif day==3:
		await click(board.get_node("AddPrep"),view)
	else: await click_at(pos,view)
	if not await wait_stage(flow,"pan"):return
	await create_timer(.35).timeout
	if not verify(is_instance_valid(game.prep.rim_egg),"wait for a rim strike"):return
	var aim:Vector2=pan.CENTER+Vector2.from_angle([0.,-.6,2.2,PI,PI/2,0.][day])*375.
	var held=game.prep.rim_egg
	verify(held.prompt.is_visible_in_tree() and held.prompt.text.contains("rim" if lang=="en" else "锅沿"),"rim hint")
	verify(held.SHELL_SIZE==Vector2(139,156) and whole_art.scale.is_equal_approx(intact_scale),"intact shell is unchanged")
	var seam:Vector2=(held.SEAM[1]-Vector2(.5,.5))*held.SHELL_SIZE
	var low:Vector2=(held.SEAM[6]-Vector2(.5,.5))*held.SHELL_SIZE
	var a:Transform2D=held._half_pose(-1,.155)
	var b:Transform2D=held._half_pose(1,.155)
	verify((a*seam).distance_to(b*seam)<.05 and (a*low).distance_to(b*low)>7.0,"upper seam hinges before hands part")
	await snap("ready")
	await click_at(pan.CENTER,view)
	await swipe(view,[held.at,pan.CENTER,pan.CENTER])
	await create_timer(.28).timeout
	verify(w._is_whole_egg(egg) and egg.get_meta("on_board",false) and not egg.get_meta("enrolled",false) and not flow._can_plate(),"centre miss reserves intact egg")
	if day==1:
		key(KEY_ESCAPE)
		await create_timer(.28).timeout
		if not verify(not is_instance_valid(game.prep.rim_egg) and not game.modal.visible and game.prep.available(egg),"back out without losing egg"):return
		await click(pan.get_node("AddPrep"),view)
		await create_timer(.23).timeout
		held=game.prep.rim_egg
	if day==2:
		await swipe(view,[held.at,aim-Vector2(12,0),aim,aim],"egg-contact")
	elif day==4:await swipe(view,[held.at,aim])
	elif day==3:key(KEY_ENTER)
	else:await click_at(aim,view)
	var deadline:=Time.get_ticks_msec()+1250
	while not egg.get_meta("egg_cracking",false) and Time.get_ticks_msec()<deadline: await process_frame
	if not verify(egg.get_meta("egg_cracking",false) and is_instance_valid(held),"shell opens on strike"):return
	verify(absf(held.strike.distance_to(pan.CENTER)-375.0)<.1,"strike lies on metal lip")
	if day==2:verify(held._approach<.11,"release on the lip responds immediately")
	if day==4:verify(held._approach>.18 and held._approach<=.235,"rapid far release travels to the opposite edge")
	await create_timer(.03).timeout
	await snap("crack")
	if "--qa-away" in OS.get_cmdline_user_args():
		await check_away(view,"pan",egg)
		verify(egg.get_meta("egg_cracking",false),"return during shell opening")
	await click_at(aim,view)
	var id:=egg.get_instance_id()
	var poured:=false
	var opening_seen:=false
	var spreading_seen:=false
	var previous:=-1.0
	deadline=Time.get_ticks_msec()+1400
	while egg.get_meta("egg_cracking",false) and is_instance_valid(held) and Time.get_ticks_msec()<deadline:
		if pan.pieces.has(id):
			var art=pan.pieces[id].art
			var spread:float=art.egg_pool.x
			# Pan projection can precede the first pour by one frame.
			if held._drop.is_finite():
				if spread<previous-.001:verify(false,"white cannot shrink again during the pour")
				previous=spread
				if spread<.50 and art.scale.x>.80:opening_seen=true
				if spread>.50 and spread<.99:spreading_seen=true
				if not poured and held._impact>=.345:
					poured=true
					await snap("pour")
		await process_frame
	verify(poured and opening_seen and spreading_seen,"rounded yolk falls before the white spreads")
	await create_timer(1.12).timeout
	await snap("landed")
	verify(not is_instance_valid(game.prep.rim_egg) and game.prep.pending.is_empty(),"no ghost egg")
	verify(egg.get_meta("egg_taps",0)==1 and egg.get_meta("thermal",{}).get("egg_opened",false),"egg cracked once")
	var waste:=0.0
	for half in w._egg_shells.get_children():
		waste+=half.mass
		verify(half.get_meta("source_uid")==egg.get_meta("instance_uid"),"shell from original egg")
	verify(w._egg_shells.get_child_count()==2 and absf(kg-egg.mass-waste)<.00001,"both shell halves accounted for")
	if not verify(egg.get_meta("enrolled",false) and w.pan.contains_food(egg) and game.session.dish.filter(func(d):return d.id=="egg" and d.get("physics_id")==egg.get_instance_id()).size()==1,"one original edible portion"):return
	if day in [2,5]:verify(game.session.dish.any(func(d):return d.id=="tomato"),"tomato stays inside")
	var visible_egg=pan.pieces[id].art
	verify(visible_egg.egg_pool.is_equal_approx(Vector2.ONE) and whole_art.scale.is_equal_approx(Vector2.ONE*1.12),"only opened egg gains twelve percent")
	verify(visible_egg.scale.is_equal_approx(whole_art.scale*pan.MAGNIFICATION),"same enlarged projection as the turner")
	var shape:PackedVector2Array=pan.pieces[id].outline
	var bounds:=Rect2(shape[0],Vector2.ZERO)
	for point in shape:bounds=bounds.expand(point)
	verify(bounds.size.x>bounds.size.y*1.7,"no shell shadow or upright turner area")
	await heat(view,2)
	for step in 100:
		if float(egg.get_meta("thermal").get("egg_white_set",0))>=.94:break
		await create_timer(.19).timeout
	print("WHITE ",day," ",egg.get_meta("thermal").get("egg_white_set",0))
	verify(float(egg.get_meta("thermal").get("egg_white_set",0))>.8,"egg white sets")
	await heat(view,0)
	await snap("cook")
	if day==3:
		var button:Button=pan.get_node("AddWater")
		var tap:Vector2=button.get_global_transform_with_canvas()*(button.size*.5)
		turner_pointer(view,tap,"down")
		await create_timer(.38).timeout
		await snap("enamel")
		turner_pointer(view,tap,"up")
		await create_timer(.55).timeout
		await snap("kettle-away")
	verify(egg.get_meta("thermal").core_c>22.0 and pan.pieces.has(egg.get_instance_id()),"same egg heats")
	await click(flow.plate,view)
	if not await wait_stage(flow,"plate"):return
	await snap("plate")
	verify(egg.get_meta("plated",false),"same egg on plate")
	var plated:Dictionary=game._plating_canvas._visuals[id]
	verify(plated.source_scale.is_equal_approx(whole_art.scale) and plated.art.egg_pool.is_equal_approx(Vector2.ONE),"plate uses the fully spread egg")
	var serve:Button=game.modal.find_child("PlateServe",true,false)
	await click(serve,view)
	await create_timer(.4).timeout
	var anyway:Button=game.modal.find_child("ServeAnyway",true,false)
	if is_instance_valid(anyway) and anyway.is_visible_in_tree():await click(anyway,view)
	if not await wait_stage(flow,"feedback"):return
	verify(game.session.served==1,"served once")
	await create_timer(.6).timeout
	if not await finish_line(view,"feedback") or not await wait_stage(flow,"order"):return
	verify(w._egg_shells.get_child_count()==0 and game.session.dish.is_empty(),"clear for next guest")
	key(KEY_ESCAPE)
	await create_timer(.28).timeout
	await click(view.get_node("CloseCooking"))
	await create_timer(.26).timeout
	var close:Button=game.modal_body.find_child("EndShift",true,false)
	if not verify(is_instance_valid(close),"end shift"):return
	await click(close,view)
	await create_timer(.26).timeout
	await click(view.get_node("CloseCooking"))
	await settle()
	verify(host.view=="world" and not is_instance_valid(host.modal),"return to street")

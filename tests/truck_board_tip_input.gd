extends "res://tests/truck_counter_service_input.gd"
## One board tilt in the real counter UI, then an uninterrupted spill and drain.
func visit(day:int,place:String,minute:int) -> void:
	tag = "%d-tip"%day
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
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"): return
	var ids := ["tofu"] if day==3 else ["tomato","carrot"]
	for id in ids:
		await click(flow.basket.slots.get_node(id),view)
		await create_timer(.22).timeout
	await click(flow.basket.next,view)
	if not await wait_stage(flow,"board"): return
	await create_timer(.38).timeout
	if not verify(board.faces.size()==ids.size(),"stock matches board"): return
	var expected_mass := 0.0
	for f in board.faces.values(): expected_mass += f.body.mass
	await click_at(board.handle_point(),view)
	for i in (17 if day==3 else 4):
		var largest := 0.0
		var aim := Vector2.ZERO
		for f in board.faces.values():
			if f.body.mass<=largest: continue
			largest = f.body.mass
			aim = board.project(f.body.position,f.body)
		await click_at(aim,view)
		await create_timer(.24).timeout
	await create_timer(.32).timeout
	var cuts := []
	for f in board.faces.values(): cuts.append(f.body)
	verify(cuts.size()>=(12 if day==3 else 4),"dense cuts from real knife contacts")
	var zooms:Dictionary={}
	for part in cuts:zooms[part.get_instance_id()]=board._projection_for(part).x.length()
	if DisplayServer.get_name()!="headless":await snap("prepared")
	var start := Time.get_ticks_msec()
	await click(board.get_node("AddPrep"),view)
	if not verify(flow.phase=="pan","one click changes to skillet"): return
	var peak := 0
	var released := -1
	var landed := -1
	var first := -1
	while Time.get_ticks_msec()-start<2500:
		var now := Time.get_ticks_msec()-start
		var seen := 0
		for part in cuts:
			if part.get_meta("enrolled",false): seen += 1
		peak = maxi(peak,game.prep._falling.size())
		if first<0 and seen: first = now
		if released<0 and game.prep.pending.is_empty(): released = now
		if seen==cuts.size():
			landed = now
			break
		await process_frame
	print("BOARD_TIP ",tag," pieces=",cuts.size()," simultaneous=",peak," last_release_ms=",released," first_contact_ms=",first," last_contact_ms=",landed)
	if "--kitchen-flow" in OS.get_cmdline_user_args():
		await create_timer(.48).timeout
		await continuous_pour(view,game,zooms)
		return
	verify(peak>=2 and released>=0 and released<550 and landed>=0 and landed<1050,"single continuous tip with overlapping falls")
	await create_timer(.42).timeout
	var mass := 0.0
	for part in cuts:
		mass += part.mass
		verify(part.get_meta("enrolled",false) and game.world.pan.contains_food(part),"cut remains in pan")
		verify(game.session.dish.filter(func(d):return d.get("physics_id")==part.get_instance_id()).size()==1,"cut counted once")
	# Cut tofu sheds liquid into the pan even on a cold stove. Count the
	# water that left the solid along with the mass of each original cut.
	var total:float = mass+game.world.pan.water_ml*.001
	print("TIP_MASS ",expected_mass," -> ",mass," + ml ",game.world.pan.water_ml)
	verify(absf(total-expected_mass)<.00001,"original weight including released juices")
	verify(game.prep.batches().is_empty(),"nothing left behind")
	await snap("together")
	var skillet = game.pan_closeup
	await click(skillet.get_node("SeasonFromPan"),view)
	await create_timer(.16).timeout
	var rack:Control = flow.rack
	var wooden_edge := rack.get_rect().grow(12)
	verify(rack.is_visible_in_tree() and flow._spices.size()==14,"all seasonings in one rack")
	verify(wooden_edge.position.y>flow.plate.get_rect().end.y and wooden_edge.end.y<=389 and wooden_edge.end.x<=1600,"wood clear of plate and handle")
	for jar in rack.get_children():
		verify(jar.size.x>=72 and jar.size.y>=64 and wooden_edge.encloses(Rect2(jar.position+rack.position,jar.size)),"whole jar target within shelf")
	await snap("season")
	var jar_button:Button = rack.get_node("Season_cumin")
	var icon:TextureRect = flow._spices["cumin"]
	var pos:Vector2 = jar_button.get_global_transform_with_canvas()*(jar_button.size*.5)
	turner_pointer(view,pos,"hover")
	await create_timer(.29).timeout
	verify(icon.scale.y*icon.size.y>=80 and jar_button.get_global_transform_with_canvas()*(jar_button.size*.5)==pos,"lift jar without moving the hit target")
	await snap("inspect")
	var label:Label = flow.pours.get_node("BottleName")
	verify(label.visible and label.text==jar_button.accessibility_name and label.position.y>=492 and label.get_rect().end.y<574,"name tag between handle and dial")
	var original_slot := jar_button.get_global_rect()
	var aim:Vector2 = skillet.CENTER+Vector2(skillet.RIM,0)
	turner_pointer(view,pos,"down")
	await process_frame
	# Hold the click close to its start, then move just outside the lip.
	held_motion(view,pos+Vector2(8,1))
	await process_frame
	verify(not flow.pours._drag and not label.visible,"small hand movement is still a tap")
	held_motion(view,aim+Vector2(50,0))
	await create_timer(.19).timeout
	verify(flow.pours._drag and icon.rotation<-.55 and icon.rotation> -2.1,"the wrist turns before crossing the rim")
	var before:float = icon.rotation
	await snap("approach")
	held_motion(view,aim-Vector2(6,0))
	verify(absf(icon.rotation-before)<.05,"no change of pose in a single pointer event")
	held_motion(view,aim+Vector2(20,0))
	turner_pointer(view,aim+Vector2(20,0),"up")
	await process_frame
	verify(not flow.pours.busy() and jar_button.get_global_rect()==original_slot,"slots stay in place during return")
	await create_timer(.23).timeout
	verify(icon.scale==Vector2.ONE and absf(icon.rotation)<.001 and icon.z_index==0 and icon.position.distance_to((jar_button.size-icon.size)*.5)<.1,"returns precisely to original shelf")
	turner_pointer(view,pos,"down")
	held_motion(view,aim+Vector2(100,0))
	await process_frame
	key(KEY_ESCAPE)
	await process_frame
	verify(not flow.pours.busy() and rack.visible and not game.modal.visible and icon.z_index==0,"Escape aborts the held bottle only")
	turner_pointer(view,aim+Vector2(100,0),"up")
	await swipe(view,[pos,Vector2(1210,410),Vector2(1320,528)])
	verify(not game.session.dish.any(func(part):return part.id=="cumin") and not flow.pours.busy() and icon.visible,"put back when released outside pan")
	if day==2 or day==5:
		# Simulate two coalesced events. Even a one-frame flick must show
		# the lip reaching the target, without pouring a second portion.
		var sauce:Button = rack.get_node("Season_ketchup")
		var jar_start:Vector2 = sauce.get_global_transform_with_canvas()*(sauce.size*.5)
		var spot:Vector2 = skillet.CENTER+Vector2(-125,105)
		var servings:int = game.session.dish.size()
		turner_pointer(view,jar_start,"down")
		held_motion(view,spot)
		turner_pointer(view,spot,"up")
		verify(not flow.pours.busy() and flow.pours._pour_tail>0,"flick releases the mouse immediately")
		var tipped := false
		for frame in 30:
			await process_frame
			if flow.pours._pour_tail<=0: break
			if flow.pours._tilt>.96:
				tipped = flow.pours._mouth.distance_to(spot)<45 and flow.pours._returning.rotation< -1.75
				await snap("flick")
				break
		verify(tipped,"fast release finishes turning above the aimed spot")
		await create_timer(.4).timeout
		verify(not is_instance_valid(flow.pours._returning) and game.session.dish.size()==servings+1,"one flick adds exactly one portion and returns to shelf")
	await click(skillet.get_node("SeasonFromPan"),view)
	if day==4:
		var probe = game.Session.new()
		probe._catalog = game.session._catalog
		for i in 45:
			if not probe.add_ingredient("oil",{"liquid_state":{},"amount_ml":1}): break
		verify(probe.dish.size()==45,"45 doses registered")
		verify(probe.has_portion_room(false,9) and not probe.has_portion_room(true,4),"45 liquid portions leave room for nine cuts")
		for i in 9:
			if not probe.add_ingredient("tofu",{"batch_uid":"one_block","cut":true}): break
		verify(probe.dish.size()==54,"all nine solid cuts still registered")
		var archived:Dictionary = preload("res://modules/restaurant/ui/recipe_book.gd").recipe_dish(probe.plate(),day)
		verify(archived.ingredients.size()==2 and archived.ingredients[0].volume_ml==45,"dose total and second ingredient survive recipe grouping")
		verify(not probe.has_portion_room(false,40),"solid cap still enforced")
	if day!=3:
		await click_at(skillet.PARK,view)
		var hit := Vector2.ZERO
		var target = null
		for id in skillet.pieces:
			var part:Dictionary = skillet.pieces[id]
			hit = part.bounds.get_center()
			if skillet._solid_under(hit)==id:
				target = part.body
				break
		if verify(is_instance_valid(target),"touchable cut after landing"):
			await swipe(view,[hit,hit+Vector2(4,-1),hit+Vector2(5,-2)])
			await create_timer(.46).timeout
			verify(target._turned and skillet._keep_grip,"slight hand movement lifts and turns the intended cut, grip stays")
			await snap("turned")
		skillet.cancel_turner()
	if day==3:
		var lens = game.pan_closeup
		var inlet:Button = lens.get_node("AddWater")
		var at:Vector2 = inlet.get_global_transform_with_canvas()*(inlet.size*.5)
		turner_pointer(view,at,"down")
		await create_timer(.62).timeout
		await snap("water")
		var spill = lens._spill
		for i in 460:
			if spill._head>.065: break
			await process_frame
		verify(spill._head>0 and spill.pool_radius()==0,"dry hob until crest lands")
		await snap("crest")
		await create_timer(.21).timeout
		await snap("lip")
		await create_timer(.25).timeout
		verify(spill._landed>0 and spill.pool_radius()>0,"first pool at foot of skillet")
		await snap("foot")
		await create_timer(.65).timeout
		await snap("spreading")
		await create_timer(1.95).timeout
		turner_pointer(view,at,"up")
		verify(spill.pool_radius()>1150 and not lens.knob.enabled,"full spill locks wet burner")
		await snap("full")
		await click(lens.get_node("SwapView"),view)
		if not await wait_stage(flow,"board"): return
		await create_timer(.26).timeout
		await click(board.get_node("SwapView"),view)
		if not await wait_stage(flow,"pan"): return
		await create_timer(.26).timeout
		verify(spill.pool_radius()>0 and spill._head==0 and flow.pours.tap==0,"return keeps standing water without a second pour")
		await snap("return")
		var drain:Button = lens.get_node("DrainWater")
		at = drain.get_global_transform_with_canvas()*(drain.size*.5)
		turner_pointer(view,at,"down")
		await create_timer(3.30).timeout
		turner_pointer(view,at,"up")
		verify(spill.pool_radius()==0 and flow.pours.flood_ml==0 and lens.knob.enabled,"drained and can cook again")
		await snap("dry")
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

func held_motion(view:Control,p:Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
	event.global_position = event.position
	root.push_input(event,true)

func continuous_pour(view:Control,game,zooms:Dictionary)->void:
	var pan=game.pan_closeup
	var flow=game.service
	var meter=flow.pours
	var detector=pan.get_node("PanSmoke")
	for key in zooms:
		if not verify(pan.pieces.has(key),"same piece reached the skillet"):return
		var piece:Dictionary=pan.pieces[key]
		verify(piece.art.scale.is_equal_approx(piece.body.get_node("FoodArt").scale*zooms[key]),"cut retains board scale")
	if DisplayServer.get_name()!="headless":await snap("same-scale")
	game._change_heat("high")
	var clock:=create_timer(78.0)
	var smoked:=false
	while detector.alarm_count==0 and clock.time_left>0:
		if detector.strength>.14:smoked=true
		await process_frame
	print("DRY_SMOKE ",detector.alarm_count," oil ",detector.oil_ml," heat ",game.world.reactions.pan_c," exposure ",detector.exposure)
	verify(smoked and detector.alarm_count==1 and not game.session.heating and game.achievements.earned("charred_kitchen"),"high heat, no oil, smoke and one saved award")
	if DisplayServer.get_name()!="headless":await snap("charred")
	game._change_heat("off")
	for spice in ["oil","ketchup","cumin"]:
		var bottle=flow._bottle(spice)
		bottle.set_meta("remaining_ml",0.0)
		verify(flow._pour(spice,pan.CENTER,true) and float(bottle.get_meta("remaining_ml"))>0.0,"refill "+spice)
		await create_timer(.3).timeout
	meter._flow(game.world.pan_free_ml()+20.0)
	verify(not game.achievements.earned("flooded_kitchen"),"splash is not a flood")
	var count_before:int=game.world._foods.get_child_count()
	for spice in ["oil","ketchup","cumin"]:
		for i in 100:
			if not verify(flow._pour(spice,pan.CENTER,true),"keep pouring "+spice):return
		verify(pan._spill.seasoning_ml>0 and game.world._foods.get_child_count()==count_before,"excess over the lip without extra bodies")
		await create_timer(.35).timeout
		if DisplayServer.get_name()!="headless":await snap("overflow-"+spice)
	meter._flow(meter.FLOOD_ML+game.world.pan_free_ml())
	var reopened=load("res://modules/restaurant/storage/kitchen_achievements.gd").new(game.achievements.path)
	verify(reopened.earned("flooded_kitchen") and reopened.earned("charred_kitchen") and reopened.unlock("flooded_kitchen")==0,"both awards survive and stay unique")
	await create_timer(.35).timeout
	if DisplayServer.get_name()!="headless":await snap("flooded")
	host._close()
	await settle()

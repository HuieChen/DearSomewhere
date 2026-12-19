extends "res://tests/truck_counter_service_input.gd"
## Paired dry-pan runs. Identical cold starts and total burner time.
## The reaction clock is stepped in equal quarters for a repeatable comparison.
## Turning still requires real rendered input, contact, takeoff and landing.
func material_checks() -> void:
	var snapshot = load("res://modules/restaurant/domain/food_snapshot.gd")
	for id in ["carrot","mushroom","potato","salmon","onion","bread"]:
		var d := {"id":id}
		var flat:Dictionary = thermal_model.make_state(d,.1)
		var toss:Dictionary = flat.duplicate(true)
		var water:Dictionary = flat.duplicate(true)
		var raised:Dictionary = flat.duplicate(true)
		var gentle:Dictionary = flat.duplicate(true)
		var neighbour:Dictionary = flat.duplicate(true)
		var warning := -1
		var failed := -1
		for frame in 600:
			for s:Dictionary in [flat,toss]:
				thermal_model.advance(s,d,1.0/30,180.,22.,false,.1)
			thermal_model.advance(water,d,1.0/30,180.,100.,true,.1)
			thermal_model.advance(raised,d,1.0/30,180.,22.,false,.1,22.,1.,.055)
			thermal_model.advance(gentle,d,1.0/30,121.,22.,false,.1)
			thermal_model.advance(neighbour,d,1.0/30,180.,22.,false,.1)
			if frame%120==119:
				thermal_model.stir(flat,.3,false)
				thermal_model.stir(toss,.3,true)
			if warning<0 and thermal_model.turn_risk(flat)>=thermal_model.TURN_SOON: warning=frame
			if failed<0 and thermal_model.is_scorched({"thermal":flat}): failed=frame
		print("FACE ",id," warning ",warning," burnt ",failed," left ",flat.char," turned ",toss.char)
		verify(warning>=0 and failed-warning>=105,id+" time to react")
		verify(flat.char[1]==0 and flat.char[0]>.15,id+" sliding does not cool the underside")
		verify(flat.sear_load==neighbour.sear_load and flat.char==neighbour.char,id+" pushing cannot substitute for a turn")
		verify(thermal_model.turn_risk(gentle)<thermal_model.turn_risk(flat) and gentle.char.max()==0,id+" a cooler pan gives more time")
		verify(not thermal_model.is_scorched({"thermal":toss}) and minf(toss.brown[0],toss.brown[1])>0,id+" both sides golden")
		verify(thermal_model.turn_risk(water)==0 and water.char.max()==0,id+" boiling is exempt")
		verify(thermal_model.turn_risk(raised)==0 and raised.char.max()==0,id+" airborne is exempt")
		var mark:float=flat.char[0]
		thermal_model.stir(flat,.0,true)
		thermal_model.advance(flat,d,1.,100.,100.,true,.1)
		verify(flat.char[0]==mark and thermal_model.turn_risk(flat)==0,id+" turning never erases scorch")
		verify(neighbour.contact_face==0 and thermal_model.turn_risk(neighbour)>thermal_model.TURN_NOW,id+" turning one item leaves its neighbour exposed")
		verify(snapshot.thermal_valid(flat),id+" stored exposure valid")
		var child:Dictionary=thermal_model.split_state(flat,.5)
		child.sear_load[0]=999.
		verify(not snapshot.thermal_valid(child) and snapshot.thermal_valid(flat),id+" independent state")
		flat.erase("sear_load")
		verify(snapshot.thermal_valid(flat) and thermal_model.turn_risk(flat)==0,id+" legacy save valid")
	for id in ["butter","salt","oil","sock"]:
		var d := {"id":id}
		var s:Dictionary=thermal_model.make_state(d,.1)
		for i in 480:thermal_model.advance(s,d,1.0/30,190.,22.,false,.1)
		verify(thermal_model.turn_risk(s)==0,id+" no flip request")

func check_cooking(flip:bool) -> void:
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
	var game=view.kitchen
	var flow=game.service
	if not await wait_stage(flow,"order"):return
	await create_timer(.74).timeout
	if not await finish_line(view,"order"):return
	if not await wait_stage(flow,"ready"):return
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"):return
	var basket=flow.basket
	await click(basket.slots.get_node("mushroom"),view)
	await click(basket.next,view)
	if not await wait_stage(flow,"board"):return
	await create_timer(.42).timeout
	await click(game.board_closeup.get_node("AddPrep"),view)
	if not await wait_stage(flow,"pan"):return
	await create_timer(1.3).timeout
	var pan=game.pan_closeup
	if not verify(pan.pieces.size()==1,"one mushroom"):return
	var part:Dictionary=pan.pieces.values()[0]
	var food=part.body
	var s:Dictionary=food.get_meta("thermal")
	var cooker=game.world.reactions
	var label:Label=flow.heat_note
	var prompt := "Golden. Flick up to flip." if lang=="en" else "底下煎黄了，往上挑翻面"
	var urgent_prompt := "Flip now or it'll burn!" if lang=="en" else "快翻面，底下要糊了！"
	if "--live-heat" in OS.get_cmdline_user_args():
		# No manual simulation advance. Measure the same flame in the real pan.
		var wall := Time.get_ticks_msec()
		var tick := Engine.get_physics_frames()
		var start:float = cooker.clock
		await heat(view,2)
		var first_gold := -1.0
		var ready := -1.0
		var seconds := 0.0
		var flipped := 0
		var last := -1.0
		while seconds<38 and Time.get_ticks_msec()-wall<65000:
			await process_frame
			seconds = (Engine.get_physics_frames()-tick)/float(Engine.physics_ticks_per_second)
			if game.session.plate().raw_count==0 and ready<0:
				ready=seconds
			if game.session.plate().burnt:break
			if game.Session.Thermal.turn_risk(s)>=game.Session.Thermal.TURN_SOON and last+1.0<seconds:
				last=seconds
				if first_gold<0:
					first_gold=seconds
					await process_frame
					verify(label.is_visible_in_tree() and label.text==prompt,"live pan shows how to turn the golden side")
					await snap("live-prompt")
				var old:int = s.contact_face
				var point:Vector2=part.art.position
				var direction:Vector2=pan._scoop_direction(point)
				await swipe(view,[point-direction*69,point-direction*21,point+direction*22,point+direction*69])
				await create_timer(.65).timeout
				if not verify(s.contact_face!=old,"real-time gesture turns one face"):return
				flipped+=1
			if flipped>0 and ready>0:break
		print("REAL_COOK game_seconds=",seconds," wall_ms=",Time.get_ticks_msec()-wall," gold=",first_gold," ready=",ready," turns=",flipped," unpaced_seconds=",cooker.clock-start)
		verify(flipped>0 and ready>0 and not game.session.plate().burnt and cooker.clock-start>seconds,"turned, ready and faster than unpaced heat")
		await heat(view,0)
		await snap("cooked")
		return
	cooker.set_physics_process(false)
	await heat(view,2)
	if not verify(game.session.heating and game.session.heat_level=="medium","selected medium"):return
	var warned := -1
	var urgent := -1
	var burned := -1
	var turns := 0
	var next := 0
	for i in range(1,145):
		cooker.advance(.25)
		await process_frame
		if i%2==0:await process_frame
		if i%20==0:print("PAN ",i*.25," ",cooker.pan_c," ",s.faces_c," ",s.brown," ",s.char," ",s.cooked," ",label.text)
		if label.text==prompt and warned<0:
			warned=i
			verify(not game.session.plate().burnt,"first prompt is early")
			verify(label.is_visible_in_tree() and label.get_line_count()==1 and label.position.y>=flow.game.pan_closeup.get_node("AddWater").get_rect().end.y+15 and label.get_rect().end.y<=880 and not label.get_rect().intersects(flow.plate.get_rect()),"instruction fits")
			await snap("turn")
			next=i+4
		if label.text==urgent_prompt:
			if urgent<0:
				urgent=i
				verify(label.is_visible_in_tree() and label.get_line_count()==1,"urgent prompt fits")
				await snap("urgent")
		if flip and next>0 and i==next:
			var side:int=s.contact_face
			var at:Vector2=part.art.position
			var dir:Vector2=pan._scoop_direction(at)
			await swipe(view,[at-dir*69,at-dir*21,at+dir*22,at+dir*69])
			await create_timer(.65).timeout
			if not verify(s.contact_face!=side,"scoop swapped actual face"):return
			turns+=1
			if turns==1:
				verify(label.text!=prompt,"turn retires stale prompt")
				await snap("flipped")
			next+=16
		if game.session.plate().burnt and burned<0:
			burned=i
			await snap("caught")
	await heat(view,0)
	await create_timer(.12).timeout
	await snap("final")
	var dish:Dictionary=game.session.plate()
	print("SEAR ",tag," warning ",warned*.25," urgent ",urgent*.25," burn ",burned*.25," turns ",turns," brown ",s.brown," char ",s.char," cooked ",s.cooked," status ",label.text)
	verify(warned>0 and label.text not in [prompt,urgent_prompt],"warning appears, resolves on shutoff")
	if flip:
		verify(turns>=2 and not dish.burnt and dish.raw_count==0,"flipped meal ready")
	else:
		verify(urgent>warned and burned-urgent>=5 and dish.burnt,"untouched warned before burning")
		verify(s.char[1]==0,"opposite face has not burned")
		# Reveal the actual contact side after the comparison has ended.
		var at:Vector2=part.art.position
		var dir:Vector2=pan._scoop_direction(at)
		await swipe(view,[at-dir*69,at-dir*21,at+dir*22,at+dir*69])
		await create_timer(.68).timeout
		verify(s.contact_face==1 and game.session.plate().burnt,"a late turn reveals the scorched underside")
		var paint := part.art.material as ShaderMaterial
		verify(paint != null and float(paint.get_shader_parameter("charred"))>.35,"dark pigment visible on the exposed face")
		await snap("underside")
	await click(flow.plate,view)
	if not await wait_stage(flow,"plate"):return
	await create_timer(.28).timeout
	verify(game.session.plate().burnt==dish.burnt,"plating keeps surface outcome")
	await snap("plate")
	var serve=game.modal.find_child("PlateServe",true,false)
	if not verify(is_instance_valid(serve),"serve action"):return
	await click(serve,view)
	await create_timer(.40).timeout
	var anyway=game.modal.find_child("ServeAnyway",true,false)
	if is_instance_valid(anyway) and anyway.is_visible_in_tree():
		await click(anyway,view)
	if not await wait_stage(flow,"feedback"):return
	await create_timer(.82).timeout
	if not verify(game.session.served_meals.size()==1,"one serving"):return
	var meal:Dictionary=game.session.served_meals[0]
	verify(meal.dish.burnt==dish.burnt,"customer gets the same food")
	verify(meal.dish.quality>.7 if flip else meal.dish.quality<.3,"different cooking outcome")
	print("GUEST ",tag," ",meal.customer_id," ",meal.score," ",meal.feedback)
	await snap("feedback")

func run() -> void:
	material_checks()
	var flip := OS.get_environment("SHOP_QA_TURN")=="1"
	tag="turned" if flip else "still"
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(960,540)
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	await check_cooking(flip)
	print("GRIP_RESULT ",count," ",issues)
	# Closing the game also retires the running pan and mixer voices.
	if issues.is_empty():
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		quit(1)

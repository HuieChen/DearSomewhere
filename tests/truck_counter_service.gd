extends "res://tests/truck_plating_hands.gd"
## Board inputs, pantry size and three successive guest responses on the actual counter.
## This fixture accelerates waits and supplies one ingredient for each plating check.
var settlements := []

func run() -> void:
	english = "--english" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--round="): variant_id = int(arg.trim_prefix("--round="))
	root.unfocusable = true
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(960,540) if english else Vector2i(1280,720)
	if "--wide-plate" in OS.get_cmdline_user_args(): root.size = Vector2i(1920,1080)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600,900)
	host.preferences.values.language = "en" if english else "zh"
	host.core.save_path = out.path_join("counter.json")
	host.core.new_game()
	var journey = host.campaign.journey
	journey.path = out.path_join("day.json")
	check(journey.new_journey(),"isolated journey")
	journey.state.intro_seen = true
	journey.state.day = 1 + variant_id % 5
	journey.state.minute = 780
	host.core.state.minute = 780
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await pause(.65)
	host.walker.foot = Vector2(host._shop_fronts.food_truck.x,872)
	host._refresh_shop_fronts()
	await pause(.28)
	await click_root_control(host._shop_fronts.food_truck.door)
	await wait_for_truck_door()
	kitchen_view = host.modal
	if not check_entry_view(kitchen_view): finish(); return
	game = kitchen_view.kitchen
	w = game.world
	pan = w.pan
	room = game.truck_room
	await pause(.5)
	report = {"day":journey.state.day,"en":english,"waits":[]}
	if "--board-click" in OS.get_cmdline_user_args():
		await tomato()
	elif "--portion-size" in OS.get_cmdline_user_args():
		await spice()
	else:
		await three_guests()
	finish()

func tomato() -> void:
	var board = game.board_closeup
	await press_control(kitchen_view,game.hud.get_node("LookAtBoard"))
	await press_control(kitchen_view,board.get_node("BoardStock"))
	var button := game._pantry_grid.get_node("Pantry_tomato") as Button
	button.get_parent().get_parent().ensure_control_visible(button)
	await pause(.15)
	await press_control(kitchen_view,button)
	await pause(.6)
	if not require(board.visible and board.faces.size()==1,"tomato ready"):return
	var tomato_body: RigidBody2D = board.faces.values()[0].body
	var centre: Vector2 = board.project(tomato_body.position)
	var original := tomato_body.mass
	var jar := FoodSurface.Sprites.food("tomato").get_image()
	var pale := 0
	for y in jar.get_height():
		for x in jar.get_width():
			var px := jar.get_pixel(x,y)
			if px.a>.25 and px.b>.63 and px.g>.68 and px.r>.77: pale+=1
	report["pale"] = pale
	check(pale < 50,"tomato rim is clear of the opaque matte")
	await capture_pan("tomato")
	var rest: Vector2 = board.REST
	for direction in [Vector2.RIGHT,Vector2.DOWN,Vector2(.8,.01),Vector2(-.9,.2)]:
		check(absf(angle_difference(board.cut_angle(direction),board.cut_angle(-direction)))<.001,"reversed motion keeps knife stable")
	await pointer(kitchen_view,centre-Vector2(0,204),"down")
	await pointer(kitchen_view,centre,"up")
	check(board.faces.size()==1,"incomplete bare swipe is safe")
	await pointer(kitchen_view,rest,"down")
	await pointer(kitchen_view,rest,"up")
	await pointer(kitchen_view,centre,"move")
	await pause(.42)
	var pose:Transform2D = board._knife_pose()
	var edge:Vector2 = pose*board.EDGE_CENTRE
	check((pose*board.EDGE_TIP).x < (pose*board.EDGE_HEEL).x and (pose*Vector2(118,42)).y<edge.y-20,"blade facing down with handle right")
	check(edge.distance_to(centre)<8,"real edge meets press point")
	await capture_pan("knife")
	await right_click(centre)
	await pause(.22)
	check(not board._armed and board.faces.size()==1,"put away without cutting")
	await pointer(kitchen_view,rest,"down")
	if not english:
		await pointer(kitchen_view,rest,"up")
		await pointer(kitchen_view,centre,"move")
		await pointer(kitchen_view,centre,"down")
	await pointer(kitchen_view,centre,"up")
	await pause(.51)
	if not require(board.faces.size()==2,"press or fast handle drag gives one slice"):return
	await capture_pan("sliced")
	var mass_sum := 0.0
	for face in board.faces.values():
		check(not face.art.has_method("_build_cut_edges"),"no painted seam")
		mass_sum += face.body.mass
	check(absf(mass_sum-original)<.001,"two parts preserve original weight")
	var faces: Array = board.faces.values()
	check(Geometry2D.intersect_polygons(faces[0].outline,faces[1].outline).is_empty(),"halves separate without a false seam")
	var face: Dictionary = board.faces.values()[0]
	centre = board.project(face.body.position)
	if variant_id>=2:
		await pointer(kitchen_view,centre,"down")
		await pointer(kitchen_view,centre,"up")
		await pause(.48)
		check(board.faces.size()==3,"tap the same fruit to cut again")
		var pieces: Array = board.faces.values()
		var visible_parts := true
		var weight := 0.0
		for i in pieces.size():
			weight += pieces[i].body.mass
			for j in i:
				if not Geometry2D.intersect_polygons(pieces[i].outline,pieces[j].outline).is_empty():
					visible_parts = false
		check(visible_parts,"all three cut outlines are disjoint")
		check(absf(weight-original)<.001,"second cut preserves mass")
		await capture_pan("tap-again")
		return
	await pointer(kitchen_view,centre-Vector2(0,205),"down")
	for y in range(-180,205,34):
		await pointer(kitchen_view,centre+Vector2(0,y),"move")
	await pointer(kitchen_view,centre+Vector2(0,206),"up")
	await pause(.45)
	check(board.faces.size()==3,"one more slow cut through a slice")
	await capture_pan("recut")

func spice() -> void:
	var id := "cumin" if variant_id < 2 else "curry"
	await press_control(kitchen_view,game._season_button)
	var slot := game._pantry_grid.get_node_or_null("Pantry_"+id) as Button
	if not require(is_instance_valid(slot),"spice on rack"):return
	slot.get_parent().get_parent().ensure_control_visible(slot)
	await pause(.3)
	var miniature := slot.get_node("FoodArt") as Node2D
	var shelf := FoodSurface.Sprites.support_rect(id).size * miniature.scale
	check(shelf.y >= 70 and shelf.y <= 82,"clear of printed label")
	await capture_pan("rack")
	await press_control(kitchen_view,slot)
	var spice_body: RigidBody2D = w._held
	if not require(is_instance_valid(spice_body) and spice_body.get_meta("id")==id,"take same jar"):return
	var amount := float(spice_body.get_meta("remaining_ml"))
	var location: Vector2 = w.get_global_transform_with_canvas()*pan.point(Vector2(810,575))
	await pointer(kitchen_view,location,"move")
	await pause(.55)
	var paint: Node2D = spice_body.get_node("FoodArt")
	var held := FoodSurface.Sprites.support_rect(id).size * paint.scale
	report["sizes"] = [str(shelf),str(held)]
	check(held.y >= 80 and is_equal_approx(paint.scale.x,paint.scale.y),"large undistorted held jar")
	check(is_equal_approx(amount,spice_body.get_meta("remaining_ml")),"no accidental pour")
	await capture_pan("held")
	await pointer(kitchen_view,location,"down")
	await pause(.38)
	await capture_pan("pour")
	await pointer(kitchen_view,location,"up")
	var left := float(spice_body.get_meta("remaining_ml"))
	await pause(.6)
	check(left<amount and is_equal_approx(left,spice_body.get_meta("remaining_ml")),"release stops seasoning")
	await press_control(kitchen_view,game._clear_action)
	if not require(not is_instance_valid(w._held) and game._stock[id],"return jar"):return
	await press_control(kitchen_view,game._season_button)
	slot = game._pantry_grid.get_node("Pantry_"+id)
	slot.get_parent().get_parent().ensure_control_visible(slot)
	await pause(.18)
	await press_control(kitchen_view,slot)
	if not require(w._held == spice_body and is_equal_approx(spice_body.get_meta("remaining_ml"),left),"same jar with remaining seasoning"):return
	w.drop_held(false,false)
	await pause(.4)
	if not require(w.spawn_ingredient(game._definition("carrot")),"provide a plate ingredient"):return
	w.drop_into_pan()
	await pause(1.4)
	game._show_plating()
	await pause(.48)
	await press_control(kitchen_view,game.modal_body.find_child("PlateAll",true,false))
	if not await hit_action(kitchen_view,"盘面调味"):return
	var plate = game._plating_canvas
	if not require(plate.sauce_id==id,"same jar on plate"):return
	var at:Vector2 = plate.get_global_transform_with_canvas()*plate.center()
	await pointer(kitchen_view,at,"down")
	await pause(.19)
	var sprite:Sprite2D = plate.get_node_or_null("PouringBottle")
	check(is_instance_valid(sprite) and sprite.visible and sprite.texture.get_height()*sprite.scale.y>=150,"larger plating preview")
	await capture_pan("season-plate")
	await pointer(kitchen_view,at,"up")
	await pause(.3)
	check(not sprite.visible and spice_body.get_meta("remaining_ml")<left,"plating release stops dispensing")

func three_guests() -> void:
	var model = game.session
	game.shift_completed.connect(func(saved):settlements.append(saved.duplicate(true)))
	var guided := variant_id < 2
	var stress := variant_id in [0,1]
	if guided:
		await press_control(kitchen_view,room.window_note)
		await press_control(kitchen_view,game.modal_body.find_child("FirstWarmOrder",true,false))
	else:
		await press_control(kitchen_view,room.open_service)
	if not require(model.guest_goal==3 and model.unhurried_order(),"accept a three guest shift"):return
	if variant_id==4:
		for profile in model._queue:profile["patience"] = 83
	var patience := float(model.customer_wait)
	model.tick(900.0)
	await pause(.2)
	check(model.phase=="service" and model.served==0 and model.missed==0 and is_equal_approx(model.customer_wait,patience),"first order untimed")
	for index in 3:
		if not require(not model.current_customer.is_empty(),"guest ready "+str(index)):return
		if index==1 and stress:
			# Run past the old whole-shift budget and exhaust the queue.
			for iteration in 14:
				model.tick(300.0)
				check(model.current_customer.is_empty() and model.served==1,"timeout is not a sale")
				model.tick(2.1)
			await pause(.2)
			if not require(model.phase=="service" and model.elapsed>model.duration and not model.current_customer.is_empty(),"replacement after old deadline"):return
			game._show_pause()
			var paused := float(model.customer_wait)
			await pause(.55)
			check(is_equal_approx(paused,model.customer_wait),"pause preserves patience")
			game._close_modal()
			await pause(1.2)
			check(model.customer_wait<paused,"current guest resumes")
		if variant_id==4 and index>0:
			check(model.current_customer.patience==83 and model.customer_wait<=83,"guest's individual wait")
		var caption := str(game.clock_label.text)
		report.waits.append(caption)
		check(caption.contains("%d/3"%(index+1)) and not caption.contains(":"),"guest count replaces wall clock")
		if index==0: check(caption.contains("No rush" if english else "不限时"),"patient first guest")
		else: check(caption.contains(str(ceili(model.customer_wait))),"live patience")
		await capture_pan("guest-"+str(index+1))
		if index==1:
			await press_control(kitchen_view,game.hud.get_node("LookAtBoard"))
			var paper: Control = game.layer.get_node("ShiftNote")
			check(game.board_closeup.visible and paper.is_visible_in_tree() and paper.get_index()>game.board_closeup.get_index(),"guest above board")
			await capture_pan("wait-board")
			await press_control(kitchen_view,game.board_closeup.get_node("SwapView"))
			check(game.pan_closeup.visible and paper.is_visible_in_tree() and paper.get_index()>game.pan_closeup.get_index(),"guest above pan")
			await capture_pan("wait-pan")
			await escape()
			await pause(.3)
			check(not game.pan_closeup.visible and not game.modal.visible,"return from cooking view")
		if not require(w.spawn_ingredient(game._definition(["carrot","mushroom","tomato"][index])),"prepare test order"):return
		w.drop_into_pan()
		await pause(1.25)
		if not require(model.dish.size()==1,"one physical food"):return
		game._show_plating()
		await pause(.42)
		await press_control(kitchen_view,game.modal_body.find_child("PlateAll",true,false))
		game._serve(null,true)
		await pause(.38)
		if not require(game._modal_kind=="dish_showcase" and model.served==index+1 and settlements.is_empty(),"show dish before settling"):return
		if not await hit_action(kitchen_view,"看看客人的反馈  ▶"):return
		await pause(.68)
		check(game._modal_kind=="feedback" and settlements.is_empty(),"complete guest feedback")
		if index==0 and guided:
			var dialogue := game.modal.get_node("GuestConversation") as Control
			for attempt in 5:
				var next := dialogue.get_node_or_null("Choice_next") as Button
				if is_instance_valid(next):
					await press_control(kitchen_view,next)
					break
				var advance := dialogue.get_node_or_null("AdvanceDialogue") as Button
				if not require(is_instance_valid(advance),"advance guest"):return
				await press_control(kitchen_view,advance)
		else:
			if index==2:await capture_pan("last-feedback")
			if not await hit_action(kitchen_view,"收班" if index==2 else "继续招待下一位"):return
		await pause(2.4)
	check(settlements.size()==1 and game._modal_kind=="result","one settlement after all feedback")
	model.tick(30.0)
	model._arrive()
	check(model.phase=="closed" and model.served==3 and model.current_customer.is_empty(),"no fourth guest")
	if not settlements.is_empty():
		check(settlements[0].meals.size()==3 and settlements[0].missed==(14 if stress else 0),"three real meals, departures apart")
	await capture_pan("settled")

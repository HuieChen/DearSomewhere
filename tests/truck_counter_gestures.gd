extends "res://tests/authored_shop_and_kitchen_input.gd"

func move_hand(from: Vector2, to: Vector2, seconds: float) -> void:
	var start := Time.get_ticks_msec()
	while true:
		var t := clampf((Time.get_ticks_msec() - start) / (seconds * 1000), 0, 1)
		var local := from.lerp(to, smoothstep(0, 1, t))
		var point: Vector2 = get_viewport().get_final_transform() * host.modal.container.get_global_transform_with_canvas() * host.modal.viewport.get_final_transform() * local
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(motion)
		await get_tree().process_frame
		if t >= 1: return

func run() -> void:
	var root := get_tree().root
	while get_tree().current_scene == null: await get_tree().process_frame
	host = get_tree().current_scene
	host.allow_display_changes = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(OS.get_environment("TRUCK_TEST_WIDTH")), roundi(int(OS.get_environment("TRUCK_TEST_WIDTH")) * 9.0 / 16.0))
	root.grab_focus()
	host.preferences.values.language = lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.day = 2
	host.campaign.journey.state.intro_seen = true
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await wait_s(.6)
	await place_at_door("food_truck", 780)
	if not await accept_invitation("food_truck"):
		finish()
		return
	await key_enter_shop()
	await wait_s(.65)
	var game = host.modal.kitchen
	var world = game.world
	var room = game.truck_room
	check(world.controls_enabled and not game.modal.visible, "counter is ready before service")
	for id: String in room.buttons:
		var slot: Control = room.buttons[id]
		if id == "potato" or id == "sock":
			check(slot.accessibility_name == game.ingredient_label(id), "label uses the selected language "+id)
		var opened_fridge: bool = room.fridge.is_ancestor_of(slot)
		var door: Control = room.fridge_entry if opened_fridge else room.cupboard_entry
		if opened_fridge or slot.position.y < 495:
			await click(door, Vector2(.53,.49) if opened_fridge else Vector2(.55,.24))
		var uv := exposed(slot,room)
		check(uv.is_finite(),"paint is reachable "+id)
		if not uv.is_finite():
			if room.station != "room": await click(room.back)
			continue
		if id=="carrot": await snap("carrot-in-fridge")
		var start: Vector2 = slot.get_global_transform_with_canvas() * (slot.size * uv)
		var board: Vector2 = world._stations.chop.get_center()
		await hover_at(slot,uv)
		await world_button(start,true)
		await move_hand(start, start.lerp(board,.22),.24)
		var body: RigidBody2D = world._held
		check(is_instance_valid(body) and body.get_meta("id","") == id and room.station == "room" and world._dragging,"one held gesture leaves storage with "+id)
		if not is_instance_valid(body) or body.get_meta("id","") != id:
			await world_button(board,false)
			if room.station != "room": await click(room.back)
			continue
		check(not game._stock.get(id,true),"taking clears exactly one slot "+id)
		if id=="carrot": await snap("carrot-leaves-fridge")
		await move_hand(start.lerp(board,.22),board,.64)
		await wait_s(.35)
		await world_button(board,false)
		await wait_s(.55)
		if id == "confetti":
			check(world._held == null and world._foods.get_children().any(func(part): return part.get_meta("id","") == "confetti"), "released ribbon can separate into pieces")
		else:
			check(is_instance_valid(body) and world._held == null and world._foods.is_ancestor_of(body), "same object stays on the counter "+id)
		if id == "sock" and is_instance_valid(body):
			check(body.position.distance_to(board) < 48 and body.get_meta("on_board", false), "sock clears the sink lip and lands where released")
		if id=="carrot": await snap("carrot-on-board")
		if is_instance_valid(body): game._return_to_storage(body,true)
	await check_release(game)
	check_recipes(game)
	await check_water(game)
	finish()

func check_release(game) -> void:
	var room = game.truck_room
	var world = game.world
	for quick in [false, true]:
		await click(room.fridge_entry, Vector2(.54, .49))
		var stock: Control = room.buttons["potato"]
		var uv := exposed(stock, room)
		var start := stock.get_global_transform_with_canvas() * (stock.size * uv)
		await hover_at(stock, uv)
		await world_button(start, true)
		var rest := Vector2(660, 493)
		await move_hand(start, rest, .8)
		await wait_s(.45)
		var body: RigidBody2D = world._held
		if not is_instance_valid(body):
			check(false, "potato is held during release test")
			return
		var point := rest
		if quick:
			# Move the mouse at a steady speed until release, with no end-of-drag ease.
			for i in range(1, 13):
				point = rest + Vector2(2 * i, -9 * i)
				var motion := InputEventMouseMotion.new()
				motion.position = get_viewport().get_final_transform() * host.modal.container.get_global_transform_with_canvas() * host.modal.viewport.get_final_transform() * point
				motion.global_position = motion.position
				motion.button_mask = MOUSE_BUTTON_MASK_LEFT
				Input.parse_input_event(motion)
				await get_tree().physics_frame
		else:
			point = Vector2(675, 395)
			await move_hand(rest, point, .85)
			await wait_s(.45)
		var pos := body.position
		await world_button(point, false)
		await get_tree().physics_frame
		var v := body.linear_velocity
		check(world._held == null and not body.freeze, "release frees the same rigid body")
		check(v.y < -100.0 if quick else v.y > -50.0, "upward wrist motion and gentle placement have different release velocity")
		var min_y := body.position.y
		for _step in range(Engine.physics_ticks_per_second * 2):
			await get_tree().physics_frame
			min_y = minf(min_y, body.position.y)
		check(min_y < pos.y - 8 if quick else min_y >= pos.y - 5, "only the upward release rises before falling")
		check(body.position.y > min_y + 8, "gravity takes over after release")
		game._return_to_storage(body, true)
		await wait_s(.35)

func check_recipes(game) -> void:
	var ingredients := [{"id":"egg","thermal":{"cooked":1.0,"egg_opened":true}},{"id":"tomato","heat":8.0},{"id":"salt"}]
	var dish := {"ingredients":ingredients,"presentation":{"vessel":"plate"}, "water_ml":450}
	check(game._prepared_name(dish) == ("Tomato and eggs" if lang == "en" else "番茄炒蛋"),"seasoned egg cooked on the plate")
	dish.presentation = {"vessel":"bowl","broth_ml":100}
	check(game._prepared_name(dish) == ("Tomato and egg soup" if lang == "en" else "番茄鸡蛋汤"),"only served broth changes the recipe")
	ingredients[0].thermal.egg_opened = false
	check(game._prepared_name(dish).is_empty(),"a closed shell does not count as a cooked egg")
	ingredients[0].thermal.egg_opened = true
	ingredients[0].thermal.cooked = 0.2
	check(game._prepared_name(dish).is_empty(),"a raw egg cannot complete the dish")
	dish.ingredients = [{"id":"tofu","heat":8},{"id":"mushroom","heat":8}]
	check(game._prepared_name(dish) == ("Mushroom and tofu soup" if lang == "en" else "鲜菇豆腐汤"),"tofu and mushrooms in broth")
	dish.ingredients = [{"id":"carrot","heat":8},{"id":"potato","heat":8}]
	check(game._prepared_name(dish) == ("Carrot and potato soup" if lang == "en" else "胡萝卜土豆汤"),"potato and carrot in broth")
	dish.burnt = true
	check(game._prepared_name(dish).is_empty(),"scorched food retains its factual description")
	dish.burnt = false
	dish.ingredients.append({"id":"sock","heat":8})
	check(game._prepared_name(dish).is_empty(),"an extra object cannot complete the recipe")

func check_water(game) -> void:
	var world = game.world
	var surface = world.pan.pan_surface
	var source: Control = game.truck_room.buttons["carrot"]
	await click(game.truck_room.fridge_entry,Vector2(.53,.49))
	await click(source,exposed(source,game.truck_room))
	var body: RigidBody2D = world._held
	check(is_instance_valid(body) and body.get_meta("id","") == "carrot","take carrot to the wet pan")
	if not is_instance_valid(body): return
	world.pan.water_ml = 420.0
	var amount: float = world.pan.water_ml
	var runoff_before: float = world.pan.overflow_water_ml + world.pan.rim_water_ml
	check(surface.rings.is_empty(),"holding food outside the pan leaves the water still")
	var point: Vector2 = world.pan.point(Vector2(806,493))
	await world_button(point,true)
	await world_button(point,false)
	var until := Time.get_ticks_msec()+4600
	while surface.rings.is_empty() and Time.get_ticks_msec()<until:
		await get_tree().physics_frame
	check(not surface.rings.is_empty(),"falling ingredient visibly displaces the water")
	if not surface.rings.is_empty():
		await wait_s(.08)
		await snap("carrot-meets-water")
	var escaped: float = world.pan.overflow_water_ml + world.pan.rim_water_ml - runoff_before
	check(absf(world.pan.water_ml + escaped - amount) < 1.0, "the ripple conserves water across the pan, rim and runoff")
	if escaped < 0.01:
		check(absf(world.pan.water_ml - amount) < 1.0, "without a spill the water stays in the pan")
	await wait_s(.7)
	check(surface.rings.is_empty(),"water settles after contact")

func finish() -> void:
	print("COUNTER GESTURES ", checks, " ", fails)
	var output := FileAccess.open(out+"result.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"checks":checks,"failures":fails}))
	output.close()
	get_tree().quit(0 if fails.is_empty() else 1)

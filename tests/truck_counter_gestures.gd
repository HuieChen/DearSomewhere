extends "res://tests/authored_shop_and_kitchen_input.gd"

func move_hand(from: Vector2, to: Vector2, seconds: float) -> void:
	var start := Time.get_ticks_msec()
	while true:
		var t := clampf((Time.get_ticks_msec() - start) / (seconds * 1000), 0, 1)
		var local := from.lerp(to, smoothstep(0, 1, t))
		var point: Vector2 = get_viewport().get_final_transform() * host.modal.container.get_global_transform_with_canvas() * local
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
	for id: String in ["carrot", "sock", "mustard"]:
		var slot: Control = room.buttons[id]
		var opened_fridge: bool = room.fridge.is_ancestor_of(slot)
		var door: Control = room.fridge_entry if opened_fridge else room.cupboard_entry
		await click(door, Vector2(.53,.49) if opened_fridge else Vector2(.55,.24))
		var uv := exposed(slot,room)
		check(uv.is_finite(),"paint is reachable "+id)
		if not uv.is_finite(): break
		if id=="carrot": await snap("carrot-in-fridge")
		var start: Vector2 = slot.get_global_transform_with_canvas() * (slot.size * uv)
		var board: Vector2 = world._stations.chop.get_center()
		await hover_at(slot,uv)
		await world_button(start,true)
		await move_hand(start, start.lerp(board,.22),.24)
		var body: RigidBody2D = world._held
		check(is_instance_valid(body) and body.get_meta("id","") == id and room.station == "room" and world._dragging,"one held gesture leaves storage with "+id)
		if not is_instance_valid(body):
			await world_button(board,false)
			if room.station != "room": await click(room.back)
			continue
		check(not game._stock.get(id,true),"taking clears exactly one slot "+id)
		if id=="carrot": await snap("carrot-leaves-fridge")
		await move_hand(start.lerp(board,.22),board,.64)
		await wait_s(.35)
		await world_button(board,false)
		await wait_s(.55)
		check(is_instance_valid(body) and world._held == null and world._foods.is_ancestor_of(body), "same object stays on the counter "+id)
		if id=="carrot": await snap("carrot-on-board")
		if is_instance_valid(body): game._return_to_storage(body,true)
	finish()

func finish() -> void:
	print("COUNTER GESTURES ", checks, " ", fails)
	var output := FileAccess.open(out+"result.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"checks":checks,"failures":fails}))
	output.close()
	get_tree().quit(0 if fails.is_empty() else 1)


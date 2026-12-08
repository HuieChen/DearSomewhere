extends SceneTree

const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
var game
var checks := 0
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: errors.append(message)

func extent(pose: Transform2D, dimensions: Vector2) -> Vector2:
	return Vector2(pose.x.length(), pose.y.length()) * dimensions

func measure(item: Node2D) -> Vector2:
	var texture := Sprites.food(str(item.definition.get("pickup_art",item.definition.id)))
	return extent(item.get_global_transform_with_canvas(), Sprites.fit(texture, Vector2.ZERO, Vector2(78,78)).size)

func check_size(item: Node2D, expected: Vector2, where: String) -> void:
	var actual := measure(item)
	expect(actual.distance_to(expected) < 0.25, "%s: %s -> %s" % [where,expected,actual])

func snapshot(label: String) -> void:
	var path := OS.get_environment("DEAR_ART_QA_DIR")
	if path.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path.path_join(label+".png"))

func check_cancelled_pickup(room: Control) -> void:
	var ribbon: TextureButton = room.buttons["confetti"]
	var point: Vector2
	for y in range(1, 10):
		for x in range(1, 10):
			var local_point := Vector2(x, y) * ribbon.size / 10.0
			if ribbon._has_point(local_point):
				point = ribbon.get_global_transform_with_canvas() * local_point
				break
		if point != Vector2.ZERO: break
	expect(point != Vector2.ZERO, "the ribbon has a painted grip")
	var press := InputEventMouseButton.new()
	press.position = point
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	expect(room.pending_slot == ribbon, "the actual press starts a potential ribbon pickup")
	var stop := InputEventMouseButton.new()
	stop.position = point
	stop.button_index = MOUSE_BUTTON_LEFT
	stop.canceled = true
	root.push_input(stop, true)
	await process_frame
	expect(room.pending_slot == null and game._stock.get("confetti", true) and not is_instance_valid(game.world._held), "a cancelled click leaves the ribbon in its tray")

func run() -> void:
	root.size=Vector2i(1024,768) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,946)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://qa/items.json","letters_path":"user://qa/letters.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	var room=game.truck_room
	var world=game.world
	world.audio.muted=true
	await check_cancelled_pickup(room)
	for id: String in room.buttons:
		room.reveal()
		var slot=room.buttons[id]
		room.zoom("fridge" if room.fridge.is_ancestor_of(slot) else "shelf")
		var deadline := Time.get_ticks_msec() + 2000
		while room.moving and Time.get_ticks_msec() < deadline: await process_frame
		expect(not room.moving, id + " storage finishes opening")
		var expected:=extent(slot.moving_art.get_global_transform_with_canvas(),slot.moving_art.size)
		if id=="carrot": await snapshot("carrot-before")
		slot.pressed.emit()
		var body=world._held
		if not is_instance_valid(body):
			expect(false,id+" could not be taken")
			continue
		expect(Sprites.food(str(body.get_meta("definition").get("pickup_art",id)))==slot.art,id+" keeps the same painting")
		expect(not slot.moving_art.visible,id+" leaves no duplicate stock artwork")
		expect(slot.visible and slot.focus_mode==Control.FOCUS_ALL,id+" keeps the return target available")
		check_size(world._held_proxy,expected,id+" pickup")
		await create_timer(.12).timeout
		check_size(world._held_proxy,expected,id+" midway")
		await create_timer(.30).timeout
		check_size(world._held_proxy,expected,id+" in hand")
		if id=="carrot": await snapshot("carrot-held")
		body.position=Vector2(1225,710)
		world.drop_held(false,false)
		var art=body.get_node("FoodArt")
		check_size(art,expected,id+" on counter")
		world._pickup(body)
		check_size(world._held_proxy,expected,id+" picked up again")
		expect(game._return_to_storage(body,true),id+" return")
		expect(slot.moving_art.visible,id+" restored artwork after return")
	game._show_pantry()
	var thumb=game._pantry_grid.get_node("Pantry_carrot/FoodArt")
	var inventory_size:=measure(thumb)
	thumb.get_parent().pressed.emit()
	check_size(world._held_proxy,inventory_size,"inventory drawing picked up")
	expect(game._return_to_storage(world._held,true),"inventory return")
	game.queue_free()
	await process_frame
	for issue in errors: push_error(issue)
	print("PICKUP_SIZE checks=%d failures=%d" % [checks,errors.size()])
	quit(1 if not errors.is_empty() else 0)

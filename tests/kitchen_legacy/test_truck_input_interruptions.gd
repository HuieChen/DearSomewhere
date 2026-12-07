extends SceneTree
## Consecutive press/release positions can differ without an intervening motion event.
var game
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)

func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	root.push_input(event)

func run() -> void:
	root.size = Vector2i(1600, 946)
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	var locale := OS.get_environment("TRUCK_TEST_LANG")
	game.configure({"food_truck":true, "locale":locale, "repository_path":"user://truck_interruptions/book.json", "letters_path":"user://truck_interruptions/letters.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	var room = game.truck_room
	var world = game.world
	world.audio.muted = true
	var cup := preload("res://modules/restaurant/assets/truck_art.gd").texture("cup").get_image()
	var factor := 112.0 / cup.get_width()
	var cup_origin := Vector2(543,649 - cup.get_height() * factor)
	var tool = world._spatula
	var art: Rect2 = tool.art_rect()
	for fraction: float in [.78, .88, .98]:
		var point: Vector2 = tool.to_global(art.position + art.size * Vector2(fraction,.5))
		var pixel := Vector2i((point - cup_origin) / factor)
		check(Rect2i(Vector2i.ZERO,cup.get_size()).has_point(pixel) and cup.get_pixelv(pixel).a > .5, "docked spatula shaft stays behind the painted cup")
	var heat_controls := game.hud.get_node("StoveHeatControls") as Control
	check(heat_controls.position.y >= 800, "the fire choices clear the pan and cutting board")
	room.prep("knife")
	game._show_pause()
	var at: float = game.session.elapsed
	await create_timer(.6).timeout
	check(game._modal_kind == "pause" and not world.controls_enabled and not world._knife_held, "changing stations cannot put a knife in the hand behind Pause")
	check(is_equal_approx(at,game.session.elapsed), "a station fade cannot restart the paused clock")
	game._close_modal()
	check(world.controls_enabled and not room.visible, "resume reaches the counter")
	world.put_knife_back()
	await physics_frame

	mouse(Vector2(210,630), true)
	mouse(Vector2(210,682), false)
	check(world.pan.faucet_amount > .80 and not world.pan.faucet_dragging, "a quick downward turn opens the faucet at the release position")
	if world.pan.faucet_amount < .80: world.pan.faucet_amount = .84
	mouse(Vector2(210,630), true)
	mouse(Vector2(210,567), false)
	check(is_zero_approx(world.pan.faucet_amount), "a quick upward turn closes the faucet")
	world.pan.faucet_amount = 0

	var plate = world.plate
	var start: Vector2 = plate.center
	var destination := Vector2(1170,605)
	mouse(start, true)
	mouse(destination, false)
	check(plate.center.distance_to(destination) < 2 and not game.modal.visible, "a quick plate drag moves the plate and does not open the editor")
	if game.modal.visible: game._close_modal()
	plate.move_to(destination)
	mouse(Vector2(1450,562), true)
	mouse(Vector2(1450,562), false)
	check(not game.modal.visible, "the empty counter above the old plate cannot open plating")
	if game.modal.visible: game._close_modal()
	var knife = world._knife_visual
	var grip: Vector2 = knife.to_global(knife.GRIP + Vector2(6,0))
	mouse(grip,true)
	check(world._knife_held, "painted handle takes the knife")
	var local_grip: Vector2 = knife.to_local(grip)
	world._rotate_knife_by(PI/2)
	check(grip.distance_to(knife.to_global(local_grip)) < .1, "turning the blade keeps the same point on the handle under the mouse")
	mouse(grip,false)

	var cloth = world.cloth
	world.pan.residue.components["tomato"] = {"mass_kg":.004, "color":"b45138", "title":"Tomato", "tags":[]}
	var end: Vector2 = world.pan.point(Vector2(875,576))
	var cloth_start: Vector2 = cloth.position
	mouse(cloth_start,true)
	mouse(end,false)
	check(cloth.position.distance_to(end) < 1 and cloth.absorbed_kg > 0 and not cloth.active, "the last wipe gathers residue and leaves the cloth where released")

	var wall := Vector2(200,300)
	var move := InputEventMouseMotion.new()
	move.position = root.get_final_transform() * wall
	move.global_position = move.position
	root.push_input(move)
	await process_frame
	mouse(wall,true)
	mouse(wall,false)
	check(not game.modal.visible, "the empty window cannot open the old pantry")
	if game.modal.visible: game._close_modal()

	game._take_ingredient(game._definition("egg"))
	var egg: RigidBody2D = world._held
	var mass := egg.mass
	game._pantry_search = " EgG "
	game._show_pantry()
	check(game._pantry_grid.has_node("Pantry_egg"), "capitalisation and spare spaces still find the egg")
	game._pantry_search = ""
	game._refresh_pantry()
	at = game.session.elapsed
	await create_timer(.35).timeout
	check(game.session.elapsed > at+.2 and not world.controls_enabled, "looking through other supplies keeps time while the hand is off the counter")
	var slot: Button = game._pantry_grid.get_node("Pantry_egg")
	var return_text := "Return to storage" if locale == "en" else "放回原位"
	check(not slot.disabled and return_text in slot.text and return_text in slot.tooltip_text, "an egg in the hand has a return action rather than a second unit of stock")
	check((game._pantry_grid.get_node("Pantry_tomato") as Button).disabled, "stock cannot be taken into an occupied hand")
	slot.pressed.emit()
	check(game._stock.get("egg",false) and game._stock_bodies.get("egg") == egg, "return keeps the same original egg")
	game._take_ingredient(game._definition("egg"))
	check(world._held == egg and not egg.freeze, "taking the returned egg restores its moving body")
	world._update_held_motion(.01,Vector2(-600,1300))
	check(Rect2(0,0,1600,780).has_point(world.held_grip.target), "a captured pointer outside the window cannot pull the egg below the floor")
	var rim: Vector2 = world.pan.point(Vector2(809,546))
	world._tap_egg(rim)
	game._show_pause()
	await create_timer(.92).timeout
	check(world._held == egg and world._egg_shells.get_child_count() == 0 and is_equal_approx(egg.mass,mass), "a paused rim strike does not open the egg")
	game._close_modal()
	await create_timer(.30).timeout
	check(world._egg_shells.get_child_count() == 2 and egg.get_meta("egg_cracking",false), "resuming the rim strike pours exactly one egg")
	if world._egg_shells.get_child_count() == 2:
		var shell: RigidBody2D = world._egg_shells.get_child(0)
		game._show_pause()
		var pose := shell.transform
		await create_timer(.85).timeout
		check(shell.transform.is_equal_approx(pose) and egg.get_meta("egg_cracking",false), "shell flight and the stream both freeze mid-pour")
		game._close_modal()
	await create_timer(.95).timeout
	check(egg.get_meta("enrolled",false) and not egg.freeze and world._egg_shells.get_child_count() == 2, "the same egg finishes pouring after resume")
	game._take_ingredient(game._definition("mustard"))
	var bottle = world._held
	if is_instance_valid(bottle):
		var kitchen_point := Vector2(1210,425)
		world.start_storage_lift({"transform":Transform2D(0,kitchen_point),"shelf_texture":preload("res://modules/restaurant/assets/truck_art.gd").texture("mustard")})
		check(bottle.global_position.distance_to(kitchen_point) < 1 and bottle.linear_velocity.is_zero_approx(), "shelf pixels and the physical bottle leave the same point")
		var aim:Vector2 = world._squeeze_region().get_center()
		world._update_held_motion(.016,aim)
		check(world.pan.local_point(world.held_grip.target).y <= 471 and not world._squeezing, "aiming a bottle clears the pan rim before a squeeze")
	else:
		check(false,"mustard available for the physical shelf and pan check")
	world.discard_held()
	tool.dock()
	tool.take(tool.to_global(Vector2(-24,0)))
	var pan_origin: Vector2 = world.pan.rigid.position
	tool.rigid.position = world.pan.point(Vector2(943,530))
	tool.grip.target = world.to_global(tool.CUP_MOUTH.get_center())
	tool.release_tool(true)
	check(tool.storing and not tool.releasing, "a fast release into the cup starts lifting the utensil clear of the rim")
	for tick in 3 * Engine.physics_ticks_per_second: await physics_frame
	check(tool.docked and world.pan.rigid.position.distance_to(pan_origin)<8, "the full spatula seats in the cup without dragging the pan")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: truck interruptions, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)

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
	var tool = world._spatula
	var seated_grip: Vector2 = tool.to_global(tool.art_rect().position + tool.art_rect().size * Vector2(.90,.5))
	check(tool.cup_mouth().has_point(seated_grip), "docked handle rests inside the original painted cup")
	var knob: Control = game.hud.get_node("StoveKnob")
	check(not game.hud.has_node("StoveHeatControls") and knob.get_global_rect().get_center().distance_to(world.plate.center) > 100, "the physical stove dial has its own hit area")
	room.prep("knife")
	game._show_pause()
	var at: float = game.session.elapsed
	await create_timer(.6).timeout
	check(game._modal_kind == "pause" and not world.controls_enabled and not world._knife_held, "changing stations cannot put a knife in the hand behind Pause")
	check(is_equal_approx(at,game.session.elapsed), "a station fade cannot restart the paused clock")
	game._close_modal()
	check(world.controls_enabled and room.visible and room.station == "room", "resume reaches the counter")
	world.put_knife_back()
	await physics_frame

	var tap := Vector2(417,730)
	mouse(tap, true)
	mouse(tap, false)
	check(world.pan.faucet_on and not world.pan.faucet_dragging, "clicking the painted tap opens the water")
	mouse(tap, true)
	mouse(tap, false)
	check(not world.pan.faucet_on, "clicking the same tap closes the water")
	mouse(tap, true)
	mouse(tap + Vector2(140, 0), false)
	check(not world.pan.faucet_on, "releasing away from the handle does not count as a tap")

	mouse(Vector2(417,730), true)
	mouse(Vector2(417,792), false)
	check(world.pan.faucet_amount > .80 and not world.pan.faucet_dragging, "a quick downward turn opens the faucet at the release position")
	var dishcloth = world.cloth
	var dry_spot: Vector2 = dishcloth.position
	var nozzle: Vector2 = world.pan.faucet_art.outlet()
	mouse(dry_spot, true)
	var rinse := InputEventMouseMotion.new()
	rinse.position = root.get_final_transform() * (nozzle + Vector2(0, 22))
	rinse.global_position = rinse.position
	rinse.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(rinse)
	await create_timer(.2).timeout
	check(dishcloth.active and dishcloth.wetness > .04, "the cloth actually gets wet under the painted spout")
	mouse(dry_spot, false)
	check(not world.pan.faucet_art.can_rinse(Vector2(160, 690), Vector2(28, 16)), "a sponge away from the painted sink cannot rinse")
	if world.pan.faucet_amount < .80: world.pan.faucet_amount = .84
	mouse(Vector2(417,730), true)
	mouse(Vector2(417,668), false)
	check(is_zero_approx(world.pan.faucet_amount), "a quick upward turn closes the faucet")
	world.pan.faucet_amount = 0

	var plate = world.plate
	var start: Vector2 = plate.center
	var destination := Vector2(1170,605)
	mouse(start, true)
	mouse(destination, false)
	check(plate.center.distance_to(destination) < 2 and not game.modal.visible, "a quick plate drag moves the plate and does not open the editor")
	if game.modal.visible: game._close_modal()
	game._take_ingredient(game._definition("carrot"))
	var moving_food: RigidBody2D = world._held
	# Give this synthetic pickup an exposed press point. With no source event
	# the window cursor can seed the carrot underneath the working stove knob.
	world.begin_food_drag(Vector2(625, 430), true)
	var target := Vector2(766, 571)
	mouse(target, false)
	check(world._pending_drop, "releasing far from the food leaves a committed placement")
	var committed_target: Vector2 = world.held_grip.target
	mouse(Vector2(680, 510), true)
	mouse(Vector2(680, 510), false)
	check(world._held == moving_food and world._pending_drop and world.held_grip.target == committed_target,
		"clicking elsewhere on the counter keeps the original destination")
	mouse(game._clear_action.get_global_rect().get_center(), true)
	mouse(game._clear_action.get_global_rect().get_center(), false)
	check(world._held == moving_food and world._pending_drop and world.held_grip.target == committed_target,
		"the cleanup button cannot discard food still travelling to its drop point")
	game._show_pause()
	check(moving_food.freeze and world._pending_drop, "Pause suspends the committed placement")
	game._close_modal()
	check(not moving_food.freeze and world._pending_drop and world.held_grip.target == committed_target,
		"resuming keeps the original placement and restores the moving food")
	mouse(moving_food.position, true)
	check(world._dragging and not world._pending_drop, "clicking the moving food itself can take it back")
	world.discard_held()

	plate.move_to(destination)
	mouse(start, true)
	mouse(start, false)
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

	var wall := Vector2(700,325)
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
		world.start_storage_lift({"align_grip":true,"transform":Transform2D(0,kitchen_point),"shelf_texture":preload("res://modules/restaurant/assets/truck_art.gd").texture("mustard")})
		check(bottle.global_position.distance_to(kitchen_point) < 1 and bottle.linear_velocity.is_zero_approx(), "shelf pixels and the physical bottle leave the same point")
		var aim:Vector2 = world._squeeze_region().get_center()
		world._update_held_motion(.016,aim)
		check(world.pan.local_point(world.held_grip.target).y <= 471 and not world._squeezing, "aiming a bottle clears the pan rim before a squeeze")
	else:
		check(false,"mustard available for the physical shelf and pan check")
	var clear_at: Vector2 = game._clear_action.get_global_rect().get_center()
	world.audio.muted = false
	if is_instance_valid(bottle):
		bottle.set_meta("remaining_ml", 67.5)
		mouse(clear_at, true)
		mouse(clear_at, false)
		check(game._stock_bodies.get("mustard") == bottle and world._held == null, "the paper tab puts a partly used bottle back instead of destroying it")
		game._take_ingredient(game._definition("mustard"))
		check(world._held == bottle and is_equal_approx(bottle.get_meta("remaining_ml"), 67.5), "the retrieved bottle has the same remaining amount")
		if is_instance_valid(world._held):
			world._held.position = Vector2(840, 400)
			world.drop_held(false, false)
	game._take_ingredient(game._definition("onion"))
	var serving: RigidBody2D = world._held
	if is_instance_valid(serving):
		serving.set_meta("cut", true)
		world.begin_food_drag(serving.position)
		mouse(clear_at, false)
		check(serving.is_queued_for_deletion() and not game._stock.get("onion", true), "discarding a prepared portion does not replenish the ingredient")
		check(world.audio._last_effect.has("drop"), "discard plays a drop sound")
		check(not egg.is_queued_for_deletion() and world._held == null and not world._pending_drop, "discarding one portion leaves the rest of the meal intact")
	else: check(false, "an onion is available for a discard")
	await process_frame
	mouse(clear_at, true)
	await create_timer(.90).timeout
	game._truck_cleanup.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	mouse(clear_at, false)
	check(is_instance_valid(egg) and not egg.is_queued_for_deletion() and not game.session.dish.is_empty(), "losing focus before release keeps a meal even after a long hold")
	world.pan.faucet_on = true
	game._change_heat("low")
	var wipe_time := Time.get_ticks_msec()
	mouse(clear_at, true)
	await create_timer(.90).timeout
	mouse(clear_at, false)
	await process_frame
	check(not is_instance_valid(egg) and game.session.dish.is_empty() and world._foods.get_child_count() == 0, "deliberate clear removes prepared food and resets the dish")
	check(not world.pan.faucet_on and not game.session.heating, "the cleared worktop does not start flooding again")
	check(int(world.audio._last_effect.get("wipe", -1)) >= wipe_time, "only a committed clear plays the wipe")
	world.audio.muted = true
	check(game._stock_bodies.get("mustard") == bottle and is_instance_valid(bottle) and is_equal_approx(bottle.get_meta("remaining_ml"), 67.5), "clearing the whole counter puts the bottle away without refilling it")
	check(not game._stock.get("egg", true) and not game._stock.get("onion", true), "an opened egg and discarded food stay consumed")
	tool.dock()
	tool.take(tool.to_global(Vector2(-24,0)))
	var pan_origin: Vector2 = world.pan.rigid.position
	tool.rigid.position = world.pan.point(Vector2(943,530))
	tool.grip.target = world.to_global(tool.cup_mouth().get_center())
	tool.release_tool(true)
	check(tool.storing and not tool.releasing, "a fast release into the cup starts lifting the utensil clear of the rim")
	for tick in 3 * Engine.physics_ticks_per_second: await physics_frame
	check(tool.docked and world.pan.rigid.position.distance_to(pan_origin)<8, "the full spatula seats in the cup without dragging the pan")
	var handle: Vector2 = world.pan.point(Vector2(1010, 580))
	mouse(handle, true)
	mouse(handle + Vector2(-260, 0), false)
	check(world.pan.placing, "a quick pan slide retains its landing destination")
	var pan_target: Vector2 = world.pan.grip.target
	game._show_pause()
	check(world.pan.placing and world.pan.grip.target == pan_target, "Pause preserves an already released pan")
	game._close_modal()
	check(world.pan.placing and world.pan.grip.target == pan_target, "the pan resumes travelling to the same place")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: truck interruptions, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)

extends SceneTree
## Shop browsing, suspension, heat and water share one shift timeline.
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)

func run() -> void:
	var game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true, "shift_seconds":240, "repository_path":"user://test_clock/book.json"})
	root.add_child(game)
	await process_frame
	var world = game.world
	world.audio.muted = true
	check(game.truck_room.visible and not game.modal.visible and world.controls_enabled and game.session.phase == "prep" and is_zero_approx(game.session.elapsed), "the counter is playable before the guest clock starts")
	game._start_shift()
	var room = game.truck_room
	check(room.visible and world.controls_enabled and world.simulation_running, "the same counter stays playable during service")
	room.activate("counter")
	world.pan.faucet_on = true
	world.pan.water_ml = 180.0
	game.session.water_ml = world.pan.water_ml
	await physics_frame
	game.session.set_heating(true)
	var at: float = game.session.elapsed
	var water: float = world.pan.water_input_ml
	var heat: float = world.reactions.pan_c
	room.reveal()
	room.zoom("fridge")
	await create_timer(.95).timeout
	check(game.session.elapsed > at+.65, "service clock advances while selecting from the fridge")
	check(world.pan.water_input_ml > water+90, "water continues to run while fetching food")
	check(world.reactions.pan_c > heat, "hob continues heating while fetching food")
	game._show_pause()
	at = game.session.elapsed
	water = world.pan.water_input_ml
	heat = world.reactions.pan_c
	await create_timer(.45).timeout
	check(is_equal_approx(game.session.elapsed,at), "pause suspends the shift clock")
	check(is_equal_approx(world.pan.water_input_ml,water), "pause suspends the inlet")
	check(is_equal_approx(world.reactions.pan_c,heat), "pause suspends heat")
	game._close_modal()
	await create_timer(.38).timeout
	check(game.session.elapsed > at+.26 and game.session.elapsed < at+.65, "resume consumes only newly elapsed time")
	check(world.pan.water_input_ml > water+30, "resume reopens the same running inlet")
	world.pan.faucet_on = false
	var pan = world.pan
	var x: float = pan.faucet_art.outlet().x
	var geometry = preload("res://modules/restaurant/world/pan_geometry.gd")
	pan.angle = .20
	pan.move_to(Vector2(x-geometry.CENTER.x+14,148))
	var impact: Vector2 = pan.tap_impact()
	check(impact.is_finite() and is_equal_approx(impact.x,x) and pan.under_tap(),"a decentered and gently tilted skillet catches the stream at the spout")
	world.lid.covered = true
	check(not pan.under_tap() and pan.tap_impact().is_finite(),"covered pan deflects the visible stream")
	world.lid.covered = false
	pan.angle = 1.0
	pan.move_to(pan.offset)
	check(not pan.under_tap(),"edge-on pan does not catch a bowlful of water")
	pan.angle = 0.0
	pan.move_to(pan.home_offset())
	check(not pan.under_tap(),"stream misses a pan back on the stove")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: stocking, pause, heat and water, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)

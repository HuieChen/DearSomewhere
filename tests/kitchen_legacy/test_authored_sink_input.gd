extends SceneTree
var game
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform()*point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	root.push_input(event)
func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text)
func run() -> void:
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://authored_sink/book.json"})
	root.add_child(game)
	await process_frame
	game._close_modal()
	var world = game.world
	world.set_controls_enabled(true)
	# Both painted knobs must stay reachable; the old cloth position covered both.
	for point: Vector2 in [Vector2(418,730),Vector2(455,730)]:
		mouse(point,true)
		check(world.pan.faucet_dragging and not world.cloth.active and not world.sponge.active,"painted faucet knob takes the actual input at "+str(point))
		mouse(point+Vector2(0,52),false)
		check(world.pan.faucet_amount>.8 and not world.pan.faucet_dragging,"release turns the real knob, not a nearby tool")
		mouse(point,true)
		mouse(point-Vector2(0,62),false)
		check(world.pan.faucet_amount<.001,"the same painted knob closes the tap")
	world.pan.runoff.clear()
	world.pan.faucet_on = true
	world.pan.advance_water(.1)
	check(world.pan.runoff.flights.size()>0 and world.pan.runoff.flights[0].p.is_equal_approx(world.pan.faucet_art.outlet()),"free tap water starts at the visible spout")
	world.pan.runoff.advance(.4)
	check(world.sink_water_ml>0.0,"the actual authored sink receives that water")
	var rinse: Vector2 = world.pan.faucet_art.outlet()+Vector2(0,28)
	world.cloth.position = rinse
	world.cloth.absorbed_kg = .003
	world.cloth.active = false
	world.cloth._process(.2)
	check(world.cloth.wetness>0.0 and world.cloth.absorbed_kg<.003,"cloth left under running water gets wet and rinses")
	world.sponge.position = rinse
	world.sponge.absorbed_spill_ml = 4.0
	world.sponge.absorbed_spill_kg = .004
	world.sponge.active = false
	var before: float = world.pan.residue.waste_kg+world.sponge.absorbed_spill_kg
	world.sponge._physics_process(.2)
	check(world.sponge.absorbed_spill_ml<4.0 and is_equal_approx(before,world.pan.residue.waste_kg+world.sponge.absorbed_spill_kg),"released sponge rinses its real dirt into waste")
	world.pan.faucet_on = false
	var after: float = world.sponge.absorbed_spill_kg
	world.sponge._physics_process(.5)
	check(is_equal_approx(after,world.sponge.absorbed_spill_kg),"turning the tap off stops automatic rinsing")
	game.world.audio.stop_all()
	game.queue_free()
	await process_frame
	await create_timer(.15).timeout
	for failure in failures: push_error(failure)
	print("%s: authored sink input, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)

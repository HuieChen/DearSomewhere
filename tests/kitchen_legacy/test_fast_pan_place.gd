extends SceneTree
var game
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event)
func run() -> void:
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://fast_pan/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	game.truck_room.hide()
	game.world.set_controls_enabled(true)
	var pan = game.world.pan
	pan.move_to(pan.home_offset())
	for i in 12: await physics_frame
	var handle: Vector2 = pan.point(Vector2(1000,580))
	mouse(handle,true)
	check(pan.active,"actual painted handle is reachable with engine input")
	# Native fast strokes can deliver press/release without an intervening tick.
	var sink: Vector2 = pan.PIVOT+pan.sink_offset()
	var target: Vector2 = handle + Vector2(sink.x-pan.rigid.position.x,0)
	mouse(target,false)
	check(not pan.active,"release ends the hand's grasp")
	var immediate: Vector2 = pan.rigid.position
	check(immediate.x>650,"release never teleports the massive pan")
	for i in 3*Engine.physics_ticks_per_second: await physics_frame
	check(absf(pan.rigid.position.x-sink.x)<22.0,"fast horizontal placement follows the released destination to the actual sink")
	check(absf(pan.angle)<0.2,"released pan settles upright")
	print("PAN_SINK_POSE ",JSON.stringify({"body":str(pan.rigid.position),"offset":str(pan.offset),"angle":pan.angle,"target":str(pan.grip.target),"placing":pan.placing,"outlet":str(pan.faucet_art.outlet()),"surface":pan.faucet_art.sink_surface_y(),"impact":str(pan.tap_impact())}))
	check(pan.under_tap(),"the physical pan can actually settle below the authored low tap")
	pan.faucet_on = true
	await create_timer(.35).timeout
	check(pan.water_ml>5.0 and pan.tap_aeration>0.0,"released pan receives real running water in the authored basin")
	pan.faucet_on = false
	var recovery := InputEventKey.new()
	recovery.keycode = KEY_R
	recovery.physical_keycode = KEY_PAUSE
	recovery.pressed = true
	root.push_input(recovery)
	check(pan.recovering,"native logical R with a generic scan code starts return-to-stove")
	pan.suspend()
	check(not pan.recovering or pan.grip.enabled,"focus suspension never strands a return action with a released grip")
	for i in 4*Engine.physics_ticks_per_second: await physics_frame
	check(pan.rigid.position.distance_to(pan.PIVOT+pan.home_offset())<20.0,"return finishes after a focus interruption without teleporting")
	for i in Engine.physics_ticks_per_second:await physics_frame
	var source: Vector2 = pan.point(Vector2(1000,580))
	mouse(source,true)
	# Reproduce the real native release: down into the lower basin as well as
	# left, rather than the earlier test's perfectly horizontal quick stroke.
	var destination: Vector2 = source+pan.PIVOT+pan.sink_offset()-pan.rigid.position
	mouse(destination,false)
	check(pan.placing,"native downward sink release retains a physical placement action")
	var first:Vector2=pan.rigid.position
	check(first.distance_to(pan.PIVOT+pan.home_offset())<30,"a correct sink target still never teleports the pan on release")
	for i in 3*Engine.physics_ticks_per_second:await physics_frame
	check(pan.rigid.position.distance_to(pan.PIVOT+pan.sink_offset())<22.0 and pan.under_tap(),"native downward release settles on the actual basin floor beneath the spout")
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: fast pan place, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message)

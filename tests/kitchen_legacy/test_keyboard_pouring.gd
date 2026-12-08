extends SceneTree
var game
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func key(code: Key, down := true, echo := false, physical := true, scan_override: Key = KEY_NONE) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = scan_override if scan_override != KEY_NONE else (code if physical else KEY_NONE)
	event.pressed = down
	event.echo = echo
	root.push_input(event)
func run() -> void:
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://key_pour/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	game.truck_room.hide()
	game.world.set_controls_enabled(true)
	var world = game.world
	world.pan.move_to(world.pan.home_offset())
	world.spawn_ingredient(game._definition("oil"))
	var bottle: RigidBody2D = world._held
	var aim: Vector2 = world.pan.point(Vector2(810,500))
	bottle.position = aim
	world.held_grip.begin(bottle,world.to_global(aim))
	var move := InputEventMouseMotion.new()
	move.position = root.get_final_transform()*aim
	move.global_position = move.position
	root.push_input(move)
	for i in 12: await physics_frame
	var before := float(bottle.get_meta("remaining_ml"))
	var modified := InputEventKey.new()
	modified.keycode = KEY_P
	modified.physical_keycode = KEY_PAUSE
	modified.ctrl_pressed = true
	modified.pressed = true
	root.push_input(modified)
	check(not world._squeezing and not game.modal.visible,"Ctrl+P neither pours nor activates the unrelated poster shortcut")
	print("KEY_POUR_AIM ",JSON.stringify({"controls":world.controls_enabled,"held":world.get_held_name(),"nozzle":str(world._nozzle_world_position()),"region":str(world._squeeze_region()),"pointer":str(world.hand_pointer())}))
	# Accessibility/native key injection may supply a logical code only.
	key(KEY_P,true,false,false)
	check(world._squeezing,"P starts the actual continuous pouring mechanism")
	check(not game.modal.visible,"pouring P never opens the unrelated poster editor")
	key(KEY_P,false)
	key(KEY_P,true,true)
	check(world._squeezing,"key release and auto-repeat do not toggle the pour twice")
	await create_timer(0.8).timeout
	check(float(bottle.get_meta("remaining_ml"))<before,"keyboard pouring consumes real bottle contents")
	key(KEY_P)
	check(not world._squeezing,"a second P stops pouring")
	var after := float(bottle.get_meta("remaining_ml"))
	await create_timer(0.4).timeout
	check(is_equal_approx(after,float(bottle.get_meta("remaining_ml"))),"stopping leaves bottle quantity stable")
	# This is the actual logical/scan-code pair observed in the native session.
	key(KEY_P,true,false,true,KEY_PAUSE)
	check(world._squeezing and not game.modal.visible,"native logical P with a generic scan code pours without opening a poster")
	key(KEY_ESCAPE,true,false,true,KEY_PAUSE)
	check(not world._squeezing and not game.modal.visible,"native logical Escape cancels the pour before a modal can open")
	key(KEY_P)
	key(KEY_ESCAPE)
	check(not world._squeezing and not game.modal.visible,"Esc cancels pouring before opening a pause page")
	key(KEY_P)
	game._show_pause()
	check(not world._squeezing,"opening a modal cancels continuous pouring")
	game._close_modal()
	await create_timer(0.3).timeout
	check(not world._squeezing,"resuming does not silently restart an old pour")
	bottle.set_meta("remaining_ml",0.0)
	key(KEY_P)
	check(not world._squeezing,"an empty bottle never enters an active pouring state")
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: keyboard pouring, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message)

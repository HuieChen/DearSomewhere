extends SceneTree
var game
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text)
func run() -> void:
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://oil_splatter/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	game.truck_room.hide()
	var world = game.world
	world.set_controls_enabled(true)
	world.pan.move_to(world.pan.HOME)
	world.spawn_ingredient(game._definition("oil"))
	var oil: RigidBody2D = world._dispense_seasoning(20.0)
	world.discard_held()
	oil.position = world.pan.point(Vector2(800,580))
	oil.freeze = true
	world.spawn_ingredient(game._definition("tomato"))
	var tomato: RigidBody2D = world._held
	world._held = null
	tomato.freeze = true
	tomato.position = world.pan.point(Vector2(820,580))
	var thermal: Dictionary = world.reactions.ensure_state(tomato)
	check(world.material_play.food_contact(tomato)==0.0,"cold oil does not produce imaginary flying grease")
	world.reactions.pan_c = 170.0
	world.pan.water_ml = 200.0
	check(world.material_play.food_contact(tomato)==0.0,"a water-filled pan does not act like an exposed oil bath")
	world.pan.water_ml = 0.0
	var moisture := float(thermal.water_kg)
	thermal.water_kg = 0.0
	check(world.material_play.food_contact(tomato)==0.0,"dry food does not trigger a moisture burst")
	thermal.water_kg = moisture
	var before := oil.mass
	var before_volume := float(oil.get_meta("liquid_state").volume_ml)
	tomato.impact(90.0)
	var spill: RigidBody2D
	for body in world._foods.get_children():
		if body.get_meta("overflow",false): spill = body
	check(is_instance_valid(spill),"actual food impact leaves a real wipeable oil pool")
	if is_instance_valid(spill):
		var spilled := float(spill.get_meta("volume_ml"))
		check(spilled>0.0 and spilled<=0.7,"each contact sheds a small bounded amount")
		check(absf(before-oil.mass-spill.mass)<0.00000001,"oil mass is transferred, never created")
		check(is_equal_approx(before_volume,float(oil.get_meta("liquid_state").volume_ml)+spilled),"pan and worktop retain the same total oil volume")
		check(world.material_play.splatter>0.0,"the material burst follows the same real transfer")
		check(world.material_play.food_contact(tomato)==0.0,"resting and repeated contact callbacks cannot immediately repeat a burst")
		var pool_position := spill.position
		var cleaned: Dictionary = world.absorb_spill_segment(pool_position-Vector2(30,0),pool_position+Vector2(30,0),150.0)
		check(is_equal_approx(float(cleaned.ml),spilled) and spill.is_queued_for_deletion(),"the same physical oil stain can be wiped away")
		check(absf(before-oil.mass-float(cleaned.kg))<0.00000001,"cleaning accounts for the transferred grease mass")
	world.material_play.reset_effects()
	check(world.material_play.hot_oil==0.0 and world.material_play.splatter==0.0,"reset leaves no stale hot-oil feedback")
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: hot oil splatter, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit.call_deferred(0 if failures.is_empty() else 1)

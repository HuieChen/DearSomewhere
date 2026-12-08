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
	game.configure({"food_truck":true,"repository_path":"user://coloured_runoff/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	var world = game.world
	world.set_controls_enabled(false)
	var pan = world.pan
	var model = pan.runoff
	var red := Color("bd7646",0.75)
	model.emit_water(80.0,Vector2(800,650),Vector2.ZERO,red)
	check(model.flights[0].tint.is_equal_approx(red),"falling soup retains its source tint")
	model.advance(0.65)
	var paint := Color(0,0,0,0)
	var surface := 0.0
	for i in model.cells.size():
		paint += model.cell_paint[i]
		surface += model.cells[i]
		if model.cells[i]>0.1: check(model.cell_colour(i).is_equal_approx(red),"spreading film stays the same broth, not blue water")
	check(absf(surface-80.0)<0.00001,"optical transport does not create or remove liquid")
	check(absf(paint.r-red.r*80.0)<0.0002 and absf(paint.g-red.g*80.0)<0.0002,"neighbour flow transports finite colour with its liquid")
	var clear: Color = model.CLEAR
	model.emit_water(80.0,Vector2(800,650))
	model.advance(0.65)
	paint = model.optical_inventory()
	var expected: Color = red*80.0+clear*80.0
	check(absf(paint.r-expected.r)<0.0005 and absf(paint.a-expected.a)<0.0005,"fresh water dilutes rather than overwrites coloured counter spills")
	var before: Dictionary = model.inventory()
	var wiped: float = model.wipe(Vector2(800,736),15.0)
	var after: Dictionary = model.inventory()
	check(wiped>0.0 and is_equal_approx(before.surface_ml,after.surface_ml+wiped),"wiping removes the same finite coloured film")
	check(absf(model.optical_inventory().r-expected.r)<0.0005,"cleaned and drained colour remains accounted for outside the visible film")
	model.clear()
	check(model.cell_paint[0].a==0.0 and model.floor_paint[0].a==0.0,"clearing leaves no hidden colour for later clean water")
	pan.move_to(pan.HOME)
	pan.water_ml = 400.0
	pan.medium.pigments = {"tomato":60.0}
	var broth: Color = pan.medium.appearance(pan.water_ml)
	pan.angle = PI*0.4
	pan.advance_water(1.0/120.0)
	check(not model.flights.is_empty(),"a real tilted pan produces a finite runoff parcel")
	if not model.flights.is_empty():
		check(model.flights[0].tint.is_equal_approx(broth),"actual pan discharge samples the same broth used in serving")
	model.clear()
	model._receive_sink(200.0,red)
	check(model.sink_colour().is_equal_approx(red),"sink water receives the actual poured broth tint")
	model._receive_sink(200.0,clear)
	check(model.sink_colour().is_equal_approx((red+clear)*0.5),"clean water dilutes soup already in the sink")
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: coloured runoff, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)

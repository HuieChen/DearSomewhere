extends SceneTree
const Medium = preload("res://modules/restaurant/domain/broth_appearance.gd")
var checks := 0
var failures: Array[String] = []
var game

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var clear = Medium.new()
	var water: Color = clear.appearance(500.0)
	var tomato = Medium.new()
	var source := {"one:tomato": {"id": "tomato", "units": 100.0, "exposed": true}}
	tomato.advance_sources(source, 500.0, 96.0, 12.0)
	var red: Color = tomato.appearance(500.0)
	expect(red.r > water.r and red.g < water.g and red.a > water.a, "hot cut tomato changes clear water to warm broth")
	var cold = Medium.new()
	cold.advance_sources(source, 500.0, 22.0, 12.0)
	expect(float(cold.pigments.tomato) < float(tomato.pigments.tomato), "heat accelerates extraction without an instant colour switch")
	var whole = Medium.new()
	whole.advance_sources({"one:tomato": {"id": "tomato", "units": 100.0, "exposed": false}}, 500.0, 96.0, 12.0)
	expect(float(whole.pigments.tomato) < float(tomato.pigments.tomato), "cut surfaces release colour faster than whole food")
	var salt = Medium.new()
	salt.advance_sources({"salt": {"id": "salt", "units": 100.0}}, 500.0, 96.0, 20.0)
	expect(salt.appearance(500.0).is_equal_approx(water), "salt does not dye soup white")
	var carrot = Medium.new()
	carrot.advance_sources({"a": {"id": "carrot", "units": 100.0, "exposed": true}}, 500.0, 96.0, 12.0)
	expect(not carrot.appearance(500.0).is_equal_approx(red), "carrot and tomato keep different broth colours")
	var soy = Medium.new()
	soy.advance_sources({"a": {"id": "soy_sauce", "units": 80.0}}, 500.0, 22.0, 2.0)
	expect(soy.appearance(500.0).get_luminance() < red.get_luminance(), "soy darkens broth instead of sharing vegetable tint")
	var diluted: Color = tomato.appearance(1000.0)
	expect(diluted.a < red.a, "adding clear water dilutes existing colour")
	var concentrated: Color = tomato.appearance(250.0)
	expect(concentrated.a > red.a, "evaporation concentrates colour")
	var before := float(tomato.pigments.tomato)
	var portion: Dictionary = tomato.take_fraction(0.25)
	expect(is_equal_approx(float(portion.pigments.tomato), before * 0.25), "serving transfers only the proportional optical trace")
	expect(is_equal_approx(float(tomato.pigments.tomato) + float(portion.pigments.tomato), before), "serving conserves optical traces")
	expect(Medium.colour(portion, 125.0).is_equal_approx(tomato.appearance(375.0)), "bowl and remaining pan retain the same concentration")
	tomato.merge(portion)
	expect(is_equal_approx(float(tomato.pigments.tomato), before), "returning soup restores its actual colour")
	var sum := 0.0
	for i in 500:
		tomato.advance_sources(source, 500.0, 100.0, 1.0)
		sum += float(tomato.take_fraction(1.0).pigments.get("tomato", 0.0))
	expect(sum <= 100.00001, "drain/refill cannot extract an unlimited amount from one batch")
	expect(float(tomato.extracted["one:tomato"]) <= 100.00001, "fragment reuse shares one finite extraction budget")
	var untouched := clear.appearance(500.0)
	clear.advance_sources(source, 500.0, 100.0, 0.0)
	expect(clear.appearance(500.0).is_equal_approx(untouched), "paused time does not change soup")
	expect(not Medium.valid_portion({"pigments": {"tomato": -1.0}}), "reject negative imported tint")
	expect(not Medium.valid_portion({"pigments": {"salt": 2.0}}), "reject unsupported imported pigment")
	expect(not Medium.valid_portion({"pigments": {"tomato": NAN}}), "reject non-finite imported tint")
	expect(Medium.valid_portion(JSON.parse_string(JSON.stringify(portion))), "broth colour survives JSON round trip")
	var ingredients: Array = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/ingredients.json"))
	for ingredient: Dictionary in ingredients:
		if "vegetable" in ingredient.get("tags", []):
			expect(not Medium.profile(str(ingredient.id)).is_empty(), "actual vegetable has a calibrated broth profile: " + str(ingredient.id))
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck": true, "repository_path": "user://medium/book.json", "letters_path": "user://medium/letters.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	await process_frame
	game.world.set_controls_enabled(false)
	var pan = game.world.pan
	var all_pigments := {}
	for id: String in Medium.PALETTE: all_pigments[id] = 0.1
	var record := {"ingredients":[{"id":"tomato"}],"presentation":{"broth_ml":100.0,"broth_appearance":{"pigments":all_pigments}}}
	var validated: Dictionary = game.repository._validate_dish(record,false)
	expect(validated.ok and validated.dish.presentation.broth_appearance.pigments.size() == all_pigments.size(), "recipe round trip retains every supported pigment, not just the first forty")
	record.presentation.broth_appearance.pigments["tomato"] = -0.5
	expect(not game.repository._validate_dish(record,false).ok, "import rejects invalid broth state before rendering or overwriting a recipe")
	pan.water_ml = 500.0
	pan.medium.merge(portion)
	game._show_plating()
	game._set_serving_vessel("bowl")
	var initial: Color = pan.medium.appearance(pan.water_ml)
	var moved: float = game._transfer_broth_to_bowl(100.0)
	expect(is_equal_approx(moved, 100.0) and is_equal_approx(pan.water_ml, 400.0), "actual serving removes 100 ml from pan")
	var served: Color = Medium.colour(game.session.presentation.get("broth_appearance", {}), 100.0)
	expect(served.is_equal_approx(initial), "actual plating uses the pan's broth colour")
	expect(is_equal_approx(game._return_broth_to_pan(), 100.0) and pan.medium.appearance(500.0).is_equal_approx(initial), "actual return restores water and colour together")
	var empty: float = game._return_broth_to_pan()
	expect(is_zero_approx(empty), "repeat return cannot create soup")
	game._close_modal()
	game.world.clear_workspace()
	expect(pan.medium.pigments.is_empty() and is_zero_approx(pan.tap_aeration), "workspace reset leaves no stale soup or tap bubbles")
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: pan medium, %d checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	# Let this coroutine's local RefCounted media owners leave scope before
	# the engine audits shutdown resources.
	quit.call_deferred(0 if failures.is_empty() else 1)

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)

extends SceneTree
const Sauce = preload("res://modules/restaurant/domain/sauce_state.gd")
var game
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func run() -> void:
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://material_feedback/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	game.truck_room.hide()
	game.world.set_controls_enabled(true)
	await process_frame
	var world = game.world
	var audio = world.audio
	expect(audio.chop_profile(game._definition("potato")) == "chop_root", "raw root has firm cutting contact")
	expect(audio.chop_profile(game._definition("potato"), {"softness":0.8}) == "chop_juicy", "soft cooked root changes cutting sound")
	expect(audio.chop_profile(game._definition("tomato")) == "chop_juicy", "juicy tomato differs from raw root")
	world.spawn_ingredient(game._definition("noodles"))
	var food: RigidBody2D = world._held
	world._held = null
	food.position = world.pan.point(Vector2(810,575))
	food.set_meta("enrolled",true)
	food.set_meta("softness",0.0)
	expect(audio.food_stir_profile(food) == "stir_dry", "dry noodles retain dry stirring contact")
	food.set_meta("softness",0.8)
	expect(audio.food_stir_profile(food) == "stir_pasta", "hydrated noodles change to soft pasta contact")
	world.pan.water_ml = 400.0
	expect(audio.food_stir_profile(food) == "stir_water", "immersed stirring uses water contact")
	food.position = world.get_station_position("chop")
	expect(audio.food_stir_profile(food) == "stir_pasta", "water elsewhere does not change board contact")
	food.position = world.pan.point(Vector2(810,575))
	audio.stop_all()
	audio._last_effect.clear()
	food.impact_speed = 80.0
	audio.play_food_drop(food)
	expect(audio.effects.wet_drop.playing and not audio.effects.hot_drop.playing, "cold water splashes without frying")
	world.pan.water_ml = 0.0
	world.reactions.pan_c = 150.0
	world.pan.offset.x -= 100.0
	food.position = world.pan.point(Vector2(810,575))
	var state: Dictionary = world.reactions.ensure_state(food)
	state.water_kg = 0.02
	audio.stop_all()
	audio._last_effect.clear()
	audio.play_food_drop(food)
	expect(audio.effects.hot_drop.playing, "hot metal responds after moving off burner")
	world.clear_workspace()
	await process_frame
	world.pan.offset = world.pan.HOME
	world.spawn_ingredient(game._definition("oil"))
	var oil: RigidBody2D = world._dispense_seasoning(10.0)
	world.discard_held()
	oil.position = world.pan.point(Vector2(810,575))
	oil.impact_speed = 65.0
	audio.stop_all()
	audio._last_effect.clear()
	audio.play_food_drop(oil)
	expect(audio.effects.oil_contact.playing and not audio.effects.hot_drop.playing, "pure oil has contact without imaginary moisture sizzling")
	expect(audio.effects.oil_contact.stream.get_length() <= 0.321, "oil contact cannot stack a second full pour")
	var clip: PackedByteArray = audio.effects.oil_contact.stream.data
	print("OIL_CONTACT_PCM ", JSON.stringify({"format":audio.effects.oil_contact.stream.format,"stereo":audio.effects.oil_contact.stream.stereo,"rate":audio.effects.oil_contact.stream.mix_rate,"length":audio.effects.oil_contact.stream.get_length(),"bytes":clip.size(),"head":clip.decode_s16(0),"tail":clip.decode_s16(clip.size()-2)}))
	expect(clip.decode_s16(0) == 0 and clip.decode_s16(clip.size()-2) == 0, "short contact has click-free PCM endpoints")
	audio.muted = true
	expect(not audio.effects.oil_contact.playing and audio.active_loop_count() == 0, "mute stops contacts and all beds")
	audio.muted = false
	world.clear_workspace()
	await process_frame
	var definition: Dictionary = game._definition("oil").duplicate()
	var spill: RigidBody2D = world._add_overflow(definition, Sauce.make_batch(definition,25.0,"spill",1.0), Vector2(1100,730))
	spill.freeze = true
	var before_mass := spill.mass
	var before_ml := float(spill.get_meta("volume_ml"))
	var still: Dictionary = world.absorb_spill_segment(spill.position,spill.position,150.0)
	expect(is_zero_approx(float(still.ml)), "stationary sponge cannot erase oil")
	var outside: Dictionary = world.absorb_spill_segment(Vector2(20,600),Vector2(100,600),150.0)
	expect(is_zero_approx(float(outside.ml)), "empty counter wipe does not remove distant grease")
	var partial: Dictionary = world.absorb_spill_segment(Vector2(1080,730),Vector2(1120,730),3.0)
	expect(float(partial.ml)>0.0 and float(partial.ml)<=3.0 and not spill.is_queued_for_deletion(), "one stroke partially absorbs an oil pool")
	expect(is_equal_approx(before_ml,float(spill.get_meta("volume_ml"))+float(partial.ml)), "cleaning conserves volume")
	expect(is_equal_approx(before_mass,spill.mass+float(partial.kg)), "cleaning conserves mass")
	var limited: Dictionary = world.absorb_spill_segment(Vector2(1080,730),Vector2(1120,730),150.0,0.28,0.0005)
	expect(float(limited.kg)<=0.00050001, "dense sauce respects cloth mass capacity")
	var sponge = world.sponge
	sponge.position = Vector2(1070,730)
	sponge.grab_offset = Vector2.ZERO
	sponge._move_over_surface(Vector2(1130,730))
	expect(sponge.absorbed_spill_ml>0.0 and sponge.absorbed_spill_kg>0.0, "actual sponge stores removed oil")
	var retained: float = sponge.absorbed_spill_ml
	sponge._move_over_surface(sponge.position)
	expect(is_equal_approx(retained,sponge.absorbed_spill_ml), "stationary tool does not continue cleaning")
	sponge.absorbed_ml = sponge.CAPACITY_ML-sponge.absorbed_spill_ml
	var left := float(spill.get_meta("volume_ml"))
	sponge._move_over_surface(Vector2(1070,730))
	expect(is_equal_approx(left,float(spill.get_meta("volume_ml"))), "full sponge leaves remaining oil")
	sponge.absorbed_ml = 0.0
	sponge.active = true
	sponge.position = world.pan.faucet_art.outlet()+Vector2(0,28)
	world.pan.faucet_on = true
	var total: float = sponge.absorbed_spill_kg+world.pan.residue.waste_kg
	sponge._physics_process(0.2)
	expect(sponge.absorbed_spill_ml<retained and is_equal_approx(sponge.absorbed_spill_kg+world.pan.residue.waste_kg,total), "rinsing transfers stored grease to waste")
	sponge.release_tool()
	world.pan.faucet_on = false
	world.set_controls_enabled(false)
	world.pan.move_to(world.pan.sink_offset())
	world.pan.angle = 0.0
	world.pan.water_ml = 500.0
	world.pan.water_heat = 22.0
	world.pan.faucet_on = true
	expect(world.pan.under_tap(), "pan geometry actually receives faucet stream")
	world.pan.advance_water(0.1)
	expect(world.pan.water_ml>500.0 and world.pan.tap_aeration>0.0, "cold running water immediately entrains bubbles")
	expect(is_zero_approx(world.reactions.water_activity()), "tap bubbles never mark cold water as boiling")
	world.pan.faucet_on = false
	var air: float = world.pan.tap_aeration
	world.pan.advance_water(0.5)
	expect(world.pan.tap_aeration<air, "entrained air subsides after tap stops")
	await preload("res://tests/kitchen_legacy/kitchen_test_teardown.gd").close(game,self)
	for failure in failures: push_error(failure)
	print("%s: material feedback, %d checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)
func expect(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message)

extends Node
## CC0 field recordings only. Material routing is a documented acoustic approximation.

const Cutting = preload("res://modules/restaurant/domain/cutting_material.gd")
var last_cut_profile: Dictionary = {}

const LOOPS := {"runoff": -17.0, "flame": -23.0, "sizzle": -7.0, "sauce": -7.0, "boil": -7.0, "water": -9.0, "squeeze": -6.0, "pour": -7.0, "powder": -6.0}
const EFFECT_BANKS := {"ignite": "ignite", "tap": "tap", "bell": "bell", "pan": "pan", "chop": "chop", "chop_soft": "chop_soft", "chop_hard": "chop_hard", "stir": "stir_wood", "stir_wet": "stir_wet", "stir_meat": "stir_wet", "stir_dry": "stir_dry", "stir_hard": "pan", "stir_water": "stir_water", "stir_sauce": "stir_sauce", "stir_pasta": "stir_pasta", "stir_wood": "stir_wood", "stir_metal": "stir_metal", "drop": "drop", "drop_dry": "drop_dry", "drop_water": "stir_water", "drain": "drain", "pour": "drain", "wipe": "wipe", "paper": "paper", "serve": "serve", "toss": "toss", "hot_drop": "hot_drop"}
const TRUCK_FOLEY := {
	"shelf_open": preload("res://assets/audio/foley/door_open_soft.wav"),
	"shelf_close": preload("res://assets/audio/foley/wood_piece.wav"),
	"fridge_open": preload("res://assets/audio/foley/door_open.wav"),
	"fridge_close": preload("res://assets/audio/foley/door_close_soft.wav"),
	"pan": preload("res://assets/audio/foley/tool_metal.wav"),
	"knife_lift": preload("res://assets/audio/foley/tool_metal.wav"),
	"knife_rest": preload("res://assets/audio/foley/wood_piece.wav"),
	"board_contact": preload("res://assets/audio/foley/wood_piece.wav"),
}
const TRUCK_FOLEY_LEVELS := {"shelf_open": -17.0, "shelf_close": -11.0, "fridge_open": -17.0, "fridge_close": -21.0, "pan": -10.0, "knife_lift": -21.0, "knife_rest": -17.0, "board_contact": -15.0}
const TRUCK_EFFECT_TRIM := {"drop_water": -8.0, "serve": -7.0, "bell": -3.0, "ignite": -3.0, "tap": -3.0}
# Skip the quiet lead-in so contact sounds coincide with the hands-on action.
const TRUCK_CUE_START := {
	"shelf_open": .075, "serve": .065, "chop_hard": .065, "chop_soft": .025,
	"drop": .075, "stir_wet": .155, "tap": .215, "bell": .24
}
# First component is the pour / shake, second is the impact. They use
# separate recordings; coarse powders, oil and sauces keep their own banks.
const DISPENSE_TONES := {
	"oil":Vector2(.96,.92), "sesame_oil":Vector2(1.23,1.19),
	"vinegar":Vector2(.90,1.20), "soy_sauce":Vector2(1.13,1.07),
	"salt":Vector2(1.08,1.22), "pepper":Vector2(.91,.88), "sugar":Vector2(.89,1.01),
	"cumin":Vector2(1.21,.96), "curry":Vector2(.82,.86),
	"mustard":Vector2(1.12,1.05), "chili_sauce":Vector2(1.02,1.18),
	"ketchup":Vector2(.94,.93), "mayonnaise":Vector2(.85,.79),
	"milk":Vector2(1.04,.98), "honey":Vector2(.78,.73), "yogurt":Vector2(.85,.82),
	"tea":Vector2(1.19,1.13), "perfume":Vector2(1.31,1.26),
	"toothpaste":Vector2(.72,.84), "sea_beans":Vector2(.97,.75), "star_salt":Vector2(1.29,1.25)
}
const TRUCK_LOOP_TRIM := {"water":-4.0, "sizzle":-5.0, "boil":-3.0, "runoff":-4.0, "sauce":-3.0}
# The raw gas bed is about -33 dBFS RMS before player gain. Calibrate the
# three detents against that recording, independently of food sizzle.
const BURNER_MIX := {"low":Vector2(-2.0,.92), "medium":Vector2(4.0,1.0), "high":Vector2(9.0,1.12)}
# Maximum trim in dB for the food layer alone. Keep the wood impact, the
# simmer and the user's mix steady even during a run of rapid cuts.
const CUT_OVER_STOVE_DB := {
	"chop_mushroom": 5.0, "chop_root": 2.0, "chop_crisp": 3.0,
	"chop_juicy": 4.0, "chop_leaf": 5.0, "chop_protein": 4.0, "chop_delicate": 7.0
}
# Three individual clicks in the recorded take. The first useful clicks are
# well past its silent lead-in. Cut each before the next click in the file.
const IGNITION_TAKES := {"low":Vector3(1.62,1.08,-15.0), "medium":Vector3(1.82,1.0,-12.0), "high":Vector3(2.035,.95,-10.0)}
var truck_mix := false
const OILS := ["oil", "butter", "olive_oil", "sesame_oil"]
const LID_LEVELS := {"lid_tick": -27.0, "lid_close": -20.0, "lid_pop": -13.0, "lid_land": -18.0, "lid_rebound": -23.0, "steam_release": -20.0}
var muted := false:
	set(value):
		muted = value
		if value: stop_all()
var focused := true
var ui_dispense_mode := ""
var ui_dispense_id := ""
var ui_pressure := 0.0
var loops: Dictionary = {}
var effects: Dictionary = {}
var banks: Dictionary = {}
var loop_banks: Dictionary = {}
var _last_effect: Dictionary = {}
var _last_variant: Dictionary = {}
var _samples: Dictionary = {}
var _retiring_playbacks: Array[WeakRef] = []
var _rng := RandomNumberGenerator.new()
var _ignition_tail: Tween
var _plate_tail: Tween

func _ready() -> void:
	_rng.randomize()
	banks = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/audio_bank.json"))
	# Only the selected take is needed on contact. Avoid loading every
	# possible ingredient and water sound when walking through the door.
	if not truck_mix:
		for variants in banks.values():
			for path in variants: _samples[path] = load(path)
	for bank: String in Cutting.BANKS:EFFECT_BANKS_RUNTIME[bank]=bank
	EFFECT_BANKS_RUNTIME.merge({"oil_contact": "oil_contact", "wet_drop": "stir_water"})
	for id in LOOPS:
		var player := AudioStreamPlayer.new()
		player.volume_db = LOOPS[id]
		add_child(player)
		loops[id] = player
	for id in EFFECT_BANKS_RUNTIME:
		var player := AudioStreamPlayer.new()
		player.volume_db = -19.0 if id.begins_with("stir") or id.begins_with("drop") else -14.0
		add_child(player)
		effects[id] = player
	if truck_mix:
		_prepare_landings()
		var lift_player := AudioStreamPlayer.new()
		add_child(lift_player)
		effects["stock_lift"] = lift_player
		var contact := AudioStreamPlayer.new()
		add_child(contact)
		effects["plate_contact"] = contact
		var knob := AudioStreamPlayer.new()
		add_child(knob)
		effects["stove_detent"] = knob
		for id: String in TRUCK_FOLEY:
			if not effects.has(id):
				var player := AudioStreamPlayer.new()
				add_child(player)
				effects[id] = player
	var egg_player := AudioStreamPlayer.new()
	add_child(egg_player)
	effects["egg_crack"] = egg_player
	for id in LID_LEVELS:
		var player := AudioStreamPlayer.new()
		player.volume_db = LID_LEVELS[id]
		add_child(player)
		effects[id] = player

const FRYING_OIL := "res://modules/restaurant/assets/audio/recorded/fry_oil_pan.wav"
var last_landing := ""
const LANDING_DIR := "res://modules/restaurant/assets/audio/landing/"
const PAN_CONTACTS := ["root","crisp","mushroom","leaf","juicy","protein","delicate"]
# One short, damped contact for a handful, independent of continuous cooking
# and utensil loops. All three voices inherit the kitchen's routed SFX bus.
func _prepare_landings() -> void:
	for id in ["basket_contact","pan_contact","pan_heat"]:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		effects[id] = voice
	for kind in PAN_CONTACTS + ["basket","basket_soft","heat"]:
		var path := LANDING_DIR + str(kind) + ".wav"
		var clip := AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else load(path) as AudioStreamWAV
		_samples[path] = clip

func _contact(id:String, kind:String, gain:float, pitch:float, gap:int) -> void:
	if muted or not focused or not effects.has(id):return
	var now := Time.get_ticks_msec()
	if now-int(_last_effect.get(id,-1000))<gap:return
	var voice:AudioStreamPlayer = effects[id]
	if voice.playing:return
	_last_effect[id]=now
	voice.stream=_samples[LANDING_DIR+kind+".wav"]
	voice.volume_db=gain
	voice.pitch_scale=clampf(pitch,.77,1.12)
	voice.play()

func play_basket(definition:Dictionary, placing:bool) -> void:
	if not truck_mix:return
	var profile:=Cutting.profile(definition)
	var firm:bool=profile.kind in ["root","crisp"]
	var pitch:float=profile.pitch*(.96 if placing else 1.04)
	_contact("basket_contact","basket" if firm else "basket_soft",(-17.5 if firm else -20.0) if placing else -24.0,pitch,100)


func _stream(group: String, looping: bool = false) -> AudioStreamWAV:
	if group=="pan_oil":
		if not _samples.has(FRYING_OIL):
			var clip:AudioStreamWAV = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(FRYING_OIL)) if FileAccess.file_exists(FRYING_OIL) else load(FRYING_OIL)
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
			clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
			_samples[FRYING_OIL] = clip
		return _samples[FRYING_OIL]
	var variants: Array = banks.get(group, [])
	if variants.is_empty():
		push_error("Missing recorded audio bank: " + group)
		return null
	var previous := int(_last_variant.get(group, -1))
	var index := _rng.randi_range(0, variants.size() - 1)
	if variants.size() > 1 and index == previous: index = (index + 1) % variants.size()
	_last_variant[group] = index
	var path: String = variants[index]
	if not _samples.has(path): _samples[path] = load(path)
	var sample := _samples[path] as AudioStreamWAV
	if looping:
		sample = sample.duplicate() as AudioStreamWAV
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_begin = 0
		# Imported WAVs may be QOA/ADPCM. Their byte count is not a frame count;
		# truncating to it bypassed the existing end-to-start recording crossfade.
		sample.loop_end = roundi(sample.get_length()*sample.mix_rate)
	return sample

var EFFECT_BANKS_RUNTIME: Dictionary = EFFECT_BANKS.duplicate()


func _composition_amount(state: Dictionary, ids: Array) -> float:
	var amount := 0.0
	var composition: Dictionary = state.get("composition_ml", {})
	for id in ids: amount += float(composition.get(id, 0.0))
	return amount

func cooking_profile(world: Node2D) -> String:
	return _cooking_bed(world).profile

func _cooking_bed(world: Node2D) -> Dictionary:
	# Share the visual model's thresholds. Only food actually in the pan
	# can set the recording or its level.
	if world.pan.water_ml >= 80.0:
		var boiling: float = world.reactions.water_activity()
		return {"profile":"boil" if boiling > 0.08 else "", "strength":boiling}
	var oil := 0.0
	var frying := 0.0
	var simmer := 0.0
	var wet_mass := 0.0
	var egg_mass := 0.0
	var meat_mass := 0.0
	var food_mass := 0.0
	for body in world._foods.get_children():
		if body.is_queued_for_deletion() or not body.get_meta("enrolled", false) or body.get_meta("plated", false) or body.get_meta("is_container", false): continue
		if not world.pan.contains_food(body): continue
		var reaction: Dictionary = world.reactions.activity(body)
		simmer = maxf(simmer, float(reaction.sauce))
		for state in [body.get_meta("liquid_state", {}), body.get_meta("surface_sauce", {})]:
			oil += _composition_amount(state, OILS)
		if body.has_meta("liquid_state"): continue
		var definition: Dictionary = body.get_meta("definition", {})
		var kind := stir_profile(definition)
		if kind == "hard": continue
		frying = maxf(frying, float(reaction.fry))
		food_mass += body.mass
		if definition.get("id") == "egg": egg_mass += body.mass
		elif kind == "meat": meat_mass += body.mass
		elif kind == "wet": wet_mass += body.mass
	if simmer > 0.08: return {"profile":"simmer_sauce", "strength":simmer}
	if frying < 0.08 or food_mass <= 0.001: return {"profile":"", "strength":0.0}
	if egg_mass > 0 and egg_mass >= maxf(meat_mass, wet_mass): return {"profile":"fry_egg", "strength":frying}
	if meat_mass > 0 and meat_mass >= wet_mass: return {"profile":"fry_meat", "strength":frying}
	var profile := "fry_vegetable" if wet_mass > 0 or oil >= 1.0 else ""
	return {"profile":profile, "strength":frying,"oil_ml":oil}

func _dispense_bank(mode: String, ingredient_id: String) -> String:
	if mode == "pour" and ingredient_id in OILS: return "pour_oil"
	if mode == "powder" and ingredient_id == "pepper": return "powder_pepper"
	return mode

func update_kitchen(world: Node2D) -> void:
	var audible := not muted and focused
	var bed := _cooking_bed(world) if audible and world.simulation_running else {"profile":"", "strength":0.0}
	var profile: String = bed.profile
	var dispensing := ""
	var ingredient_id := ""
	if world._squeezing and is_instance_valid(world._held) and float(world._held.get_meta("remaining_ml", 0.0)) > 0.001:
		dispensing = world.get_dispense_mode(world._held.get_meta("definition", {}))
		ingredient_id = str(world._held.get_meta("id", ""))
	var desired := {"runoff": world.pan.outflow_ml_s > 3.0 or world.pan.runoff.recent_rate > 5.0, "flame": world.cooking or world.material_play.fire > 0.01, "sizzle": profile.begins_with("fry_"), "sauce": profile == "simmer_sauce", "boil": profile == "boil", "water": world.pan.faucet_on, "squeeze": dispensing == "squeeze", "pour": dispensing == "pour", "powder": dispensing == "powder"}
	for id in loops:
		var player: AudioStreamPlayer = loops[id]
		var ui_active: bool = ui_dispense_mode == id and id in ["squeeze", "pour", "powder"]
		var active: bool = audible and ((world.simulation_running and desired[id]) or ui_active)
		if not active:
			# A short recorded tail avoids a hard cut when a pour or stir ends.
			if not audible or not world.simulation_running: player.stop()
			elif player.playing:
				player.volume_db = move_toward(player.volume_db, -60.0, world.get_process_delta_time() * 160.0)
				if player.volume_db <= -59.0: player.stop()
			continue
		var group: String = profile if id in ["sizzle", "sauce"] else ("water" if id == "runoff" else str(id))
		if truck_mix and id=="sizzle" and float(bed.get("oil_ml",0.0))>.15: group = "pan_oil"
		if id in ["squeeze", "pour", "powder"]:
			var bottle:String = ui_dispense_id if ui_active else ingredient_id
			group = _dispense_bank(id, bottle)
			if truck_mix:
				player.pitch_scale = DISPENSE_TONES.get(bottle,Vector2.ONE).x
			var pressure: float = ui_pressure if ui_active else world.squeeze_pressure
			player.volume_db = LOOPS[id] + lerpf(-9.0, 0.0, pressure)
		elif id == "runoff": player.volume_db = LOOPS[id] + linear_to_db(clampf(maxf(world.pan.outflow_ml_s,world.pan.runoff.recent_rate)/280.0,0.02,1.0))
		elif id == "water": player.volume_db = LOOPS[id] + lerpf(-8.0, 0.0, world.pan.faucet_amount)
		elif id == "flame":
			if truck_mix:
				var voice: Vector2 = BURNER_MIX.get(world.heat_level, BURNER_MIX.medium) if world.cooking else Vector2(-8.0,.85)
				var dt := world.get_process_delta_time()
				player.volume_db = move_toward(player.volume_db, voice.x + clampf(world.material_play.fire,0.0,1.0)*1.5, dt * 124.0) if player.playing else voice.x - 7.0
				player.pitch_scale = move_toward(player.pitch_scale, voice.y, dt * 1.4) if player.playing else voice.y
			else:
				var power: float = clampf(world.burner_watts()/2600.0,0.0,1.0)
				player.volume_db = LOOPS[id] + lerpf(-7.0,0.0,power) + world.material_play.fire * 5.0
		else:
			var level := float(LOOPS[id]) + lerpf(-14.0 if id == "boil" else -12.0, 0.0, bed.strength)
			if group=="pan_oil":
				level -= 1.8
				player.pitch_scale = lerpf(.92,1.04,float(bed.strength))
			elif id=="sizzle": player.pitch_scale = 1.0
			if world.lid.covered: level -= 7.0
			if truck_mix: level += float(TRUCK_LOOP_TRIM.get(id, 0.0))
			var same_bed: bool = player.playing and loop_banks.get(id, "") == group
			player.volume_db = move_toward(player.volume_db, level, world.get_process_delta_time() * 90.0) if same_bed else level
		if truck_mix and id not in ["sizzle", "sauce", "boil", "flame"]: player.volume_db += float(TRUCK_LOOP_TRIM.get(id, 0.0))
		if not player.playing or loop_banks.get(id, "") != group:
			player.stream = _stream(group, true)
			loop_banks[id] = group
			player.play()

func active_loop_count() -> int:
	var count := 0
	for player in loops.values():
		if player.playing: count += 1
	return count

func _cut_trim_db(bank: String) -> float:
	var flame: AudioStreamPlayer = loops.flame
	var mask := smoothstep(BURNER_MIX.low.x, BURNER_MIX.high.x, flame.volume_db) if flame.playing else 0.0
	for key in ["sizzle", "boil", "sauce"]:
		var bed: AudioStreamPlayer = loops[key]
		if bed.playing:
			var full := float(LOOPS[key]) + float(TRUCK_LOOP_TRIM[key])
			mask = maxf(mask, smoothstep(full - 12.0, full, bed.volume_db))
	return mask * float(CUT_OVER_STOVE_DB[bank])

func play_effect(id: String, strength: float = 1.0, pitch: float = 1.0) -> void:
	if muted or not focused or not effects.has(id): return
	var now := Time.get_ticks_msec()
	var cooldown := 320 if id in ["oil_contact", "wet_drop"] else (180 if id.begins_with("stir") else (160 if id.begins_with("drop") else 85))
	if now - int(_last_effect.get(id, -1000)) < cooldown: return
	var player: AudioStreamPlayer = effects[id]
	if id.begins_with("stir") and player.playing: return
	if id == "lid_tick" and player.playing: return
	_last_effect[id] = now
	if truck_mix and TRUCK_FOLEY.has(id):
		player.stream = TRUCK_FOLEY[id]
		player.pitch_scale = pitch * (1.08 if id == "shelf_open" else 1.0)
		player.volume_db = float(TRUCK_FOLEY_LEVELS[id]) + linear_to_db(clampf(strength, .02 if id == "board_contact" else .2, 1.0))
		player.play(float(TRUCK_CUE_START.get(id, 0.0)))
		return
	var group: String = "lid_land" if id == "lid_rebound" else (id if LID_LEVELS.has(id) or id == "egg_crack" else EFFECT_BANKS_RUNTIME[id])
	player.stream = _stream(group)
	player.pitch_scale = pitch * (_rng.randf_range(0.992, 1.008) if LID_LEVELS.has(id) else _rng.randf_range(0.985, 1.015))
	var level: float = LID_LEVELS.get(id, -8.0)
	if id == "oil_contact": level = -20.0
	elif id == "wet_drop": level = -15.0
	if truck_mix:
		var material_trim := -3.0 if id.begins_with("drop") or id.begins_with("chop") else 0.0
		level += float(TRUCK_EFFECT_TRIM.get(id, material_trim))
		if CUT_OVER_STOVE_DB.has(id): level += _cut_trim_db(id)
	player.volume_db = level + linear_to_db(clampf(strength, 0.05 if LID_LEVELS.has(id) else 0.2, 1.0))
	player.play(_contact_start(id) if truck_mix else 0.0)

func _contact_start(id: String) -> float:
	# Only the second metal take has a long lead-in. The first starts on contact.
	if id == "stir_metal" and _last_variant.get(id, -1) == 1: return .60
	return float(TRUCK_CUE_START.get(id, 0.0))

func play_burner_ignition(level: String) -> void:
	if not truck_mix:
		play_effect("ignite")
		return
	if muted or not focused: return
	var take: Vector3 = IGNITION_TAKES.get(level, IGNITION_TAKES.medium)
	if _ignition_tail: _ignition_tail.kill()
	var player: AudioStreamPlayer = effects.ignite
	player.stream = _stream("ignite")
	player.pitch_scale = take.y
	player.volume_db = take.z
	_last_effect["ignite"] = Time.get_ticks_msec()
	player.play(take.x)
	_ignition_tail = create_tween()
	_ignition_tail.tween_interval(.10)
	_ignition_tail.tween_property(player,"volume_db", -55.0,.045)
	_ignition_tail.tween_callback(player.stop)

func play_stove_detent(level: String) -> void:
	if not truck_mix or muted or not focused: return
	var player: AudioStreamPlayer = effects.stove_detent
	player.stream = _stream("lid_tick")
	player.pitch_scale = {"off": .85, "low": .96, "medium": 1.04, "high": 1.13}[level]
	player.volume_db = -12.0 if level == "off" else -14.0
	player.play()

# Take just the contact from the original recordings. Never trim or stop
# the pan / pouring voices when the same sample is used at the plate.
func play_seasoning_contact(id:String,mode:String,in_pan:bool) -> void:
	var tone:Vector2 = DISPENSE_TONES.get(id,Vector2.ONE)
	if in_pan and id in OILS and get_parent().pan.water_ml<1.0:
		# Catch the initial hiss even when the thermal frying bed has yet to start.
		play_plate_contact("pan_oil",tone.y,-10.0)
	else:
		play_plate_contact(_dispense_bank(mode,id),tone.y,-12.0 if in_pan else -15.0)

func play_plate_contact(bank: String, pitch: float, gain_db: float) -> void:
	if muted or not focused: return
	if not truck_mix:
		play_effect("drop", .55, pitch)
		return
	var voice: AudioStreamPlayer = effects.plate_contact
	if _plate_tail: _plate_tail.kill()
	voice.stream = _stream(bank)
	var offset := 0.0
	match bank:
		"drop": offset = .088
		"wipe": offset = .344 if _last_variant[bank] == 0 else .14
		"stir_wet": offset = .163 if _last_variant[bank] == 0 else .25
		"stir_water": offset = 0.0 if _last_variant[bank] == 0 else .12
		"stir_pasta":
			offset = .157 if _last_variant[bank] == 0 else .668
			if _last_variant[bank] == 1: gain_db += 3.0
		"stir_sauce": offset = .407
		# The bottle loop starts with air. A single squeeze gets the
		# smaller, damp contact from within it, at a lower gain.
		"squeeze":
			offset = 2.214
			gain_db -= 5.0
		"powder":
			offset = .001 if _last_variant[bank] == 0 else 2.353
			gain_db -= 4.0
		"powder_pepper": offset = .053
		"pour": offset = .145
	voice.pitch_scale = clampf(pitch,.76,1.32)
	voice.volume_db = gain_db
	voice.play(offset)
	_plate_tail = voice.create_tween()
	_plate_tail.tween_interval((.38 if bank=="pan_oil" else .085) / voice.pitch_scale)
	_plate_tail.tween_property(voice, "volume_db", -58.0, .125)
	_plate_tail.tween_callback(voice.stop)

func play_stock_lift(body: RigidBody2D) -> void:
	if not truck_mix or muted or not focused: return
	var group := "drop_dry"
	match str(body.response.get("family", "")):
		"leaf", "paper", "grain": group = "paper"
		"soft_produce", "protein", "gel", "fat", "porous", "rubber", "cloth", "tube": group = "wipe"
		"ceramic", "glass", "shell": group = "lid_tick"
		"metal": group = "stir_metal"
		"wood", "stone", "hard_root": group = "stir_wood"
	var player: AudioStreamPlayer = effects.stock_lift
	player.stream = _stream(group)
	player.pitch_scale = lerpf(1.10, .92, clampf(body.mass / .7, 0.0, 1.0))
	player.volume_db = lerpf(-28.0, -23.0, clampf(body.mass / .5, 0.0, 1.0))
	player.play(_contact_start(group))

func stir_profile(definition: Dictionary) -> String:
	var id := str(definition.get("id", ""))
	var category := str(definition.get("category", ""))
	var tags: Array = definition.get("tags", [])
	if category == "odd" or id in ["baseball_bat", "computer_mouse", "slipper", "rock", "spring", "building_block", "candle"]: return "hard"
	if "meat" in tags or "seafood" in tags or id in ["egg", "tofu", "sausage"]: return "meat"
	if "vegetable" in tags or "fresh" in tags or id in ["tomato", "mushroom", "fruit", "watermelon"]: return "wet"
	return "dry"

func play_food_stir(body: RigidBody2D, utensil_kind: String, travel: float = 20.0) -> void:
	if muted or not focused or not is_instance_valid(body): return
	var world = get_parent()
	if not world.controls_enabled or travel < 0.2: return
	var now := Time.get_ticks_msec()
	# One contact event for a whole sweep, not one restart per fragment.
	if now - int(_last_effect.get("stir_contact", -1000)) < 180: return
	_last_effect["stir_contact"] = now
	var profile := food_stir_profile(body)
	var strength := clampf(travel / 12.0, 0.55, 1.0)
	play_effect(profile, strength)
	play_effect("stir_metal" if utensil_kind == "black" else "stir_wood", strength * 0.65)

func food_stir_profile(body: RigidBody2D) -> String:
	var definition: Dictionary = body.get_meta("definition", {})
	var world = get_parent()
	if world.pan.contains_food(body) and world.pan.water_ml >= 80.0: return "stir_water"
	if body.has_meta("liquid_state") or float(body.get_meta("surface_sauce", {}).get("volume_ml", 0.0)) > 1.0: return "stir_sauce"
	var state: Dictionary = body.get_meta("thermal", {})
	var soft := maxf(float(body.get_meta("softness", 0.0)), float(state.get("softness", 0.0)))
	if str(body.get_meta("id", "")) == "noodles" and soft > 0.25: return "stir_pasta"
	if not state.is_empty() and float(state.get("water_kg", 0.0)) < 0.0005 and float(state.get("cooked", 0.0)) > 0.7: return "stir_dry"
	var material := preload("res://modules/restaurant/domain/material_response.gd").profile(definition)
	if material.family == "hard_root": return "stir_wet" if soft > 0.45 else "stir_dry"
	return "stir_" + stir_profile(definition)

func chop_profile(definition: Dictionary, state: Dictionary = {}) -> String:
	return str(Cutting.profile(definition,state).bank)

func play_chop(definition: Dictionary, strength := 1.0, state: Dictionary = {}) -> void:
	var response := Cutting.profile(definition,state)
	last_cut_profile = response.duplicate()
	last_cut_profile["ingredient"] = str(definition.get("id",""))
	play_effect(response.bank,strength*response.gain,response.pitch)
	if truck_mix:
		play_effect("board_contact",strength*response.board,lerpf(.86,1.18,response.resistance))

func play_food_drop(body: RigidBody2D, on_wood := false) -> void:
	if not is_instance_valid(body): return
	var world = get_parent()
	# The waterline has already played this impact with its visible ripple.
	if world.pan.water_ml > 0.0 and world.pan.contains_food(body) and world._time - float(body.get_meta("last_water_impact", -10.0)) < .25:
		return
	var p := preload("res://modules/restaurant/domain/material_response.gd").profile(body.get_meta("definition", {}))
	var speed := maxf(body.linear_velocity.length(), float(body.get("impact_speed")))
	# px/s converted to a relative energy proxy; recordings remain CC0 samples.
	var energy := 0.5 * body.mass * pow(speed / 100.0, 2.0)
	if truck_mix and on_wood:
		# The support plane supplies the contact and its speed. A porous
		# mushroom or a small cut settles more quietly than a firm whole root.
		var cushion := clampf(float(body.response.get("compliance", 0.0)) * 8.0, 0.0, 1.0)
		var strength := clampf(0.18 + sqrt(energy) * 0.78, 0.20, 0.72) * lerpf(1.0, 0.65, cushion)
		play_effect("board_contact", strength, lerpf(1.06, 0.90, cushion))
		return
	var bank := str(p.impact_bank)
	if body.get_meta("dispensed", false):
		bank = "drop_dry" if body.get_meta("dispense_mode", "") == "powder" else "drop"
	var in_pan: bool = world.pan.contains_food(body) and not body.get_meta("plated", false)
	if in_pan and not body.get_meta("is_container", false):
		if world.pan.water_ml >= 80.0: bank = "wet_drop"
		elif body.has_meta("liquid_state") and _composition_amount(body.get_meta("liquid_state"), OILS) > 0.01: bank = "oil_contact"
	var pitch := 1.0
	if truck_mix and in_pan:
		var ingredient:String = body.get_meta("id","")
		if body.has_meta("liquid_state"):
			pitch = DISPENSE_TONES.get(ingredient,Vector2.ONE).y
		else:
			if world.pan.water_ml < 80 and not body.get_meta("is_container",false) and not body.get_meta("dispensed",false):
				var note:=Cutting.profile(body.get_meta("definition",{}),{"softness":body.get_meta("softness",0.0)})
				var kind:String=note.kind
				last_landing=ingredient+":"+kind
				var weight:=smoothstep(.012,.24,body.mass)
				var power:=clampf(sqrt(energy),0.0,1.0)
				var level:=lerpf(-22.0,-14.5,power)+weight*2.0
				_contact("pan_contact",kind,level,float(note.pitch)*lerpf(1.01,.91,weight),135)
				if world.reactions.pan_c>=115.0:
					var state:Dictionary=world.reactions.ensure_state(body)
					var moisture:=float(state.get("water_kg",0.0))
					if moisture>.0005:
						var heat:=smoothstep(115.0,190.0,world.reactions.pan_c)
						_contact("pan_heat","heat",-30.0+heat*6.0+smoothstep(.001,.06,moisture)*3.0,.98,350)
				return
		last_landing = ingredient+":"+bank
	play_effect(bank,clampf(sqrt(energy)*.8,.45,1.0),pitch)
	# Hot metal retains heat away from the burner. Moisture, not the switch,
	# causes this entry sound; pure oil never invents a continuous frying hiss.
	if in_pan and world.reactions.pan_c >= 115.0 and world.pan.water_ml < 80.0 and not body.get_meta("is_container", false) and not body.has_meta("liquid_state"):
		var thermal: Dictionary = world.reactions.ensure_state(body)
		if float(thermal.get("water_kg", 0.0)) > 0.0005:
			play_effect("hot_drop", clampf(sqrt(energy), 0.35, 0.85))

func stop_all() -> void:
	if _plate_tail: _plate_tail.kill()
	if _ignition_tail: _ignition_tail.kill()
	for player in loops.values() + effects.values(): player.stop()

func shutdown() -> void:
	if _plate_tail: _plate_tail.kill()
	if _ignition_tail: _ignition_tail.kill()
	# Native voices retire on the audio thread after stop(). Observe only this
	# kitchen's playbacks, without retaining them or touching shared buses.
	for player: AudioStreamPlayer in loops.values() + effects.values():
		if player.has_stream_playback():
			_retiring_playbacks.append(weakref(player.get_stream_playback()))
		player.stop()
		player.stream = null

func has_pending_playbacks() -> bool:
	var pending: Array[WeakRef] = []
	for reference: WeakRef in _retiring_playbacks:
		if reference.get_ref() != null: pending.append(reference)
	_retiring_playbacks = pending
	return not pending.is_empty()

func _exit_tree() -> void:
	shutdown()
	loops.clear()
	effects.clear()
	_samples.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		focused = false
		ui_dispense_mode = ""
		stop_all()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN: focused = true

extends RefCounted
## Optical traces, not extra food or water. Actual mass/heat remain in the
## existing liquid and thermal owners. A finite batch budget survives cutting.
const CLEAR := Color("afc5bc")
const OILS := ["oil", "olive_oil", "sesame_oil", "butter"]
const PALETTE := {
	"tomato": ["c77545", 650.0], "ketchup": ["bf613b", 3200.0],
	"chili_sauce": ["ba653a", 2700.0], "soy_sauce": ["795035", 6500.0],
	"soy": ["795035", 6500.0], "mushroom": ["a1906c", 240.0],
	"carrot": ["c6a14e", 270.0], "pumpkin": ["cda64f", 430.0],
	"onion": ["bca35e", 150.0], "potato": ["d6c89d", 180.0],
	"broccoli": ["9aaf68", 200.0], "spinach": ["8b9e64", 310.0],
	"cabbage": ["b5bc87", 170.0], "zucchini": ["b8bd87", 130.0],
	"milk": ["eee5c8", 2300.0], "cream": ["ead8ae", 3100.0],
	"mayonnaise": ["e3cf97", 1900.0], "mustard": ["c9a04a", 2700.0],
	"curry": ["c5a044", 6200.0], "turmeric": ["d3ae43", 7500.0],
	"paprika": ["bd7749", 3500.0], "flour": ["ded1ad", 1800.0],
	"cheese": ["d7bf78", 500.0], "chocolate": ["856149", 2400.0],
	"coffee": ["88654d", 2600.0], "pepper": ["938266", 110.0],
	"chili": ["bf844e", 220.0], "lettuce": ["b6ba85", 140.0], "cucumber": ["bbc397", 100.0],
	"eggplant": ["b2a48a", 110.0], "lotus_root": ["c9bb91", 120.0],
	"bean_sprout": ["d1c7a2", 90.0], "seaweed": ["889676", 420.0],
	"miso": ["c4a67b", 2300.0], "honey": ["c2954d", 1900.0],
	"vinegar": ["806048", 2400.0], "cumin": ["af9668", 150.0],
	"ginger": ["ccbd88", 130.0], "garlic": ["d8cba4", 100.0],
	"houttuynia": ["b2aa7e", 110.0], "bitter_melon": ["a9b680", 130.0],
	"bell_pepper": ["c4ad68", 160.0], "bell_pepper_yellow": ["ceb870", 170.0],
	"bell_pepper_lavender": ["b4a18c", 90.0], "bell_pepper_gold": ["c9ae61", 180.0],
	"bell_pepper_purple": ["a49886", 120.0], "bell_pepper_brown": ["b39a74", 120.0],
	"bell_pepper_white": ["d0c79e", 80.0], "bell_pepper_orange": ["c99b62", 210.0],
	"bell_pepper_green": ["acb37a", 140.0], "herbs": ["a4ae79", 200.0],
}
const SOLUBLE := ["ketchup","chili_sauce","soy_sauce","soy","milk","cream","mayonnaise","mustard","miso","honey","vinegar","curry","turmeric","paprika","coffee"]
var pigments: Dictionary = {}
var extracted: Dictionary = {}
var oil_ml := 0.0
var agitation := 0.0
var pepper := 0.0

static func profile(id: String) -> Array:
	return PALETTE.get(id, [])

func clear() -> void:
	pigments.clear()
	extracted.clear()
	oil_ml = 0.0
	agitation = 0.0
	pepper = 0.0

func stir(distance: float) -> void:
	agitation = clampf(agitation + absf(distance) / 180.0, 0.0, 1.0)

func advance(world: Node2D, solids: Array, liquids: Array, dt: float) -> void:
	var sources := {}
	oil_ml = 0.0
	pepper = 0.0
	for body: RigidBody2D in solids + liquids:
		var id := str(body.get_meta("id", ""))
		var batch := str(body.get_meta("batch_uid", body.get_instance_id()))
		var thermal: Dictionary = body.get_meta("thermal", {})
		var coating: Dictionary = body.get_meta("surface_sauce", {})
		for liquid: Dictionary in [body.get_meta("liquid_state", {}), coating]:
			for component: String in liquid.get("composition_ml", {}):
				var ml := float(liquid.composition_ml[component])
				if component in OILS: oil_ml += ml
				_add_source(sources, batch + ":" + component, component, ml / 1000.0, true)
		if not body.has_meta("liquid_state"):
			if id in OILS: oil_ml += float(thermal.get("liquid_kg", 0.0)) * 1000.0
			var native := maxf(0.0, body.mass - float(coating.get("mass_kg", 0.0)))
			_add_source(sources, batch + ":" + id, id, native, bool(body.get_meta("cut", false)))
		if id == "pepper": pepper += body.mass * 1000.0
	advance_sources(sources, float(world.pan.water_ml), float(world.pan.water_heat), dt)

func _add_source(sources: Dictionary, key: String, id: String, kg: float, exposed: bool) -> void:
	var p := profile(id)
	if p.is_empty() or kg <= 0.0: return
	var entry: Dictionary = sources.get(key, {"id": id, "units": 0.0, "exposed": false})
	entry.units += kg * float(p[1])
	entry.exposed = bool(entry.exposed) or exposed
	sources[key] = entry

func advance_sources(sources: Dictionary, water_ml: float, temperature_c: float, dt: float) -> void:
	agitation *= exp(-maxf(dt, 0.0) * 0.9)
	if water_ml < 2.0 or dt <= 0.0: return
	var warmth := smoothstep(25.0, 95.0, temperature_c)
	for key: String in sources:
		var source: Dictionary = sources[key]
		var id := str(source.id)
		if profile(id).is_empty(): continue
		var capacity := maxf(0.0, float(source.units))
		var released := float(extracted.get(key, 0.0))
		var available := maxf(0.0, capacity - released)
		var liquid := id in SOLUBLE
		var rate := 1.4 if liquid else lerpf(0.007, 0.075, warmth)
		if not liquid and bool(source.get("exposed", false)): rate *= 2.7
		rate *= 1.0 + agitation * 1.7
		var moved := available * (1.0 - exp(-dt * rate))
		if moved <= 0.00000001: continue
		extracted[key] = released + moved
		pigments[id] = float(pigments.get(id, 0.0)) + moved

func take_fraction(fraction: float) -> Dictionary:
	var portion := {}
	var ratio := clampf(fraction, 0.0, 1.0)
	for id: String in pigments:
		var moved := float(pigments[id]) * ratio
		portion[id] = moved
		pigments[id] = maxf(0.0, float(pigments[id]) - moved)
	return {"pigments": portion}

func merge(portion: Dictionary) -> void:
	if not valid_portion(portion): return
	for id: String in portion.get("pigments", {}):
		pigments[id] = float(pigments.get(id, 0.0)) + float(portion.pigments[id])

static func valid_portion(portion: Variant) -> bool:
	if not portion is Dictionary or not portion.get("pigments", {}) is Dictionary: return false
	if portion.get("pigments", {}).size() > PALETTE.size(): return false
	for id in portion.get("pigments", {}):
		if not id is String or profile(id).is_empty(): return false
		var amount = portion.pigments[id]
		if not (amount is float or amount is int) or not is_finite(float(amount)) or amount < 0.0 or amount > 100000.0: return false
	return true

func appearance(water_ml: float) -> Color:
	return colour({"pigments": pigments}, water_ml)

static func colour(portion: Dictionary, water_ml: float) -> Color:
	var total := 0.0
	var pigment := Color(0, 0, 0, 0)
	if valid_portion(portion):
		for id: String in portion.get("pigments", {}):
			var amount := float(portion.pigments[id])
			var tint := Color(str(profile(id)[0]))
			pigment += tint * amount
			total += amount
	var concentration := 1.0 - exp(-total / maxf(water_ml, 1.0) * 4.8)
	# Tint changes opacity with concentration. Mixing blue-green clear-water RGB
	# into every pigment made tomato grey and carrot broth look olive green.
	var result := pigment / total if total > 0.000001 else CLEAR
	result.a = lerpf(0.16, 0.92, concentration)
	return result

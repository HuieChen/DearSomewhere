extends RefCounted
## Shared visual interpretation of the same dose used by dish evaluation.
## Heat is accumulated cooking dose in game seconds, not degrees Celsius.
static func state(definition: Dictionary, heat: float) -> Dictionary:
	var id := str(definition.get("id", ""))
	var tags: Array = definition.get("tags", [])
	var profile := 0
	if id in ["chicken","pork","beef","sausage","shrimp","squid","mussel","fish","salmon"] or "meat" in tags:
		profile = 1
	elif id in ["lettuce","spinach","cabbage","broccoli","seaweed","herbs","houttuynia"]:
		profile = 2
	elif id == "mushroom":
		profile = 3
	elif id in ["zucchini","cucumber","eggplant","pumpkin","bitter_melon"]:
		profile = 4
	elif id in ["carrot","potato","lotus_root"]:
		profile = 5
	elif id in ["onion","leek","garlic","bean_sprout"]:
		profile = 6
	elif id in ["tomato","chili","strawberry","peach","watermelon"] or id.begins_with("bell_pepper"):
		profile = 7
	return {"cooked": clampf(heat / 6.0, 0, 1), "browned": clampf((heat - 7.0) / 7.0, 0, 1), "charred": clampf((heat - 14.0) / 16.0, 0, 1), "food_profile": profile}

static func edge_color(definition: Dictionary, appearance: Dictionary) -> Color:
	var result := Color(str(definition.get("color", "d9b18c"))).lightened(0.28)
	match int(appearance.food_profile):
		1: result = result.lerp(Color("d3b28a"),appearance.cooked)
		3: result = result.lerp(Color("a77c51"),appearance.cooked*.72)
		4: result = result.lerp(Color("a09960"),appearance.cooked*.55)
		5: result = result.lerp(Color("d4a55e"),appearance.cooked*.46)
		6: result = result.lerp(Color("be9e69"),appearance.cooked*.72)
		7: result = result.lerp(Color("bd5733"),appearance.cooked*.48)
	return result.lerp(Color("9e6335"),appearance.browned*.65).lerp(Color("30251c"),appearance.charred)

static func surface(definition: Dictionary,heat: float,thermal: Dictionary,coating: Dictionary) -> Dictionary:
	var result := state(definition,heat)
	result.softened = 0.0
	result.retained_moisture = 0.0
	if not thermal.is_empty():
		var face := 1-int(thermal.get("contact_face",0))
		result.cooked=float(thermal.get("cooked",0.0))
		result.softened = clampf(float(thermal.get("softness",0.0)),0.0,1.0)
		result.retained_moisture = clampf(float(thermal.get("water_kg",0.0))/maxf(.0001,float(thermal.get("initial_kg",0.0))),0.0,1.0)
		result.browned=float(thermal.get("brown",[0.0,0.0])[face])
		result.charred=float(thermal.get("char",[0.0,0.0])[face])
		# A hint of the darkening underside shows at the edges. Most of
		# the toasted pigment is revealed only when this piece turns over.
		var bottom_brown := float(thermal.get("brown",[0.0,0.0])[1-face])
		var bottom_char := float(thermal.get("char",[0.0,0.0])[1-face])
		result.browned=maxf(sqrt(result.browned),bottom_brown*0.34)
		result.charred=maxf(sqrt(result.charred),sqrt(bottom_char)*0.32)
	result.juice_amount = juice_amount(definition, thermal)
	var mix: Dictionary = coating.get("composition_ml",{})
	var pigments := {"ketchup":Color("bf3924"),"chili_sauce":Color("bd472c"),"soy_sauce":Color("693b1e"),"mustard":Color("a3a138"),"mayonnaise":Color("f2dfac"),"cheese":Color("efd28a"),"blue_cheese":Color("dbd4a1"),"chocolate":Color("533223"),"tomato":Color("ce5034"),"honey":Color("b88624")}
	var color := Color(0,0,0,1)
	var weight := 0.0
	# Any transferred pulp also colours the receiving ingredient.
	for id in mix:
		if pigments.has(id): continue
		var p := preload("res://modules/restaurant/domain/ingredient_behavior.gd").for_id(str(id))
		if float(p.get("yield_ratio",0.0))>0.0: pigments[id]=p.flesh
	for id in pigments:
		var amount := float(mix.get(id,0.0))
		color.r+=pigments[id].r*amount; color.g+=pigments[id].g*amount; color.b+=pigments[id].b*amount
		weight+=amount
	if weight>0: color=Color(color.r/weight,color.g/weight,color.b/weight,1)
	var origin: Array = coating.get("origin",[0.5,0.35])
	result.merge({"film_color":color,"film_amount":clampf(weight/4.0,0.0,1.0),"film_spread":float(coating.get("spread",0.0)),"film_origin":Vector2(origin[0],origin[1]),"film_thin":float(mix.get("soy_sauce",0.0))/maxf(weight,0.001),"oil_gloss":clampf((float(mix.get("oil",0.0))+float(mix.get("sesame_oil",0.0))+float(mix.get("butter",0.0)))/4.0,0.0,1.0),"pepper_amount":clampf(float(mix.get("pepper",0.0))/1.5,0.0,1.0),"salt_amount":clampf(float(mix.get("salt",0.0))/2.0,0.0,1.0)},true)
	return result

static func juice_amount(definition: Dictionary, thermal: Dictionary) -> float:
	if thermal.is_empty(): return 0.0
	var id := str(definition.get("id", ""))
	var initial := maxf(.0001, float(thermal.get("initial_kg", 0.0)))
	var water := clampf(float(thermal.get("water_kg", 0.0))/initial, 0.0, 1.0)
	var softened := float(thermal.get("softness", 0.0))
	var cooked := float(thermal.get("cooked", 0.0))
	var film := smoothstep(.12, .57, softened) * smoothstep(.06, .75, cooked) * water
	if id in ["carrot", "potato", "lotus_root", "pumpkin"]: film *= .54
	var pulp := float(thermal.get("liquid_kg", 0.0))/initial if thermal.get("phase","") == "puree" else 0.0
	film = maxf(film, smoothstep(0,.02,float(thermal.get("beads_kg",0.0))/initial))
	return clampf(film + pulp, 0.0, 1.0)

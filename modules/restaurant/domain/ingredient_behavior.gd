extends RefCounted
## Time-compressed calibration. Depth and pulp yield are percentages.
## Resting and total mobile water limits are grams per kg, not extra mass.
## Last column is exposure time at a simmer for a cut piece.
const SOLIDS := {
	"tomato": ["pulp", 18, "d74d32", 38, 138, 72, 10],
	"egg": ["yolk", 18, "f7e8b4", 0, 0, 0, 10],
	"mushroom": ["gills", 22, "d9cba9", 0, 178, 0, 10],
	"shrimp": ["bands", 13, "edc0ac", 0, 42, 0, 6],
	"cheese": ["pores", 19, "f5d477", 0, 0, 0, 10],
	"chili": ["pith", 6, "ed9e5c", 1, 28, 0, 12],
	"chicken": ["grain", 17, "eac09d", 0, 65, 0, 12],
	"pork": ["grain", 18, "e0a492", 0, 58, 0, 13],
	"beef": ["grain", 19, "bb6250", 0, 62, 0, 15],
	"fish": ["flakes", 16, "f2dbb7", 0, 46, 0, 9],
	"tofu": ["pores", 18, "f4e2c0", 5, 57, 0, 13],
	"potato": ["core", 21, "e4cf9b", 0, 4, 18, 29],
	"carrot": ["core", 22, "df772a", 0, 9, 0, 24],
	"onion": ["layers", 20, "ded7b4", 4, 106, 42, 24],
	"cucumber": ["seeds", 22, "cbd390", 18, 140, 0, 9],
	"cabbage": ["layers", 18, "b5c582", 1, 95, 0, 12],
	"lettuce": ["veins", 5, "b6ca77", 3, 155, 0, 5],
	"broccoli": ["stems", 14, "a0bc69", 0, 20, 0, 13],
	"corn": ["kernels", 20, "dcb954", 2, 17, 0, 17],
	"pumpkin": ["core", 24, "e3a443", 0, 50, 65, 19],
	"eggplant": ["seeds", 20, "e3d691", 2, 77, 65, 14],
	"spinach": ["veins", 4, "83a35b", 2, 184, 0, 4],
	"lotus_root": ["holes", 19, "e4cf9b", 1, 13, 0, 25],
	"noodles": ["strands", 6, "e3bc6e", 0, 0, 0, 11],
	"bread": ["pores", 21, "deb173", 0, 0, 0, 16],
	"sausage": ["specks", 20, "c16a54", 0, 22, 0, 10],
	"salmon": ["flakes", 18, "ed9564", 0, 41, 0, 9],
	"squid": ["bands", 11, "f1d6c6", 0, 86, 0, 7],
	"mussel": ["bands", 14, "d99553", 0, 84, 0, 9],
	"bean_sprout": ["stems", 5, "e6deb5", 2, 73, 0, 7],
	"seaweed": ["veins", 3, "5b7651", 0, 12, 0, 6],
	"zucchini": ["seeds", 20, "d1d18a", 9, 128, 66, 15],
	"bell_pepper_yellow": ["pith", 8, "e6ca65", 3, 69, 0, 13],
	"bell_pepper_lavender": ["pith", 7, "d8ace0", 3, 66, 0, 13],
	"bell_pepper_gold": ["pith", 8, "eaba56", 3, 71, 0, 13],
	"bell_pepper_purple": ["pith", 8, "b07b92", 3, 65, 0, 13],
	"bell_pepper_brown": ["pith", 7, "c28968", 3, 68, 0, 13],
	"bell_pepper_white": ["pith", 7, "eaddb5", 3, 70, 0, 13],
	"bell_pepper_orange": ["pith", 8, "e69852", 3, 72, 0, 13],
	"bell_pepper_green": ["pith", 8, "9eae51", 3, 67, 0, 13],
	"ginger": ["grain", 16, "e2ba66", 1, 16, 0, 18],
	"garlic": ["core", 15, "e9d8ae", 0, 13, 25, 24],
	"miso": ["paste", 11, "b47a46", 0, 0, 76, 8],
	"grapes": ["pulp", 14, "c6c483", 15, 114, 53, 12],
	"ice_cream": ["cream", 18, "f4d9b4", 0, 0, 0, 6],
	"strawberry": ["pulp", 15, "e97c6a", 24, 132, 68, 9],
	"banana": ["core", 18, "e7cd8f", 0, 14, 66, 11],
	"apple": ["core", 20, "e9d8ae", 6, 46, 31, 22],
	"mango": ["grain", 19, "eba740", 13, 72, 62, 12],
	"peach": ["pulp", 21, "eebe75", 19, 98, 60, 12],
	"watermelon": ["seeds", 24, "e97463", 43, 189, 47, 10],
	"lemon": ["segments", 17, "ecd06b", 33, 142, 0, 11],
	"chocolate": ["specks", 11, "744731", 0, 0, 0, 8],
	"butter": ["cream", 17, "f3d67f", 0, 0, 0, 8],
	"tapioca": ["pearls", 10, "b2866a", 0, 0, 0, 12],
	"houttuynia": ["stems", 6, "b8b66a", 0, 53, 0, 9],
	"durian": ["grain", 22, "e9c973", 1, 23, 64, 12],
	"century_egg": ["yolk", 20, "827045", 0, 4, 0, 12],
	"bitter_melon": ["seeds", 15, "c4cc77", 5, 65, 0, 15],
	"stinky_tofu": ["pores", 17, "d3ad74", 3, 40, 0, 14],
	"natto": ["strands", 9, "ae7b46", 0, 4, 0, 10],
	"blue_cheese": ["marbled", 18, "e5d0a0", 0, 0, 0, 10],
	"herbs": ["veins", 3, "96b658", 1, 25, 0, 6],
}
static var _profiles := {}

static func for_id(id: String) -> Dictionary:
	if not SOLIDS.has(id): return {}
	if not _profiles.has(id):
		var row: Array = SOLIDS[id]
		_profiles[id] = {"pattern": row[0], "depth": row[1]*.01, "flesh": Color(row[2]),
			"rest": row[3]*.001, "release": row[4]*.001, "yield_ratio": row[5]*.01, "seconds": float(row[6])}
	return _profiles[id]

static func cut_factor(s: Dictionary) -> float:
	# Smaller pieces expose a larger proportion of their cells.
	return clampf(1.0-sqrt(float(s.get("fraction",1.0))),0.0,1.0)

static func rest(s: Dictionary, id: String, dt: float, salted: bool) -> void:
	var p := for_id(id)
	if p.is_empty() or p.rest <= 0.0 or dt <= 0.0: return
	var initial := float(s.initial_kg)
	var area := cut_factor(s)
	var target := initial * float(p.rest) * (.64 + area) * (1.45 if salted else 1.0)
	target = minf(target,float(s.water_kg)*.18)
	var exposed := float(s.get("beads_kg",0.0))
	var free := maxf(0.0,target-exposed-float(s.get("released_kg",0.0)))
	s.beads_kg = exposed + free*(1.0-exp(-dt*(.14 + area*.18)))

static func heat(s: Dictionary, id: String, dt: float, hot_face: float, wet: bool) -> void:
	var p := for_id(id)
	if p.is_empty(): return
	# Exposed cells at a hot cut start leaking before the centre is tender.
	var area := cut_factor(s)
	var surface := lerpf(float(s.core_c),hot_face,.27+.42*area)
	var warmth := smoothstep(38.0,89.0,surface)
	if warmth <= 0.0: return
	var rate := (.62+area*1.38) * warmth / float(p.seconds)
	s.tender_time = minf(4.0,float(s.get("tender_time",0.0)) + dt*rate)
	var tender := float(s.tender_time)
	if p.pattern in ["veins","layers","stems","gills"] or p.yield_ratio>0:
		s.softness = maxf(float(s.softness), smoothstep(.08,1.18,tender)*(.88 if id!="potato" else .61))
	if p.release <= 0.0 or wet: return
	var cap := float(s.initial_kg)*float(p.release)*clampf(.56+area*1.2,.56,1.12)
	var mobile := float(s.get("beads_kg",0.0))
	var remaining := maxf(0.0,cap-float(s.get("released_kg",0.0))-mobile)
	var amount := remaining*clampf(dt*warmth*3.2/float(p.seconds),0.0,1.0)
	s.beads_kg = minf(float(s.water_kg),mobile+amount)

## Mobile moisture stays on the slice until gravity releases it. A retained
## fraction stays glossy on the plate. Only transferred water changes mass.
static func drain(s: Dictionary, native: float, dt: float) -> float:
	var beads := float(s.get("beads_kg",0.0))
	var held := float(s.initial_kg)*.002
	var shed := maxf(0.0,beads-held)*(1.0-exp(-dt*1.65))
	shed = minf(shed,minf(float(s.water_kg),maxf(0.0,native-float(s.liquid_kg)-.00001)))
	if shed < .000000001: return 0.0
	s.beads_kg = beads-shed
	s.released_kg = float(s.get("released_kg",0.0))+shed
	s.water_kg -= shed
	return shed

static func pulp_limit(s: Dictionary,id: String) -> float:
	var p := for_id(id)
	if p.is_empty() or float(p.yield_ratio)<=0: return 0.0
	var simmer := smoothstep(.32,1.86,float(s.get("tender_time",0.0)))
	var crushed := clampf(float(s.stir_work)/3.0,0,1)
	# A whole fruit takes longer to collapse. Stirring breaks the softened flesh.
	return float(s.initial_kg)*float(p.yield_ratio)*maxf(simmer,crushed)

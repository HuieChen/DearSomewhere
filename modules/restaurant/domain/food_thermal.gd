extends RefCounted
## Reduced-order, time-compressed cooking. Temperatures are proxies, not safety guidance.
## Two exposed/contact faces exchange finite heat with a core. No mesh/CFD claim.
const Behavior = preload("res://modules/restaurant/domain/ingredient_behavior.gd")
const AMBIENT := 22.0
const LEGACY_COOKED_AT := 6.0
const LEGACY_BURNT_AFTER := 14.0
const TURN_SOON := 0.32
const TURN_NOW := 0.72
const SCORCH_AT := 0.15

static func is_cooked(item: Dictionary) -> bool:
	var state: Dictionary = item.get("thermal", {})
	if state.is_empty():
		return float(item.get("heat", 0.0)) >= LEGACY_COOKED_AT
	return float(state.get("cooked", 0.0)) >= 0.99

static func is_scorched(item: Dictionary) -> bool:
	var state: Dictionary = item.get("thermal", {})
	if state.is_empty():
		return float(item.get("heat", 0.0)) > LEGACY_BURNT_AFTER
	var faces: Array = state.get("char", [0.0, 0.0])
	return maxf(float(faces[0]), float(faces[1])) > SCORCH_AT

# The small dry patches on the underside heat faster than the wet bulk.
# Their heat can dissipate after a turn. The marks themselves never wash off.
static func _sear(s: Dictionary, dt: float, metal: float, wet: bool, contact: int, scale: float) -> void:
	var drive := 0.0
	if not wet and metal > 102.0 and scale > 0.1:
		var skin := float(s.faces_c[contact])
		drive = clampf((metal-102.0)/56.0,0.0,1.5) * smoothstep(42.0,92.0,skin)
	if not s.has("sear_load"):
		if drive <= 0.0: return
		s.sear_load = [0.0,0.0]
	var loads: Array = s.sear_load
	var cool := exp(-dt*(0.9 if wet else 0.27))
	loads[1-contact] *= cool
	if drive <= 0.0:
		loads[contact] *= cool
		return
	var load_at_face := minf(1.4,float(loads[contact]) + dt*drive*0.10)
	loads[contact] = load_at_face
	s.brown[contact] = maxf(float(s.brown[contact]),minf(0.90,load_at_face*0.84))
	var scorch := smoothstep(0.86,1.14,load_at_face)
	s.char[contact] = minf(1.0,float(s.char[contact])+dt*drive*0.12*scorch)

static func turn_risk(state: Dictionary) -> float:
	if not state.has("sear_load"): return 0.0
	var side := int(state.contact_face)
	return float(state.sear_load[side])

static var _profiles: Dictionary = {}
const INERT := ["sock","paper","soap","eraser","button","spring","confetti","toy_brick","candle","baseball_bat","computer_mouse","slipper","perfume","doll","lipstick","rubber_duck","rock","resignation_letter","alarm_clock","yarn_ball","tennis_ball","dentures","sponge","toilet_paper","soap_smooth","toothpaste"]
static func profile(definition: Dictionary) -> Dictionary:
	var id := str(definition.get("id",""))
	if _profiles.has(id): return _profiles[id]
	var p := {"water":0.72,"soften":0.55,"shrink":0.12,"cp":3300.0,"thickness":1.0,"melt_c":0.0,"latent":0.0,"phase":"","edible":true}
	if id in INERT: p.merge({"water":0.0,"soften":0.0,"shrink":0.0,"cp":1600.0,"edible":false},true)
	elif id in ["oil","sesame_oil"]: p.merge({"water":0.0,"soften":0.0,"cp":2100.0},true)
	elif id in ["salt","sugar","pepper","cumin","curry"]: p.merge({"water":0.0,"soften":0.0,"shrink":0.0,"thickness":0.2},true)
	elif id in ["chicken","pork","beef","sausage","shrimp","squid","mussel"]: p.merge({"water":0.65,"soften":0.24,"shrink":0.21,"thickness":1.25},true)
	elif id in ["lettuce","spinach","cabbage","seaweed","bean_sprout","houttuynia"]: p.merge({"water":0.88,"soften":0.95,"shrink":0.36,"thickness":0.3},true)
	elif id == "mushroom": p.merge({"water":0.88,"soften":0.8,"shrink":0.29,"thickness":0.55},true)
	elif id == "onion": p.merge({"water":0.85,"soften":0.8,"shrink":0.17,"thickness":0.65},true)
	elif id == "tomato": p.merge({"water":0.92,"soften":0.95,"shrink":0.23,"phase":"puree"},true)
	elif id in ["carrot","potato","pumpkin","lotus_root"]: p.merge({"soften":0.42,"shrink":0.07,"thickness":1.4},true)
	elif id in ["tofu","stinky_tofu"]: p.merge({"water":0.82,"soften":0.35,"shrink":0.1,"thickness":0.8},true)
	elif id == "butter": p.merge({"water":0.16,"soften":0.9,"shrink":0.0,"cp":2200.0,"melt_c":34.0,"latent":65000.0,"phase":"fat"},true)
	elif id in ["cheese","blue_cheese"]: p.merge({"water":0.35,"soften":0.9,"shrink":0.0,"cp":2600.0,"melt_c":58.0,"latent":100000.0,"phase":"cheese"},true)
	elif id == "chocolate": p.merge({"water":0.02,"soften":0.9,"cp":2000.0,"melt_c":33.0,"latent":60000.0,"phase":"chocolate"},true)
	elif id == "ice_cream": p.merge({"water":0.6,"soften":0.9,"melt_c":2.0,"latent":150000.0,"phase":"cream"},true)
	elif id == "bread": p.merge({"water":0.25,"soften":0.2,"shrink":0.08,"thickness":0.55},true)
	elif id == "noodles": p.merge({"water":0.1,"soften":0.7,"shrink":0.03,"thickness":0.32},true)
	elif id == "egg": p.merge({"water":0.75,"soften":0.15,"shrink":0.08,"thickness":0.4},true)
	var material := Behavior.for_id(id)
	if not material.is_empty() and float(material.yield_ratio)>0.0:
		p.phase = "puree"
	if id in ["fish","salmon"]:
		p.merge({"water":.72,"soften":.31,"shrink":.21,"thickness":.86},true)
	p.make_read_only()
	_profiles[id] = p
	return p

static func make_state(definition: Dictionary, mass: float, fraction := 1.0) -> Dictionary:
	var p := profile(definition)
	var start := -5.0 if str(definition.get("id",""))=="ice_cream" else AMBIENT
	return {"version":1,"initial_kg":mass,"water_kg":mass*float(p.water),"evaporated_kg":0.0,"converted_kg":0.0,"liquid_kg":0.0,"phase_exported_kg":0.0,"absorbed_water_kg":0.0,"core_c":start,"faces_c":[start,start],"contact_face":0,"fraction":fraction,"cooked":0.0,"dose":0.0,"brown":[0.0,0.0],"char":[0.0,0.0],"softness":0.0,"stir_work":0.0,"spread":0.0,"phase":p.phase,"evap_rate":0.0,"egg_opened":false}

static func exchange(a: float,b: float,capacity_a: float,capacity_b: float,conductance: float,dt: float) -> float:
	# Exact bounded two-lump heat exchange. Returned joules move from a to b.
	var c1 := maxf(0.01,capacity_a)
	var c2 := maxf(0.01,capacity_b)
	return (a-b)/(1.0/c1+1.0/c2)*(1.0-exp(-conductance*(1.0/c1+1.0/c2)*dt))

static func advance(s: Dictionary, definition: Dictionary, dt: float, contact_c: float, bath_c: float, wet: bool, native_mass: float, exposed_c: float = AMBIENT, evaporation_scale: float = 1.0, contact_scale: float = 1.0) -> float:
	if dt<=0.0: return 0.0
	var p := profile(definition)
	var mass := maxf(native_mass,0.000001)
	var cp := float(p.cp)
	var face_cap := maxf(0.01,mass*cp*0.22)
	var core_cap := maxf(0.01,mass*cp*0.56)
	var thickness := float(p.thickness)*clampf(pow(float(s.fraction),0.55),0.16,1.0)
	var area := pow(maxf(mass,0.001)/0.15,0.66)
	var heat_in := 0.0
	var contact := int(s.contact_face)
	for f in 2:
		var environment := bath_c if wet else (contact_c if f==contact else exposed_c)
		var k := (18.0 if wet else (15.0*contact_scale if f==contact else (2.2 if exposed_c > AMBIENT else 0.8)))*area
		var q := (environment-float(s.faces_c[f]))*face_cap*(1.0-exp(-k/face_cap*dt*5.0))
		s.faces_c[f] += q/face_cap
		heat_in += q if (wet or f==contact or exposed_c > AMBIENT) else 0.0
		var inward := exchange(float(s.faces_c[f]),float(s.core_c),face_cap,core_cap,6.0*area/thickness,dt*5.0)
		s.faces_c[f]-=inward/face_cap
		s.core_c+=inward/core_cap
	s.evap_rate=0.0
	if not bool(p.edible): return heat_in
	var hottest := maxf(float(s.faces_c[0]),float(s.faces_c[1]))
	var id := str(definition.get("id",""))
	if wet or contact_c>AMBIENT or exposed_c>AMBIENT:
		Behavior.heat(s,id,dt,hottest,wet)
	var cook_rate := clampf((float(s.core_c)-50.0)/45.0,0.0,1.25)
	s.dose=minf(60.0,float(s.dose)+dt*cook_rate*0.7)
	s.cooked=clampf(float(s.dose)/6.0,0.0,1.0)
	if str(definition.get("id", "")) == "egg" and bool(s.get("egg_opened", false)):
		# Separate irreversible protein setting, driven by the measured proxy
		# temperatures. Cooling an egg never turns its cooked white clear again.
		s.egg_white_set = clampf(float(s.get("egg_white_set",0)) + dt * maxf(0.0,hottest-60.0)/180.0,0,1)
		s.egg_yolk_set = clampf(float(s.get("egg_yolk_set",0)) + dt * maxf(0.0,float(s.core_c)-66.0)/320.0,0,1)
	var solid := Behavior.SOLIDS.has(id) and float(p.melt_c)<=0.0 and id!="miso"
	var intact := float(s.converted_kg) < float(s.initial_kg)*.52
	if solid:
		_sear(s,dt,contact_c,wet or not intact,contact,contact_scale)
	for f in 2:
		if not wet and id not in ["salt","pepper","cumin","curry"]:
			s.brown[f]=clampf(float(s.brown[f])+dt*maxf(0.0,float(s.faces_c[f])-125.0)/850.0,0.0,1.0)
			if float(s.brown[f])>0.55 and (not solid or (intact and f==contact and contact_c>102.0 and contact_scale>0.1)):
				s.char[f]=clampf(float(s.char[f])+dt*maxf(0.0,float(s.faces_c[f])-165.0)/1100.0,0.0,1.0)
	s.softness=maxf(float(s.softness),float(p.soften)*smoothstep(45.0,92.0,float(s.core_c)))
	# Water alone leaves the ingredient. Browning pigment and solids do not evaporate.
	if not wet and hottest>98.0:
		var loss := minf(float(s.water_kg),float(s.initial_kg)*dt*0.003*evaporation_scale*clampf((hottest-98.0)/65.0,0.0,1.0))
		loss=minf(loss,maxf(0.0,mass-float(s.liquid_kg)))
		mass-=loss
		s.water_kg-=loss
		if s.has("beads_kg"): s.beads_kg=maxf(0.0,float(s.beads_kg)-loss)
		s.evaporated_kg+=loss
		s.evap_rate=loss/maxf(dt,0.0001)
		# Latent heat is removed at the emitting face; saturation is a coarse model.
		s.faces_c[contact]=maxf(AMBIENT,float(s.faces_c[contact])-loss*2256000.0/face_cap)
	var converted := 0.0
	if float(p.melt_c)>0.0 and float(s.core_c)>float(p.melt_c):
		var energy := (float(s.core_c)-float(p.melt_c))*core_cap*(1.0-exp(-dt*0.6))
		converted=minf(maxf(0.0,mass-float(s.liquid_kg)),energy/float(p.latent))
		s.core_c-=converted*float(p.latent)/core_cap
	elif str(p.phase)=="puree" and float(s.softness)>0.6 and float(s.core_c)>48.0:
		var limit := Behavior.pulp_limit(s,id)
		converted=minf(maxf(0.0,limit-float(s.converted_kg)),dt*float(s.initial_kg)*0.045)
		converted=minf(converted,maxf(0.0,mass-float(s.liquid_kg)))
	s.converted_kg+=converted
	s.liquid_kg+=converted
	return heat_in

static func stir(s: Dictionary, energy: float, turn: bool) -> void:
	s.stir_work=float(s.stir_work)+maxf(0.0,energy)
	s.spread=clampf(float(s.spread)+maxf(0.0,energy)*0.22,0.0,1.0)
	if turn: s.contact_face=1-int(s.contact_face)

static func split_state(s: Dictionary, ratio: float) -> Dictionary:
	var child := s.duplicate(true)
	for key in ["initial_kg","water_kg","evaporated_kg","converted_kg","liquid_kg","phase_exported_kg","residue_exported_kg","absorbed_water_kg","evap_rate","beads_kg","released_kg"]: child[key]=float(child.get(key,0.0))*ratio
	child.fraction=float(child.fraction)*ratio
	return child

static func shape(s: Dictionary, definition: Dictionary) -> Vector2:
	var p := profile(definition)
	if str(definition.get("id", "")) == "egg" and bool(s.get("egg_opened", false)):
		# The unset white runs outwards before the protein tightens. Both
		# the collision outline and the plated art read this same envelope.
		var albumen := float(s.get("egg_white_set",0.0))
		var yolk := float(s.get("egg_yolk_set",0.0))
		var crisp := maxf(float(s.char[0]),float(s.char[1]))
		var spread := sin(PI*albumen)*.067
		return Vector2(1+spread-.045*yolk-.07*crisp,1+spread*.68-.10*yolk-.085*crisp)
	var phase := clampf(float(s.get("converted_kg",0.0))/maxf(0.000001,float(s.get("initial_kg",0.1))),0.0,1.0)
	var shrink := float(p.shrink)*float(s.get("softness",0.0))
	# The cut face loses water first. Keep the loss proportional to remaining
	# mass after splitting and preserve the existing melt / purée model.
	var id := str(definition.get("id",""))
	var set_flesh := smoothstep(.08,1.0,float(s.get("cooked",0.0)))
	var dry := clampf(float(s.get("evaporated_kg",0.0))/maxf(.00001,float(s.get("initial_kg",0.1))),0.0,.55)
	if id in ["carrot","potato","lotus_root","pumpkin"]:
		shrink += .09*set_flesh + .14*dry
	elif id == "mushroom":
		shrink += .065*set_flesh + .22*dry
	elif id in ["onion","zucchini","eggplant"] or id.begins_with("bell_pepper"):
		shrink += .13*set_flesh + .22*dry
	var released := float(s.get("released_kg",0.0))/maxf(.000001,float(s.get("initial_kg",.1)))
	shrink += minf(.11,released*.67)
	var tender := smoothstep(.1,1.3,float(s.get("tender_time",0.0)))
	# A liquid spreads across the cooking surface. Its lost height is not a
	# scale factor on the top-down depth axis. Keep the contact hull usable.
	var width := 1.0-shrink*.42
	var height := 1.0-shrink
	var fluid := smoothstep(.02,.76,phase)
	var deform := Vector2(width+phase*.32,lerpf(height,.83+.12*float(s.spread),fluid))
	match id:
		"shrimp","squid": deform *= Vector2(1.0-.22*tender,1.0+.055*tender)
		"spinach","lettuce","herbs","seaweed": deform *= Vector2(1.0-.14*tender,1.0-.23*tender)
		"bread","noodles": deform *= Vector2.ONE*(1.0+.13*minf(1.0,float(s.get("absorbed_water_kg",0.0))/maxf(.000001,float(s.initial_kg)*.25)))
		"fish","salmon","beef","pork","chicken": deform.x *= 1.0-.085*tender
	return deform.max(Vector2(.42,.28))

static func legacy_heat(s: Dictionary) -> float:
	# Compatibility display: time spent boiling must not label food as burnt.
	return float(s.cooked)*6.0+maxf(float(s.brown[0]),float(s.brown[1]))*7.0+maxf(float(s.char[0]),float(s.char[1]))*17.0

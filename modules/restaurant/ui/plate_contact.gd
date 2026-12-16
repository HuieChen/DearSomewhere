extends RefCounted
## Only the presentation copy moves. Physical portions, photographs and
## recipes continue to use their committed transforms.
const Materials := preload("res://modules/restaurant/domain/material_response.gd")

static func for_food(body: RigidBody2D, broth: bool) -> Dictionary:
	var state: Dictionary = body.get_meta("thermal", {})
	var item: Dictionary = body.get_meta("definition", {})
	var family: String = Materials.profile(item).family
	var soft := maxf(body.get_meta("softness",0.0), state.get("softness",0.0))
	var small := 1.0 - smoothstep(.015,.25,body.mass)
	var coated := float(body.get_meta("surface_sauce", {}).get("volume_ml",0.0)) > 1.0
	if state.get("egg_opened", false): family = "gel"
	if item.get("id") == "noodles" and soft > .25: family = "noodles"
	if body.has_meta("liquid_state"): family = "liquid"
	if family == "hard_root" and soft > .45: family = "soft_produce"
	# Bank, pitch, gain, lift after impact, sideways give and settling time.
	var take: Array
	match family:
		"hard_root","shell","stone","wood","metal": take = ["drop",1.03,-11.0,8.0,1.8,.20]
		"leaf","paper": take = ["stir_dry",1.08,-12.0,2.5,6.0,.29]
		"porous","cloth": take = ["wipe",.94,-16.0,3.5,1.2,.15]
		"gel","rubber": take = ["stir_wet",.87,-14.0,3.5,4.7,.27]
		"protein": take = ["stir_wet",.96,-12.0,1.8,1.0,.13]
		"noodles": take = ["stir_pasta",.95,-11.0,1.2,4.0,.23]
		"liquid","fat": take = ["stir_sauce",1.02,-12.0,0.0,0.0,.22]
		"soft_produce": take = ["stir_wet",1.08,-13.0,1.7,2.6,.16]
		_: take = ["drop_dry",.92,-17.0,4.0,1.8,.17]
	if broth: take = ["stir_water",.96,-15.0,1.4,1.0,.32]
	elif coated: take = ["stir_sauce",.93,-13.0,1.1,1.3,.18]
	return {"family":family, "bank":take[0], "pitch":take[1]*lerpf(.92,1.12,small),
		"db":take[2]-small*3.0, "lift":take[3], "drift":take[4],
		"duration":take[5], "age":0.0, "broth":broth, "coated":coated}

static func offset(touch: Dictionary) -> Vector2:
	var t: float = clampf(touch.age / touch.duration,0.0,1.0)
	var rise := sin(t*PI)*(1.0-t)*1.65
	var side := rise
	if not touch.broth and not touch.coated:
		match touch.family:
			"gel","rubber": side = sin(t*TAU*1.5)*pow(1.0-t,1.5)
			"leaf","paper": side = sin(t*TAU)*(1.0-t)
			"hard_root","stone","shell","wood","metal": rise = absf(sin(t*PI*1.6))*pow(1.0-t,1.4)*1.6
	return Vector2(side*touch.drift,-rise*touch.lift)

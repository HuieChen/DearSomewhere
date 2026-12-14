extends RefCounted
## Two strips on the job application. Recompute the whole strip from the paper,
## never keep a separate answer flag for a sequence of clicks.
const R := 1
const G := 2
const BOTH := R | G
const RAID := ["stall","bell","window","tree"]
const LAST := ["take","pass","bite","split"]

static func panel(place: String, cast: int) -> Dictionary:
	return {"place":place,"cast":cast}

static func start(chapter: int) -> Array:
	if chapter == 0:
		return [panel("stall",BOTH),panel("bell",0),panel("window",0),panel("tree",0)]
	return [panel("take",R),panel("",0),panel("",0),panel("",BOTH)]

static func play(chapter: int, panels: Array, _old_camera: int = -1) -> Dictionary:
	var state := {"lookout":0,"loot":0,"holder":0,"given":0,"eaten":false}
	var frames: Array[Dictionary] = []
	for i in 4:
		var item: Dictionary = panels[i] if i < panels.size() and panels[i] is Dictionary else {}
		var place := str(item.get("place",""))
		if place not in (RAID if chapter == 0 else LAST): place = ""
		var cast := int(item.get("cast",0)) & BOTH
		var action := "no_scene"
		if not place.is_empty():
			action = "waiting" if not cast else (_raid(place,cast,state) if chapter == 0 else _last(place,cast,state))
		frames.append({"place":place,"cast":cast,"action":action,"props":state.duplicate()})
	var won: bool = frames.back().action == ("share" if chapter == 0 else "halves")
	return {"frames":frames,"photo":{},"won":won}

static func _raid(place: String, cast: int, s: Dictionary) -> String:
	match place:
		"stall":return "plan"
		"bell":
			s.lookout=cast
			return "too_many" if cast==BOTH else "ring"
		"window":
			if s.lookout==0:return "watched"
			if int(s.lookout)&cast:return "busy"
			s.loot=cast
			return "stolen"
		"tree":
			if not s.loot:return "empty"
			if not (int(s.loot)&cast):return "absent"
			return "share" if cast==BOTH else "alone"
	return "waiting"

static func _last(place: String, cast: int, s: Dictionary) -> String:
	if s.eaten:return "gone"
	if place=="take":
		if s.holder:return "only_one"
		if cast==BOTH:return "tug"
		s.holder=cast
		return "picked"
	if not s.holder:return "on_table"
	if not (int(s.holder)&cast):return "other_r" if s.holder==R else "other_g"
	match place:
		"pass":
			if cast==BOTH:return "both_here"
			s.given=int(s.given)|cast
			s.holder=BOTH^cast
			if s.given==BOTH:return "returned"
			return "for_g" if cast==R else "for_r"
		"bite":
			s.holder=0
			s.eaten=true
			return "gulp"
		"split":
			if cast!=BOTH:return "alone"
			if s.given!=BOTH:return "early"
			s.holder=0
			s.eaten=true
			return "halves"
	return "waiting"

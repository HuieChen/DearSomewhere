extends RefCounted
## The cutouts are actors on a sheet. Nothing in this script references the town's state.
const R := 1
const G := 2
const BOTH := R | G
const SHIFT := ["post", "hire", "key", "night"]
const LUNCH := ["bag", "beach", "blame", "show"]

static func panel(place: String, cast: int) -> Dictionary:
	return {"place":place, "cast":cast}

# Use the same replay for a changed cast, a swapped scene, undo and loading JSON.
# The photo is the actual exposure, never a second editable copy of the evidence.
static func play(chapter: int, panels: Array, camera: int = -1) -> Dictionary:
	var state := {"aprons":0, "key":0, "mailbag":false, "server":0,
		"bag":0, "eaten":0, "blamed":false, "apology":false}
	var frames: Array[Dictionary] = []
	var exposure := {}
	var places: Array = SHIFT if chapter == 0 else LUNCH
	for i in 4:
		var source: Dictionary = panels[i] if i < panels.size() and panels[i] is Dictionary else {}
		var place := str(source.get("place",""))
		if place not in places: place = ""
		var cast := int(source.get("cast",0)) & BOTH
		var action := "waiting"
		if place.is_empty():
			action = "no_scene"
		elif cast != 0:
			action = _shift(place,cast,state) if chapter == 0 else _lunch(place,cast,state,exposure)
		var frame := {"place":place, "cast":cast, "action":action, "props":state.duplicate()}
		frames.append(frame)
		if chapter == 1 and i == camera:
			exposure = frame
	# An apron and a key alone aren't a reversal. The post scene has to show it.
	var reversal: bool = frames.back().action == "reversal" and state.key == G and state.server == R
	return {"frames":frames, "photo":exposure, "won":reversal if chapter == 0 else state.apology}

static func _shift(place: String, cast: int, s: Dictionary) -> String:
	match place:
		"post":
			if cast != BOTH: return "no_gull" if cast == R else "no_boss"
			s.mailbag = true
			if s.key == G:
				return "reversal" if s.server == R else "no_shift"
			if s.key == R: return "double_boss"
			return "on_duty" if (int(s.aprons) & G) else "letters_only"
		"hire":
			if (int(s.key) & cast) != 0: return "overqualified"
			if s.key != 0: return "owner_away"
			var fresh := cast & ~int(s.aprons)
			s.aprons = int(s.aprons) | cast
			match fresh:
				R: return "small_apron"
				G: return "crooked_hat"
				BOTH: return "two_aprons"
			return "already_hired"
		"key":
			# A nonzero key holder also means the owner is out. Meeting the
			# acting manager at the counter a second time returns the only key.
			if (int(s.key) & cast) != 0:
				s.key = 0
				s.server = 0
				return "key_returned"
			if s.key != 0: return "one_key"
			var candidates := int(s.aprons) & cast
			if candidates == 0: return "unhired"
			if candidates == BOTH: return "tug_of_war"
			s.key = candidates
			return "big_key" if candidates == R else "bell"
		"night":
			if (int(s.key) & cast) == 0: return "one_rag" if cast == BOTH else "empty_counter"
			if cast != BOTH: return "solo"
			s.server = BOTH ^ int(s.key)
			s.aprons = BOTH
			return "wipe" if s.server == R else "dishes"
	return "waiting"

static func _lunch(place: String, cast: int, s: Dictionary, exposure: Dictionary) -> String:
	match place:
		"bag":
			if s.eaten: return "no_refill"
			if s.bag == G: return "delivered"
			if cast == G: return "empty_desk"
			s.bag = G if cast == BOTH else R
			return "handover" if cast == BOTH else "packed"
		"beach":
			if s.eaten: return "crumbs"
			if cast == R: return "alone"
			if s.bag != G: return "no_food"
			s.eaten = R if cast == BOTH else G
			return "bite_r" if cast == BOTH else "bite_g"
		"blame":
			if cast != BOTH: return "no_witness"
			if not s.eaten: return "where"
			if s.blamed: return "again"
			s.blamed = true
			return "accuse" if s.eaten == R else "caught"
		"show":
			if cast != BOTH: return "no_witness"
			if not s.blamed: return "no_accusation"
			match str(exposure.get("action","")):
				"bite_r":
					s.apology = true
					return "sorry"
				"bite_g": return "beak"
				"handover": return "portrait"
				"accuse", "caught": return "glare"
				"": return "no_picture"
			return "no_proof"
	return "waiting"

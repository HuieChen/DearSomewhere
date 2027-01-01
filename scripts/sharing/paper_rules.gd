extends RefCounted
## Values in a snapshot are JSON data. No node, tween, hint, or assisted/verified
## flag can stand in for the actual objects when the post office closes a batch.

const STATES := ["F", "L", "R", "LR", "RL"]
const FOLD := {"F": {"L":"L","R":"R"}, "L":{"R":"LR"}, "R":{"L":"RL"}, "LR":{}, "RL":{}}
const UNFOLD := {"L":"F", "R":"F", "LR":"L", "RL":"R"}
# Indexes are the physical thirds, from the viewer's left to right.
# Looking from behind swaps the available wings, not the printing on a wing.
const FACE := {
	"F":["message","address","signed"], "L":["","cat","signed"],
	"R":["message","repeat",""], "LR":["","repeat",""], "RL":["","cat",""]}
const BACK := {
	"F":["repeat","plain","cat"], "L":["repeat","plain",""],
	"R":["","plain","cat"], "LR":["","plain",""], "RL":["","plain",""]}

# Sleeve B has an orange geometric cover and a Wave imprint. The imprint is
# not the cover. The diameter is a physical constraint, the rest are evidence.
const DISCS := [["wave",17,12], ["night",17,7], ["wave",23,7]]
const CATALOGUE := [["wave",17,12], ["wave",23,7], ["night",17,7]]
const DELIVERY := [
	{"band":"blue", "form":"book"},
	{"band":"blue", "form":"foldout"},
	{"band":"purple", "form":"cards"}]
const OUTSIDE := [{"band":"blue"}, {"form":"foldout"}, {"form":"cards","band":"purple"}]
# The paper band on the last parcel is not proof. Its original label or the
# matching tray copy is needed, even when the other two have been deduced.
const LABEL := "SW-34"
const STUBS := [
	{"via":"shop", "form":"foldout", "ref":"SW-31"},
	{"via":"shop", "form":"booklet", "ref":"SW-32"},
	{"via":"centre", "form":"foldout", "ref":LABEL}]
const HANDOFF := [{"via":"shop"}, {"form":"foldout"}, {"ref":LABEL}]

# All dimensions in drawing units. The cards share the same anchor and
# outline. Both pins must pass through the holes and BOTH tails be retained.
const CARD := [Vector2(445,258), Vector2(745,258), Vector2(1045,258)]
const REST := [Vector2(150,163), Vector2(150,501), Vector2(1350,258)]
const SPACING := [96,64,64]
const HEM := [280,231,280]
const PIN_SPACE := [96,64]
const TAIL := [280,231]
# Crops in atlas.json have their clasp centres at 223/707 and 187/586 of
# the way down. Align both with the holes on the 210 by 300 display card.
const PRINT := [Rect2(2,0,206,280),Rect2(18,21,174,210)]
const ANCHOR := Vector2(105,150)
const MAGNET := 72.0

static func fresh(puzzle:String) -> Dictionary:
	var data := _pieces(puzzle)
	if data.is_empty(): return {}
	data.kind = puzzle
	data.schema = 1
	return data

static func _pieces(puzzle:String) -> Dictionary:
	match puzzle:
		"P04": return {"fold":"F", "back":false, "window":false}
		"P05": return {"disc":[-1,-1,-1], "sleeve":[-1,-1,-1]}
		"P06", "P06b":
			return {"to":[-1,-1,-1], "view":[false,false,false], "proof":0, "copy":false, "checked":0}
		"P07":
			var poses := []
			for point:Vector2 in REST:
				poses.append([int(point.x), int(point.y), 0, false])
			return {"pose":poses}
	return {}

static func panels(data:Dictionary) -> Array:
	return BACK[data.fold] if data.back else FACE[data.fold]

static func _whole(value:Variant, lo:int, hi:int) -> bool:
	return (typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value))
		and value >= lo and value <= hi and int(value) == value)

static func _links(values:Variant) -> bool:
	if not values is Array or values.size() != 3: return false
	var used := 0
	for n:Variant in values:
		if not _whole(n,-1,2): return false
		if int(n) >= 0:
			if used & (1 << int(n)): return false
			used |= 1 << int(n)
	return true

static func valid(puzzle:String, data:Dictionary) -> bool:
	if data.get("kind") != puzzle or not _whole(data.get("schema"),1,1): return false
	var spec := fresh(puzzle)
	if spec.is_empty() or spec.size() != data.size() or not data.has_all(spec.keys()): return false
	match puzzle:
		"P04":
			return data.fold in STATES and data.back is bool and data.window is bool
		"P05":
			if not _links(data.disc) or not _links(data.sleeve): return false
			for i in 3:
				var pocket := int(data.disc[i])
				var jacket := int(data.sleeve[i])
				if pocket >= 0 and DISCS[i][2] != CATALOGUE[pocket][2]: return false
				if jacket >= 0:
					if not _contains(data.disc,i) or CATALOGUE[i][2] != CATALOGUE[jacket][2]: return false
			return true
		"P06", "P06b":
			if not _links(data.to) or not data.view is Array or data.view.size() != 3: return false
			for side:Variant in data.view:
				if not side is bool: return false
			if not data.copy is bool or not _whole(data.proof,0,3) or not _whole(data.checked,0,7):
				return false
			if puzzle == "P06":
				if data.copy or data.proof != 0: return false
			else:
				if data.copy and not (int(data.proof) & 2): return false
				if data.view[2] and not (int(data.proof) & 1): return false
			for i in 3:
				if int(data.checked) & (1 << i):
					if not _matches(puzzle,data,i): return false
			return true
		"P07":
			if not data.pose is Array or data.pose.size() != 3: return false
			for i in 3:
				var pose:Variant = data.pose[i]
				if not pose is Array or pose.size() != 4: return false
				if not _whole(pose[0],0,1500) or not _whole(pose[1],0,680): return false
				if not _whole(pose[2],0,3) or not pose[3] is bool: return false
				if i == 2 and pose[3]: return false
				var at := position_of(pose)
				if constrain(at,int(pose[2])) != at: return false
			var slot := on_card(data.pose[0])
			if position_of(data.pose[0]) == position_of(data.pose[1]): return false
			return slot == -1 or slot != on_card(data.pose[1])
	return false

static func _contains(indices:Array, id:int) -> bool:
	for v in indices:
		if int(v) == id: return true
	return false

# JSON parses numbers as floats. Convert only after range and integrality
# validation so that a fractional card index cannot become another person's.
static func restore(puzzle:String, saved:Dictionary) -> Dictionary:
	if not valid(puzzle,saved): return {}
	var data := saved.duplicate(true)
	data.schema = 1
	for field:String in ["disc","sleeve","to"]:
		if data.has(field):
			for i in 3: data[field][i] = int(data[field][i])
	for field:String in ["checked","proof"]:
		if data.has(field): data[field] = int(data[field])
	if data.has("pose"):
		for row:Array in data.pose:
			for i in 3: row[i] = int(row[i])
	return data

static func position_of(pose:Array) -> Vector2:
	return Vector2(pose[0],pose[1])

static func on_card(pose:Array) -> int:
	return CARD.find(position_of(pose))

static func constrain(at:Vector2, turn:int) -> Vector2:
	var half := ANCHOR if turn % 2 == 0 else Vector2(ANCHOR.y,ANCHOR.x)
	var h := 673 if at.x <= 310 - half.x else 535
	return at.round().clamp(half,Vector2(1500,h)-half)

static func snap(at:Vector2, turn:int) -> Vector2:
	for anchor:Vector2 in CARD:
		if anchor.distance_to(at) <= MAGNET: return anchor
	return constrain(at,turn)

static func holes(spacing:int) -> Array:
	return [Vector2(105 - spacing / 2.0,88), Vector2(105 + spacing / 2.0,88)]

static func _aligned(index:int, pose:Array, card:int) -> String:
	if card < 0: return "loose"
	var angle := int(pose[2]) * PI * 0.5
	var pin := holes(PIN_SPACE[index])
	var sockets := holes(SPACING[card])
	for tip:Vector2 in pin:
		var point := ANCHOR + (tip - ANCHOR).rotated(angle)
		if minf(point.distance_to(sockets[0]),point.distance_to(sockets[1])) > 6.0:
			return "holes"
	if TAIL[index] < HEM[card] - 10: return "short"
	if TAIL[index] > HEM[card] + 10: return "long"
	if pose[3]: return "back"
	return ""

static func _matches(puzzle:String, data:Dictionary, i:int) -> bool:
	var j := int(data.to[i])
	if j < 0 or (puzzle == "P06b" and i == 2 and data.proof == 0): return false
	var item:Dictionary = OUTSIDE[i] if puzzle == "P06" else HANDOFF[i]
	var slip:Dictionary = DELIVERY[j] if puzzle == "P06" else STUBS[j]
	for key:String in item:
		if slip[key] != item[key]: return false
	return true

# Explanations are requested explicitly. No catalogue-match feedback during
# placement. In particular a physically valid but mislabelled record fits.
static func problem(puzzle:String, data:Dictionary, partial:=false) -> String:
	if not valid(puzzle,data): return "damaged"
	match puzzle:
		"P04":
			if data.fold not in ["LR","RL"]: return "wide"
			if not data.window: return "outside"
			if panels(data)[1] != "repeat": return "address"
		"P05":
			if _contains(data.disc,-1): return "inner"
			if _contains(data.sleeve,-1): return "jacket"
			for i in 3:
				var pocket := int(data.disc[i])
				var jacket := int(data.sleeve[pocket])
				if DISCS[i] != CATALOGUE[pocket] or CATALOGUE[pocket] != CATALOGUE[jacket]:
					return "catalogue"
		"P06", "P06b":
			if (data.to[0] == -1 and data.to[1] == -1 and data.to[2] == -1) or (not partial and _contains(data.to,-1)): return "together"
			if puzzle == "P06b" and data.to[2] != -1 and data.proof == 0: return "proof"
			for i in 3:
				if data.to[i] != -1 and not _matches(puzzle,data,i): return "mismatch"
		"P07":
			for index in 2:
				var pose:Array = data.pose[index]
				var issue := _aligned(index,pose,on_card(pose))
				if issue != "": return issue
	return ""

static func can_seal(puzzle:String, saved:Dictionary) -> bool:
	return problem(puzzle,saved) == ""

static func issue(puzzle:String, saved:Dictionary, closing:=false) -> String:
	if not valid(puzzle,saved): return "damaged"
	return problem(puzzle,saved) if closing else ""

static func _record(data:Dictionary, op:String, i:int, j:int) -> String:
	if i not in [0,1,2]: return "invalid"
	match op:
		"unpack":
			var pocket := int(data.disc[i])
			if pocket < 0: return "invalid"
			data.sleeve[pocket] = -1
			data.disc[i] = -1
		"disc":
			if j not in [-1,0,1,2]: return "invalid"
			var old := int(data.disc[i])
			if old >= 0 and data.sleeve[old] != -1: return "take_out"
			if j >= 0:
				if data.sleeve[j] >= 0 or (j in data.disc and old != j): return "occupied"
				if DISCS[i][2] != CATALOGUE[j][2]: return "diameter"
			data.disc[i] = j
		"sleeve":
			if j not in [-1,0,1,2]: return "invalid"
			if j >= 0:
				if i not in data.disc: return "empty"
				if j in data.sleeve and j != data.sleeve[i]: return "occupied"
				if CATALOGUE[i][2] != CATALOGUE[j][2]: return "diameter"
			data.sleeve[i] = j
		_: return "invalid"
	return ""

static func _sort(puzzle:String, data:Dictionary, op:String, i:int, j:int) -> String:
	match op:
		"view":
			if i not in [0,1,2]: return "invalid"
			data.view[i] = not data.view[i]
			if i == 2 and puzzle == "P06b": data.proof = int(data.proof) | 1
		"copy":
			if puzzle != "P06b": return "invalid"
			data.copy = not data.copy
			data.proof = int(data.proof) | 2
		"link":
			if i not in [0,1,2] or j not in [-1,0,1,2]: return "invalid"
			if data.to[i] == j: return ""
			var other:int = data.to.find(j)
			if j >= 0 and other != -1 and other != i:
				data.to[other] = data.to[i]
				data.checked = int(data.checked) & ~(1 << other)
			data.to[i] = j
			data.checked = int(data.checked) & ~(1 << i)
		"check":
			var issue := problem(puzzle,data,true)
			if issue != "": return issue
			for k in 3:
				if data.to[k] >= 0: data.checked = int(data.checked) | (1 << k)
		_: return "invalid"
	return ""

static func _pin(data:Dictionary, op:String, i:int, j:int, at:Vector2) -> String:
	if i not in [0,1,2]: return "invalid"
	var pose:Array = data.pose[i]
	var next := position_of(pose)
	match op:
		"place":
			if j not in [-1,0,1,2]: return "invalid"
			next = CARD[j] if j >= 0 else snap(at,int(pose[2]))
			if i == 2 and j < 0:
				for other in 2:
					var badge := position_of(data.pose[other])
					if badge.distance_to(at) <= MAGNET:
						next = constrain(badge,int(pose[2]))
						break
		"home": next = REST[i]
		"rotate":
			pose[2] = (int(pose[2]) + 1) % 4
			next = constrain(next,int(pose[2]))
		"flip":
			if i == 2: return "invalid"
			pose[3] = not pose[3]
		_: return "invalid"
	pose[0] = int(next.x)
	pose[1] = int(next.y)
	if i != 2 and next == position_of(data.pose[1-i]): return "occupied"
	return ""

# A move produces a fresh copy, including nested data, so failed actions and
# undo never mutate the source. The UI and Mossner both use these operations.
static func move(puzzle:String, saved:Dictionary, op:String, i:=-1, j:=-1, at:=Vector2.ZERO) -> Dictionary:
	var data := restore(puzzle,saved)
	if data.is_empty(): return {"state":saved, "error":"damaged"}
	var error := ""
	match puzzle:
		"P04":
			match op:
				"L","R":
					if data.window: error = "lift"
					elif data.back: error = "face"
					elif FOLD[data.fold].has(op): data.fold = FOLD[data.fold][op]
					else: error = "invalid"
				"open":
					if data.window: error = "lift"
					elif UNFOLD.has(data.fold): data.fold = UNFOLD[data.fold]
					else: error = "invalid"
				"flip":
					if data.window: error = "lift"
					else: data.back = not data.back
				"window": data.window = not data.window
				_: error = "invalid"
		"P05": error = _record(data,op,i,j)
		"P06","P06b": error = _sort(puzzle,data,op,i,j)
		"P07": error = _pin(data,op,i,j,at)
	if error != "": return {"state":saved,"error":error}
	if not valid(puzzle,data): return {"state":saved,"error":"invalid"}
	return {"state":data, "error":""}

# At most six assignments. Check them against observed facts and measured
# apertures, never against hidden solved coordinates on the player's desk.
static func solution(puzzle:String) -> Dictionary:
	var start := fresh(puzzle)
	if puzzle == "P04":
		for a:String in ["R","L"]:
			var trial:Dictionary = move(puzzle,start,a).state
			trial = move(puzzle,trial,"R" if a == "L" else "L").state
			trial = move(puzzle,trial,"window").state
			if can_seal(puzzle,trial): return trial
	elif puzzle == "P07":
		for a in 3:
			for b in 3:
				var trial:Dictionary = move(puzzle,start,"place",0,a).state
				trial = move(puzzle,trial,"place",1,b).state
				if can_seal(puzzle,trial): return trial
	else:
		for order:Array in [[1,2,0],[2,1,0],[2,0,1],[0,2,1],[1,0,2],[0,1,2]]:
			var trial:Dictionary = start
			if puzzle == "P06b": trial = move(puzzle,trial,"copy").state
			for i in 3:
				var j := int(order[i])
				if puzzle == "P05":
					trial = move(puzzle,trial,"disc",i,j).state
					trial = move(puzzle,trial,"sleeve",j,j).state
				else:
					trial = move(puzzle,trial,"link",i,j).state
			if can_seal(puzzle,trial): return trial
	return {}

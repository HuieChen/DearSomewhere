extends RefCounted
## A read-only projection of the postal receipt. Box interiors, item bounds and
## heights are in cm. The same object keeps its size however many parcels leave.
const Week := preload("res://scripts/sharing/week.gd")
const Rules := preload("res://scripts/sharing/parcel_rules.gd")

# Width, depth, height in the packed state, before turning the artwork.
const SIZE := {
	"sheathed":[24,6,4], "sword_base":[10,5,3], "sword_card":[6,4,1],
	"reading_book":[14,21,3], "mountain":[12,18,3], "fish_book":[10,15,2],
	"bookmark":[4,13,1], "tassel":[4,13,1], "reading_cards":[19,12,3],
	"memo":[11,16,2], "sketchbook":[15,21,2], "tote":[19,22,2], "tote_folded":[10,22,4],
	"art_card":[10,10,1], "corn":[6,6,9], "beans":[7,7,10], "tomatoes":[8,8,11],
	"treat_a":[12,11,4], "treat_b":[14,7,4], "treat_c":[12,10,4], "treat_d":[7,13,4],
	"food":[15,20,2], "fries":[10,14,8], "bread":[16,10,8],
	"pads":[12,10,6], "pencil_case":[8,18,4], "tissues":[8,8,3],
	"towel":[18,14,5], "towel_folded":[9,14,10], "toothbrush":[5,19,2],
	"portrait":[10,15,1], "clip":[4,3,1], "clip_blue":[4,3,1],
	"folded_hat":[17,14,5], "socks":[10,14,4], "winter_socks":[10,14,5],
	"sleeve_wave":[33,33,1], "sleeve_lamp":[33,33,1], "padding":[11,33,1],
	"sleeve_night":[19,19,1], "sleeve_orange":[19,19,1],
	"stickers":[11,10,1], "fables":[12,18,3], "folded_chart":[15,10,1],
	"star_card":[15,10,1], "planner":[13,19,3], "tape":[5,5,2],
	"pouch":[30,18,6], "badge_case":[9,20,6], "board_game":[22,16,6],
	"novel":[12,18,3], "fashion":[15,20,2], "tampons":[6,10,5], "cups":[8,8,8],
	"gomoku":[15,15,5], "pencils":[17,11,2], "toy":[8,6,6], "puzzle":[6,6,6],
	"shell":[4,3,2], "stone":[3,2,2], "acrylic":[3,3,1], "card":[10,14,1],
	"collage":[15,20,1], "cat":[10,15,1], "drawing":[10,14,1], "scroll":[5,14,5]
}
const CARTONS := {
	"reading_room":[26,22,10], "workshop":[27,22,10], "activity":[32,22,12],
	"pantry":[24,18,14], "supply":[30,24,16], "music":[44,33,4], "kitchen":[18,16,10]
}
const PITCH := {"P01":11, "P02":6, "P03":9, "P08":11}
const CLEARANCE := {"P01":9, "P02":6, "P03":12, "P08":10}
const DESTINATION := {
	"reading":"reading_room", "art":"activity", "display":"activity",
	"essentials":"supply", "activities":"activity", "music":"music"
}
# Only these positions on the packing table represent a receipt line directly.
# Other pieces (backing cards, supplied stationery, edge guards) stay visible.
const TICKETS := {
	"P01":{"reading_book":"G02/reading_book/0"},
	"P02":{"sheath":"G01/sheath/0", "sword_base":"G01/sword_base/0"},
	"P03":{"pads":"G19/pads/0", "pencil_case":"G09/pencil_case/0",
		"towel":"G09/towel/0", "toothbrush":"G09/toothbrush/0"},
	"P08":{"record":"G06/disc_lamp/0", "reading_book":"G17/novel/0",
		"board_game":"G08/board_game/0", "badge":"G04/badge2/0"}
}
const POUCH := ["G04/rosette_rae/0","G04/phone/0","G04/star/0","G05/rosette_nao/0","G05/purple_star/0"]
const FACES := {
	"G02/reading_book/1":"mountain", "G02/reading_book/2":"fish_book", "G02/bookmark/1":"tassel",
	"G07/food_pack/0":"treat_a", "G07/food_pack/1":"treat_b",
	"G07/food_pack/2":"treat_c", "G07/food_pack/3":"treat_d",
	"G18/clip/1":"clip_blue", "G18/socks/1":"winter_socks"
}

static func _face(row: Dictionary) -> String:
	var id: String = row.item_id
	if id.begins_with("disc_"):
		return id.replace("disc_", "sleeve_")
	match id:
		"sheath": return "sheathed"
		"badge", "badge2": return "badge_case"
		"hat": return "folded_hat"
		"towel": return "towel_folded"
	return FACES.get(row.instance_id, id)

static func _box(shelf: String, size: Array) -> Dictionary:
	return {"shelf":shelf, "width":size[0], "depth":size[1], "height":size[2], "layers":[]}

static func _piece(id: String, ticket: String, pending: Dictionary, shelf: String) -> Dictionary:
	var size: Array = SIZE[id]
	if not ticket.is_empty():
		shelf = pending[ticket].recipient_id
		pending.erase(ticket)
	var inside: Array[String] = []
	if id in ["sheathed", "pouch"]:
		for part: String in POUCH if id == "pouch" else ["G01/sword/0"]:
			if pending.erase(part):
				inside.append(part)
	return {"id":id, "instance":ticket, "inside":inside, "shelf":shelf,
		"rect":Rect2(0,0,size[0],size[1]), "height":size[2], "turn":0, "angle":0}

static func _on_tray(box: Dictionary, item: Dictionary, pose: Dictionary, span: Vector2i, pitch: int) -> void:
	var level := Rules.level(pose.parent)
	while box.layers.size() < level:
		box.layers.append([])
	var center := (Vector2(pose.x, pose.y) + Vector2(span) * 0.5) * pitch
	var turns := posmod(int(pose.turn) - int(item.id == "pouch"), 4)
	item.angle = turns * 90
	item.turn = turns % 2
	var size: Vector2 = item.rect.size
	if item.turn == 1:
		size = Vector2(size.y, size.x)
	item.rect = Rect2(center - size * 0.5, size)
	box.layers[level - 1].append(item)

static func _hand_packed(data: Dictionary, pending: Dictionary, out: Array[Dictionary]) -> void:
	var kind: String = data.kind
	var pitch: int = PITCH[kind]
	for base: String in Rules.BOXES[kind]:
		var box := {}
		for id: String in Rules.MANIFEST[kind]:
			var pose: Dictionary = data.items[id]
			if Rules.base_box(pose.parent) != base:
				continue
			if box.is_empty():
				var floor_size := Rules.floor_size(kind, base) * pitch
				box = _box(DESTINATION[Rules.group(kind, id)], [floor_size.x, floor_size.y, CLEARANCE[kind]])
				box.kind = kind
				box.parent = base
				out.append(box)
			var ticket: String = TICKETS[kind].get(id, "")
			var face := Rules.art_id(id, pose)
			if not ticket.is_empty() and id != "towel":
				face = _face(pending[ticket])
			_on_tray(box, _piece(face, ticket, pending, box.shelf), pose, Rules.size_of(id, pose), pitch)
		if kind == "P01":
			for row: Dictionary in pending.values():
				if row.has("slot") and Rules.base_box(row.slot.parent) == base:
					var span := Vector2i(1,2) if row.slot.turn == 0 else Vector2i(2,1)
					_on_tray(box, _piece(_face(row), row.instance_id, pending, box.shelf), row.slot, span, pitch)
					break

static func _free(layer: Array, rect: Rect2) -> bool:
	for other: Dictionary in layer:
		if rect.intersects(other.rect):
			return false
	return true

# Try existing corners, then a new tray. Each tray costs its thickest article.
# Player cartons never enter this search. Hot food travels in separate bags.
static func _add(box: Dictionary, item: Dictionary) -> bool:
	if box.shelf == "kitchen":
		return false
	var count := 0
	var used := 0
	var heights := [0,0,0]
	for n in box.layers.size():
		for other: Dictionary in box.layers[n]:
			count += 1 + other.inside.size()
			heights[n] = maxi(heights[n], other.height)
		used += int(heights[n])
	if count + 1 + item.inside.size() > 8:
		return false
	for n in mini(box.layers.size() + 1, 3):
		if used - int(heights[n]) + maxi(heights[n], item.height) > box.height:
			continue
		var layer: Array = box.layers[n] if n < box.layers.size() else []
		var xs := [0]
		var ys := [0]
		for other: Dictionary in layer:
			xs.append(other.rect.end.x)
			ys.append(other.rect.end.y)
		xs.sort()
		ys.sort()
		for turn in 2:
			var size: Vector2 = item.rect.size
			if turn == 1:
				size = Vector2(size.y, size.x)
			for y in ys:
				for x in xs:
					var rect := Rect2(Vector2(x,y), size)
					if rect.end.x <= box.width and rect.end.y <= box.depth and _free(layer, rect):
						if layer.is_empty():
							box.layers.append(layer)
						item.rect = rect
						item.turn = turn
						item.angle = turn * 90
						layer.append(item)
						return true
	return false

static func plan(w: Dictionary, day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if day < 1 or day > 5:
		return out
	var receipt: Dictionary = w.ledger.get(str(day), {})
	# Before the first placement there is no P01 outer pocket yet.
	var source := w if w.drafts.has("P01") else {"drafts":{"P01":{}}}
	var rows: Array = receipt.items if receipt.has("items") else Week._contents(source, day, w.packed)
	var pending := {}
	for row: Dictionary in rows:
		pending[row.instance_id] = row
	for kind: String in Week.TASKS[day]:
		if kind in Rules.BOXES:
			var data: Dictionary = w.drafts.get(kind, {})
			if Rules.can_seal(kind, data):
				_hand_packed(data, pending, out)
	var autos: Array[Dictionary] = []
	var album := {}
	for ticket: String in pending.keys():
		if not pending.has(ticket) or ticket == "G01/sword/0":
			continue
		var row: Dictionary = pending[ticket]
		var in_pouch := ticket in POUCH
		var item := _piece("pouch" if in_pouch else _face(row), "" if in_pouch else ticket, pending, row.recipient_id)
		if item.shelf == "music":
			# One sleeve per tray, flush against the supported edge.
			if album.is_empty():
				album = _box("music", CARTONS.music)
				autos.append(album)
			var pad := _piece("padding", "", pending, "music")
			pad.rect.position.x = 33
			item.rect.position = Vector2(33 - item.rect.size.x, (33 - item.rect.size.y) / 2.0)
			album.layers.append([item,pad])
			continue
		var fitted := false
		for box: Dictionary in autos:
			if item.shelf == box.shelf and _add(box, item):
				fitted = true
				break
		if not fitted:
			var box := _box(item.shelf, CARTONS[item.shelf])
			box.layers.append([item])
			autos.append(box)
	out.append_array(autos)
	return out

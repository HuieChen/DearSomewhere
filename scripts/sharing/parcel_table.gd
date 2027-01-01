extends Control

## The desk supplies title, history, confirmation and the shared status slip.
## A gesture owns only a preview. There is no partially persisted drag.
signal hint(zh: String, en_text: String)
signal changed(data: Dictionary)
signal cue(kind: String)

const Rules := preload("res://scripts/sharing/parcel_rules.gd")
const Art := preload("res://scripts/sharing/art.gd")
const UI := preload("res://scripts/ui/paper_ui.gd")
const Carton := preload("res://scripts/campaign/gift_parcel.gd")

const TRAY := Rect2(21, 52, 416, 488)
const FOOD := Rect2(1122, 174, 340, 270)
const FOOD_PRINTS := ["treat_a", "treat_b", "treat_c", "treat_d"]
const DRAG_DISTANCE := 6.0
const NAMES := {
	"reading_book": ["书册", "Book"],
	"reading_cards": ["盒装阅读卡", "Reading cards"],
	"memo": ["便签", "Notepad"],
	"sketchbook": ["绘画本", "Sketchbook"],
	"tote": ["布袋", "Tote bag"],
	"tote_folded": ["折好的布袋", "Folded tote"],
	"art_card": ["画材卡", "Art card"],
	"sword": ["收藏模型", "Model sword"],
	"sheath": ["剑鞘", "Scabbard"],
	"together": ["入鞘的模型", "Sheathed model"],
	"sword_base": ["展示底座", "Display stand"],
	"sword_card": ["说明卡", "Display card"],
	"pads": ["卫生巾", "Sealed pads"],
	"pencil_case": ["铅笔盒", "Pencil case"],
	"tissues": ["纸巾", "Tissues"],
	"towel": ["毛巾", "Towel"],
	"towel_folded": ["叠好的毛巾", "Folded towel"],
	"toothbrush": ["牙刷盒", "Boxed toothbrush"],
	"record": ["唱片", "Record"],
	"padding": ["护边垫", "Edge pad"],
	"board_game": ["桌游", "Board game"],
	"pouch": ["装有饰品的布袋", "Accessory pouch"],
	"badge": ["徽章背板", "Mounted badge"],
	"badge_case": ["徽章保护盒", "Badge case"]
}
const LABELS := {
	"reading": ["阅读室", "Reading room"],
	"art": ["活动室 · 画材", "Art supplies"],
	"display": ["活动室 · 展示", "Activity room · Display"],
	"essentials": ["生活用品", "Essentials"],
	"music": ["唱片架", "Record shelf"],
	"activities": ["活动室", "Activity room"],
	"mixed": ["分区不同", "Mixed destinations"],
	"empty": ["空箱", "Empty box"]
}
const NOTES := {
	"P01": ["阅读室和活动室的东西要分箱。", "Pack the reading room and art supplies separately."],
	"P02": ["模型可以取下，底座另放。", "The model comes out. Pack the stand separately."],
	"P03": ["食品已经分装好。生活用品放在一起。", "The food is packed. Keep the essentials together."],
	"P08": ["唱片套有一边没垫。其余几件另装一箱。", "One edge of the sleeve needs padding. The rest go in a separate box."]
}
const OBSTACLES := {
	"overhang": ["边上露出来了。", "It sticks out over the edge."],
	"overlap": ["这里放不下。", "It won’t fit here."],
	"lid": ["箱盖还合不上。", "The lid won’t close yet."],
	"mixed": ["同一箱里有两处地方要收的东西。", "These items are going to different places."],
	"weight": ["这箱太重了。", "This box is too heavy."],
	"tray": ["托盘上还有东西。", "There are still things on the tray."],
	"mouth": ["剑尖没对着鞘口。", "The tip isn’t lined up with the opening."],
	"loose": ["模型还没收进鞘里。", "The model is still out of its scabbard."],
	"case": ["彩带露在外面了。", "The ribbons are still exposed."],
	"gap": ["这里还缺一块保护垫。", "This side needs some padding."],
	"food": ["食品已经单独装好了。", "The food is packed separately."],
	"manifest": ["摆放记录有出入。重摆前请先留好原记录。", "The packing slip doesn’t match. Keep a copy before resetting."],
	"outside": ["放回托盘，或放进箱子里。", "Set it on the tray or in a box."],
	"nested": ["模型还在鞘里。", "The model is still in its scabbard."],
	"fixed": ["这件不能折。", "This one doesn’t fold."]
}
const DELTA := {
	KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT,
	KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN
}

# The loose and folded pictures are different pieces of artwork. Only the
# turning half of the loose picture foreshortens as the second face rolls over.
class ParcelPiece extends Control:
	var flat: Texture2D
	var compact: Texture2D
	var model: Texture2D
	var assembled: Texture2D
	var face := ""
	var base := Vector2.ONE
	var angle := 0.0
	var folded := 0.0
	var insertion := 0.0
	var lift := 0.0
	var preview := false
	var selected := false
	var on_tray := false
	var lining := UI.label_stock(Color("92c5b1", 0.73), Vector2.ZERO)
	var movement: Tween

	func stop_motion() -> void:
		if movement and movement.is_valid():
			movement.kill()
		movement = null

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		if not flat:
			return
		var center := size * 0.5
		var depth := 1.0 + lift * 6.0
		if selected or preview:
			# Thin objects still need their whole packing space. Slip a sheet
			# of the counter's paper underneath to show exactly how much.
			var sheet := Vector2(base.x * (1.0 - folded * 0.5), base.y)
			draw_set_transform(center, angle)
			draw_style_box(lining, Rect2(-sheet * 0.5, sheet).grow(5.0 if on_tray else 1.0))
		if not preview:
			_paint(Color("382218", 0.24 - lift * 0.08), center + Vector2(1.0 + depth * 0.25, depth + 2.0))
		_paint(Color.WHITE, center + Vector2(0, -lift * 3.0))
		draw_set_transform(Vector2.ZERO)

	func _fit(texture: Texture2D, bounds: Rect2) -> Rect2:
		var fit := minf(bounds.size.x / texture.get_width(), bounds.size.y / texture.get_height())
		var span := texture.get_size() * fit
		return Rect2(bounds.get_center() - span * 0.5, span)

	# All hit testing is relative to the current pose, including a returning
	# parcel mid-tween. Do not fetch alpha data from the GPU on pointer motion.
	func on_table(local: Vector2) -> Vector2:
		return get_rect().get_center() + Vector2(0, -lift * 3.0) + local.rotated(angle)

	func on_item(at: Vector2) -> Vector2:
		return (at - on_table(Vector2.ZERO)).rotated(-angle)

	func grip_at(at: Vector2, turn: int) -> Vector2:
		# Re-grabbing a partial turn should keep the same part under the hand
		# as the item settles into its final quarter turn.
		var sheet := Vector2(base.x * (1.0 - folded * 0.5), base.y)
		var point := (on_item(at) / sheet).rotated(turn * PI * 0.5)
		return (point + Vector2(0.5, 0.5)).clamp(Vector2.ZERO, Vector2.ONE)

	func _sleeve() -> Rect2:
		# The assembled print includes the handle. Its scabbard runs from
		# the gold rim at 1/4 to the right edge of the same backing card.
		if not assembled:
			return _fit(flat, Rect2(-base * 0.5, base))
		var canvas := _fit(assembled, Rect2(-base * 0.5, base))
		var span := flat.get_size() * (canvas.size.x / assembled.get_width())
		return Rect2(Vector2(canvas.end.x - span.x, -span.y * 0.5), span)

	func print_rect() -> Rect2:
		var outer := Rect2(-base * 0.5, base)
		if model:
			return _fit(assembled, outer) if insertion >= 0.999 and assembled else _sleeve()
		if compact and folded >= 0.5:
			var half := base * Vector2(0.5, 1.0)
			return _fit(compact, Rect2(-half * 0.5, half))
		if face == "pouch":
			# Zipper runs across the long side of the 2 by 3 pouch.
			var span := _fit(flat, Rect2(Vector2.ZERO, Vector2(base.y, base.x))).size
			span = Vector2(span.y, span.x)
			return Rect2(-span * 0.5, span)
		return _fit(flat, outer)

	func grip_distance(at: Vector2) -> float:
		var r := print_rect()
		var point := on_item(at)
		var uv := (point - r.position) / r.size
		# The sword guard and stand prongs are taller than the blade and
		# plinth. Empty space between them isn't a second handle.
		if face == "sword" and (uv.x < 0.23 or uv.x > 0.37):
			r.position.y += r.size.y * 0.24
			r.size.y *= 0.53
		elif face == "sword_base" and (uv.x < 0.13 or uv.x > 0.88 or (uv.x > 0.32 and uv.x < 0.69)):
			r.position.y += r.size.y * 0.36
			r.size.y *= 0.64
		return point.distance_to(point.clamp(r.position, r.end))

	func _paint(ink: Color, center: Vector2) -> void:
		draw_set_transform(center, angle)
		var outer := Rect2(-base * 0.5, base)
		if face == "pouch":
			var span := print_rect().size
			var paper := Vector2(span.y, span.x)
			draw_set_transform(center, angle - PI * 0.5)
			draw_texture_rect(flat, Rect2(-paper * 0.5, paper), false, ink)
			return
		if model:
			if insertion >= 0.999 and assembled:
				draw_texture_rect(assembled, _fit(assembled, outer), false, ink)
				return
			# The sword passes *behind* the mouth. The handle remains visible
			# after insertion, and the cardboard support takes the same space.
			var cover := _sleeve()
			if insertion > 0.001 and assembled:
				var extent := _fit(assembled, outer)
				var span := model.get_size() * (extent.size.x / assembled.get_width())
				var left := lerpf(cover.position.x - span.x, extent.position.x, insertion)
				var blade := Rect2(Vector2(left, -span.y * 0.5), span)
				var fraction := clampf((cover.position.x + base.x * 0.03 - blade.position.x) / blade.size.x, 0, 1)
				blade.size.x *= fraction
				draw_texture_rect_region(model, blade, Rect2(Vector2.ZERO, model.get_size() * Vector2(fraction, 1)), ink)
			draw_texture_rect(flat, cover, false, ink)
			return
		if not compact or folded <= 0.001:
			draw_texture_rect(flat, _fit(flat, outer), false, ink)
			return
		var half := base * Vector2(0.5, 1.0)
		if folded >= 0.999:
			_draw_compact(Rect2(-half * 0.5, half), center, ink, 1.0)
			return
		if face == "badge":
			# Slide the rigid backing into its sleeve on edge. The ribbon is
			# never folded with the soft goods.
			var behind := _fit(flat, outer)
			var exposed := 1.0 - folded
			behind.size.y *= exposed
			draw_texture_rect_region(flat, behind, Rect2(Vector2.ZERO, flat.get_size() * Vector2(1.0, exposed)), ink)
			var sleeve := _fit(compact, Rect2(-half * 0.5, half))
			sleeve.position.y += (1.0 - folded) * half.y * 0.20
			draw_texture_rect(compact, sleeve, false, Color(ink, ink.a * folded))
			return
		var base_rect := _fit(flat, outer)
		base_rect.position.x += folded * half.x * 0.5
		base_rect.size.x *= 0.5
		var uv := Rect2(Vector2.ZERO, flat.get_size() * Vector2(0.5, 1))
		draw_texture_rect_region(flat, base_rect, uv, ink)
		var fold_width := cos(folded * PI)
		if fold_width > 0.0:
			var right := Rect2(Vector2(base_rect.end.x, base_rect.position.y), base_rect.size * Vector2(fold_width, 1))
			uv.position.x = uv.size.x
			draw_texture_rect_region(flat, right, uv, ink)
		elif fold_width < 0.0:
			var flap := Rect2(Vector2(base_rect.end.x - half.x, -half.y * 0.5), half)
			_draw_compact(flap, center, ink, -fold_width)

	func _draw_compact(bounds: Rect2, center: Vector2, ink: Color, reveal: float) -> void:
		# The folded goods in the atlas already face up, matching a 1×2 footprint.
		var panel := _fit(compact, Rect2(-bounds.size * 0.5, bounds.size))
		var shift := bounds.get_center() + Vector2(bounds.size.x * (1.0 - reveal) * 0.5, 0)
		draw_set_transform(center + shift.rotated(angle), angle, Vector2(reveal, 1))
		draw_texture_rect(compact, panel, false, ink)

	func pose_at(rect: Rect2, art_size: Vector2, radians: float, fold: float, sheathed: float, raised: float, duration: float = 0.0) -> void:
		stop_motion()
		var at := get_rect()
		if duration <= 0.0 or not visible or not at.has_area():
			position = rect.position
			size = rect.size
			base = art_size
			angle = radians
			folded = fold
			insertion = sheathed
			lift = raised
			queue_redraw()
			return
		var initial := [at.get_center(), at.size, base, angle, folded, insertion, lift]
		var goal := [rect.get_center(), rect.size, art_size, radians, fold, sheathed, raised]
		movement = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		movement.tween_method(_interpolate.bind(initial, goal), 0.0, 1.0, duration)

	func _interpolate(t: float, initial: Array, goal: Array) -> void:
		size = initial[1].lerp(goal[1], t)
		position = initial[0].lerp(goal[0], t) - size * 0.5
		base = initial[2].lerp(goal[2], t)
		angle = lerp_angle(initial[3], goal[3], t)
		folded = lerpf(initial[4], goal[4], t)
		insertion = lerpf(initial[5], goal[5], t)
		lift = lerpf(initial[6], goal[6], t)
		queue_redraw()

var _kind := ""
var _english := false
var _data: Dictionary
var _unit := 1.0
var _boxes := {}
var _tags := {}
var _slots := {}
var _pieces := {}
var _active := ""
var _hover := ""
var _pointer := Vector2.ZERO
var _grip := Vector2(0.5, 0.5)
var _press_at := Vector2.ZERO
var _pressed := false
var _dragging := false
var _aiming := false
var _keyboard := false
var _target_box := ""
var _cell := Vector2i.ZERO
var _turn := 0
var _preview: ParcelPiece
var _identity: Label
var _legend: Label
var _rotate: Button
var _modify: Button
var _return: Button
var _empty: Label

func setup(puzzle: String, en: bool, saved: Dictionary) -> void:
	_kind = puzzle
	_english = en
	size = Vector2(1500, 680)
	_data = Rules.fresh(_kind) if saved.is_empty() else Rules.restore(_kind, saved)
	if _data.is_empty():
		_data = saved.duplicate(true)
		_warn("manifest")
		return
	name = "ParcelTable"
	# The surrounding desk owns Return/Esc when nothing is carried.
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	visibility_changed.connect(_on_visibility)
	focus_exited.connect(_on_focus_out)
	_build_floor()
	_plan_tray()
	_preview = ParcelPiece.new()
	_preview.name = "DropFootprint"
	_preview.preview = true
	_preview.hide()
	add_child(_preview)
	for id: String in Rules.MANIFEST[_kind]:
		var piece := ParcelPiece.new()
		piece.name = "Parcel_" + id
		var face_id: String = "badge2" if id == "badge" else id
		if _kind == "P08" and id == "reading_book": face_id = "novel"
		piece.flat = Art.texture(face_id)
		piece.face = id
		if id == "sheath":
			piece.model = Art.texture("sword")
			piece.assembled = Art.texture("sword_sheathed")
		if Rules.FORMS.has(id):
			piece.compact = Art.texture(Rules.art_id(id, {"form": Rules.FORMS[id]}))
		add_child(piece)
		_pieces[id] = piece
	_build_tools()
	_active = _visible_ids()[0]
	_sync()
	_note()
	grab_focus()

func snapshot() -> Dictionary:
	return _data.duplicate(true)

func ready_to_seal() -> bool:
	return not (_dragging or _keyboard or _pressed) and Rules.can_seal(_kind, _data)

func assist() -> void:
	if _pieces.is_empty():
		_warn("manifest")
		return
	cancel_drag()
	if Rules.can_seal(_kind, _data):
		_note()
		return
	var packed := Rules.solution(_kind)
	if not Rules.can_seal(_kind, packed):
		_warn("manifest")
		return
	_data = packed
	_active = _visible_ids()[0]
	_commit("paper_stop", 0.22)

func explain() -> void:
	if cancel_drag():
		return
	var issue := Rules.issue(_kind, _data, true)
	if issue.is_empty():
		_note()
	else:
		_warn(issue)

func _text(zh: String, en: String) -> String:
	return en if _english else zh

func _note() -> void:
	var text: Array = NOTES[_kind]
	if Rules.can_seal(_kind, _data):
		hint.emit("可以封箱。", "Ready to seal.")
	else:
		hint.emit(text[0], text[1])

func _warn(reason: String) -> void:
	var text: Array = OBSTACLES.get(reason, OBSTACLES.outside)
	hint.emit(text[0], text[1])

func _caption(node: Node, value: String, rect: Rect2, points: int = 24) -> Label:
	var label := UI.paper_heading(node, value, rect, points)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.contain_caption(label)
	label.add_theme_stylebox_override("normal", UI.label_stock(Color("f3e0be"), Vector2(8, 3)))
	label.size = rect.size
	_fit_slip(label, points)
	return label

func _carton(rect: Rect2, label: String) -> Control:
	var tray := Control.new()
	tray.name = label
	tray.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(tray, self, rect.grow(8.0))
	UI.paper_shadow(tray, tray.size, 0.7)
	Carton.packing_tray(tray, true)
	Carton.gift_lining(tray)
	Carton.packing_front(tray)
	# Keep the lip in the local layer so a lifted item is always in front.
	tray.get_node("BoxFrontWall").z_index = 0
	return tray

func _build_floor() -> void:
	var tray := Control.new()
	tray.name = "DonationTray"
	tray.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(tray, self, TRAY)
	UI.paper_shadow(tray, tray.size, 0.7)
	Carton.packing_tray(tray)
	Carton.gift_lining(tray)
	Carton.packing_front(tray)
	tray.get_node("BoxFrontWall").z_index = 0
	var ticket := _caption(self, _text("捐赠托盘", "Donation tray"), Rect2(92, 16, 274, 51))
	ticket.name = "DonationLabel"
	ticket.rotation = -0.022
	_empty = _caption(self, "", Rect2(62, 261, 340, 68))
	_empty.name = "PackingStatus"
	match _kind:
		"P01":
			_unit = 125.0
			_boxes = {"a": Rect2(501, 109, 375, 375), "b": Rect2(947, 109, 500, 375)}
		"P02":
			_unit = 184.0
			_boxes = {"a": Rect2(597, 127, 736, 368)}
		"P03":
			_unit = 138.0
			_boxes = {"a": Rect2(505, 87, 552, 414)}
		"P08":
			_unit = 110.0
			_boxes = {"a": Rect2(507, 66, 440, 440), "b": Rect2(1010, 176, 440, 330)}
	for box: String in _boxes:
		var bounds: Rect2 = _boxes[box]
		var floor_panel := _carton(bounds, "Carton_" + box)
		var extent := Rules.floor_size(_kind, box)
		# Short pieces of the counter's painted band mark the pitch along two
		# edges, without drawing a spreadsheet on the tissue.
		for x in range(1, extent.x):
			Carton.swatch(floor_panel, Rect2(x * _unit + 5, 0, 6, 9), Carton.BAND)
		for y in range(1, extent.y):
			Carton.swatch(floor_panel, Rect2(0, y * _unit + 5, 9, 6), Carton.BAND)
		var width := minf(394.0, bounds.size.x)
		var slip := _caption(self, "", Rect2(bounds.get_center().x - width * 0.5, bounds.end.y + 9, width, 53))
		slip.name = "BoxTag_" + box
		slip.rotation = 0.008 if box == "a" else -0.009
		_tags[box] = slip
	if _kind == "P03":
		var food_box := _carton(FOOD, "FoodAlreadyPacked")
		# G07 is one shipment of four sealed food_pack items. These are
		# individual wrappers, not four extra entries in the player's bag.
		for i in FOOD_PRINTS.size():
			var wrapper: String = FOOD_PRINTS[i]
			var food := TextureRect.new()
			food.name = wrapper
			food.texture = Art.texture(wrapper)
			food.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			food.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			food.mouse_filter = MOUSE_FILTER_IGNORE
			UI.place(food, food_box, Rect2(28 + 155 * (i % 2), 14 + 132 * floori(i / 2.0), 143, 125))
		_caption(self, _text("食品 · 已分箱", "Food · Packed separately"), Rect2(1115, 462, 356, 54))

# Reserve silhouettes for the largest physically allowed turn. Picking up one
# object never shuffles the other pieces, and putting it back is lossless.
func _plan_tray() -> void:
	match _kind:
		"P01":
			_column(132, ["reading_book", "reading_cards", "memo"], 64)
			_column(326, ["sketchbook", "tote", "art_card"], 64)
		"P02":
			_slots = {
				"sword": Rect2(44, 80, 370, 152),
				"sheath": Rect2(44, 240, 370, 138),
				"sword_base": Rect2(51, 392, 196, 128),
				"sword_card": Rect2(276, 392, 127, 128)
			}
		"P03":
			_column(132, ["pads", "pencil_case", "tissues"], 72)
			_column(326, ["towel", "toothbrush"], 72)
		"P08":
			_column(132, ["record", "reading_book", "board_game"], 52)
			_column(326, ["padding", "pouch", "badge"], 52)

func _column(x: float, ids: Array, step: float) -> void:
	var total := 0.0
	for id: String in ids:
		var shape: Array = Rules.SHAPES[id]
		total += maxi(shape[0], shape[1]) * step
	var gap := (454.0 - total) / (ids.size() + 1)
	var y := 72.0 + gap
	for id: String in ids:
		var shape: Array = Rules.SHAPES[id]
		var side := maxi(shape[0], shape[1]) * step
		_slots[id] = Rect2(x - side * 0.5, y, side, side)
		y += side + gap

func _build_tools() -> void:
	_identity = _caption(self, "", Rect2(19, 587, 420, 67))
	_identity.name = "ParcelSelected"
	_legend = _caption(self, "", Rect2(1024, 587, 455, 67), 22)
	_legend.name = "PackingKeys"
	_legend.max_lines_visible = 2
	_legend.add_theme_constant_override("line_spacing", 0)
	_rotate = UI.paper_action(self, "", Rect2(464, 590, 155, 61), _rotate_active)
	_rotate.name = "ParcelRotate"
	_modify = UI.paper_action(self, "", Rect2(630, 590, 203, 61), _change_form)
	_modify.name = "ParcelChange"
	_return = UI.paper_action(self, _text("取回", "Take back"), Rect2(844, 590, 159, 61), _take_back)
	_return.name = "ParcelBack"
	_rotate.text = _text("旋转  R", "Rotate  R")
	UI.fit_action(_rotate, 23)
	UI.fit_action(_return, 23)

func _visible_ids() -> Array:
	var ids := []
	for id: String in Rules.MANIFEST[_kind]:
		if _data.items[id].parent != "sheath":
			ids.append(id)
	return ids

func _label(id: String) -> String:
	var key := Rules.art_id(id, _data.items[id])
	if id == "sheath" and _data.items.sword.parent == "sheath":
		key = "together"
	return NAMES[key][int(_english)]

func _update_tags() -> void:
	var on_tray := 0
	for id: String in Rules.MANIFEST[_kind]:
		if _data.items[id].parent == "tray":
			on_tray += 1
	_empty.visible = on_tray == 0
	if _empty.visible:
		_empty.text = _text("可以封箱", "Ready to seal") if Rules.can_seal(_kind, _data) else _text("还没装好", "Still packing")
	for box: String in _boxes:
		var batch := "empty"
		for id: String in Rules.MANIFEST[_kind]:
			if _data.items[id].parent == box:
				var destination := Rules.group(_kind, id)
				batch = destination if batch in ["empty", destination] else "mixed"
		var extent := Rules.floor_size(_kind, box)
		var tag: Label = _tags[box]
		tag.text = "%s    %d × %d" % [LABELS[batch][int(_english)], extent.x, extent.y]
		_fit_slip(tag, 24)

func _set_tools() -> void:
	var pose: Dictionary = _data.items[_active]
	var turn := _turn if _dragging or _keyboard else int(pose.turn)
	var dims := _extent(_active, turn)
	var room: String = LABELS[Rules.group(_kind, _active)][int(_english)]
	_identity.text = "%s    %d × %d" % [_label(_active), dims.x, dims.y]
	accessibility_name = _label(_active) + " · " + room
	_identity.tooltip_text = accessibility_name
	var command := ""
	match _active:
		"sheath", "sword":
			command = _text("取出模型", "Draw model") if _data.items.sword.parent == "sheath" else _text("入鞘", "Sheathe")
		"badge":
			command = _text("放入保护盒", "Fit in case") if pose.form == "plain" else _text("取出背板", "Take out")
		"tote":
			command = _text("折起", "Fold") if pose.form == "plain" else _text("展开", "Unfold")
		"towel":
			command = _text("叠紧", "Fold tighter") if pose.form == "plain" else _text("展开", "Unfold")
	_modify.visible = not command.is_empty() and not _keyboard
	if _modify.visible:
		_modify.text = command + "  F"
		UI.fit_action(_modify, 23)
	_return.visible = pose.parent != "tray" and not _keyboard
	_return.position.x = 844.0 if _modify.visible else 630.0
	var movement := _text("拖到箱里，或用方向键选取、回车拿起", "Drag to pack, or use arrows and Enter")
	if _keyboard:
		movement = _text("方向键移动 · 回车放下 · Esc 放回", "Arrows move · Enter packs · Esc cancels")
	elif _dragging:
		movement = _text("松手放下 · 右键放回原处", "Release to place · Right-click to cancel")
	elif _aiming:
		movement = _text("点一下放下 · 右键放回原处", "Click to place · Right-click to cancel")
	_legend.text = room + "\n" + movement
	_fit_slip(_legend, 21)
	_fit_slip(_identity, 24)

func _fit_slip(label: Label, size_hint: int) -> void:
	var font := label.get_theme_font("font")
	var lines := label.text.split("\n")
	while size_hint > 18:
		var widest := 0.0
		for line: String in lines:
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_hint).x)
		if widest <= label.size.x - 20 and font.get_height(size_hint) * lines.size() <= label.size.y - 6:
			break
		size_hint -= 1
	label.add_theme_font_size_override("font_size", size_hint)

func _extent(id: String, turn: int) -> Vector2i:
	var pose: Dictionary = _data.items[id].duplicate()
	pose.turn = turn
	return Rules.size_of(id, pose)

func _tray_unit(id: String, turn: int) -> float:
	var slot: Rect2 = _slots[id]
	var spec: Array = Rules.SHAPES[id]
	var across := int(spec[1]) if turn % 2 != 0 else int(spec[0])
	var down := int(spec[0]) if turn % 2 != 0 else int(spec[1])
	return minf(slot.size.x / across, slot.size.y / down)

func _bounds(id: String, box: String, at: Vector2i, turn: int) -> Rect2:
	var extent := Vector2(_extent(id, turn))
	if box == "tray":
		var slot: Rect2 = _slots[id]
		var footprint := extent * _tray_unit(id, turn)
		return Rect2(slot.get_center() - footprint * 0.5, footprint)
	var floor_rect: Rect2 = _boxes[box]
	return Rect2(floor_rect.position + Vector2(at) * _unit, extent * _unit)

func _pose(piece: ParcelPiece, id: String, bounds: Rect2, turn: int, raised: float, duration: float, preview_insert := false) -> void:
	var spec: Array = Rules.SHAPES[id]
	var pitch := bounds.size.x / _extent(id, turn).x
	var art_size := Vector2(spec[0], spec[1]) * pitch - Vector2.ONE * clampf(pitch * 0.045, 3.0, 7.0)
	var folded: bool = _data.items[id].form != "plain"
	var sheathed: bool = id == "sheath" and (preview_insert or _data.items.sword.parent == "sheath")
	piece.pose_at(bounds, art_size, turn * PI * 0.5, float(folded), float(sheathed), raised, duration)

func _sync(duration: float = 0.0) -> void:
	_preview.hide()
	for id: String in Rules.MANIFEST[_kind]:
		var piece: ParcelPiece = _pieces[id]
		var pose: Dictionary = _data.items[id]
		piece.modulate = Color.WHITE
		piece.selected = _active == id
		piece.on_tray = pose.parent == "tray"
		if pose.parent == "sheath":
			piece.stop_motion()
			piece.hide()
			continue
		var bounds := _bounds(id, pose.parent, Vector2i(pose.x, pose.y), int(pose.turn))
		var depth := 0.70 if _active == id else (0.36 if _hover == id else 0.0)
		_pose(piece, id, bounds, pose.turn, depth, duration)
		piece.accessibility_name = _label(id)
		piece.show()
	_update_tags()
	_set_tools()

func _commit(sound: String, duration: float = 0.13) -> void:
	_pressed = false
	_dragging = false
	_keyboard = false
	_aiming = false
	_hover = ""
	_sync(duration)
	_note()
	cue.emit(sound)
	changed.emit(snapshot())

func _rotate_active() -> void:
	if _pieces.is_empty():
		return
	grab_focus()
	if _dragging or _keyboard:
		_turn = (_turn + 1) % 4
		if _dragging:
			_grip = Vector2(1.0 - _grip.y, _grip.x)
			_follow(_pointer)
		else:
			_preview_target()
		_set_tools()
		cue.emit("paper_touch")
		return
	if _pressed:
		return
	var pose: Dictionary = _data.items[_active]
	var obstacle := Rules.place(_data, _active, pose.parent, Vector2i(pose.x, pose.y), int(pose.turn) + 1)
	if not obstacle.is_empty():
		_warn(obstacle)
		return
	_commit("paper_touch", 0.15)

func _change_form() -> void:
	if _pieces.is_empty() or _dragging or _pressed or _keyboard:
		return
	grab_focus()
	var obstacle := Rules.change_form(_data, _active)
	if not obstacle.is_empty():
		_warn(obstacle)
		return
	if _active in ["sheath", "sword"]:
		_active = "sheath" if _data.items.sword.parent == "sheath" else "sword"
		if _active == "sword":
			# Transfer the same visible blade back to the tray. Leaving the
			# insert in place for a second tween would briefly show two copies.
			var holder: ParcelPiece = _pieces.sheath
			var model: ParcelPiece = _pieces.sword
			holder.stop_motion()
			holder.insertion = 0.0
			holder.queue_redraw()
			_pose(model, "sword", holder.get_rect(), _data.items.sword.turn, 0.6, 0)
			if model.get_index() > holder.get_index():
				move_child(model, holder.get_index())
			model.show()
		_commit("letter_wood", 0.22)
		return
	_commit("pin_clasp" if _active == "badge" else "cord_friction", 0.22)

func _take_back() -> void:
	if _pieces.is_empty() or _dragging or _pressed:
		return
	grab_focus()
	if _data.items[_active].parent == "tray":
		cancel_drag()
		return
	var obstacle := Rules.place(_data, _active, "tray", Vector2i.ZERO, _data.items[_active].turn)
	if obstacle.is_empty():
		_commit("paper_stop", 0.17)
	else:
		_warn(obstacle)

func cancel_drag() -> bool:
	if not (_pressed or _dragging or _keyboard or _aiming):
		return false
	_pressed = false
	_dragging = false
	_keyboard = false
	_aiming = false
	_hover = ""
	_target_box = ""
	_sync(0.13)
	_note()
	return true

func _on_visibility() -> void:
	if not is_visible_in_tree():
		cancel_drag()

func _on_focus_out() -> void:
	if _keyboard:
		cancel_drag()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		cancel_drag()

func _hit(at: Vector2) -> String:
	# A rapid re-grab uses the visible moving piece, not yesterday's cell or
	# the eventual destination of a rebound.
	var nearest := ""
	var distance := INF
	var layer := -1
	for id: String in _pieces:
		var piece: ParcelPiece = _pieces[id]
		if not piece.visible:
			continue
		var inset := 12.0 if _data.items[id].parent == "tray" else 3.0
		var reach := piece.grip_distance(at)
		if is_zero_approx(reach):
			if piece.get_index() > layer:
				nearest = id
				layer = piece.get_index()
		elif layer < 0 and reach <= inset and reach < distance:
			nearest = id
			distance = reach
	return nearest

func _find_box(at: Vector2) -> String:
	for box: String in _boxes:
		var bounds: Rect2 = _boxes[box]
		if bounds.grow(12).has_point(at):
			return box
	if TRAY.grow(12).has_point(at):
		return "tray"
	if _kind == "P03" and FOOD.has_point(at):
		return "food"
	return "outside"

func _near_mouth(at: Vector2) -> bool:
	if _active != "sword":
		return false
	var holder: ParcelPiece = _pieces.sheath
	var opening := holder.print_rect()
	var reach := clampf(opening.size.y * 0.28, 8.0, 18.0)
	# Aim at the rim or the near half, never at the empty handle space.
	opening.size.x *= 0.5
	if opening.grow(reach).has_point(holder.on_item(at)):
		return true
	if not _dragging:
		return false
	var blade: ParcelPiece = _pieces.sword
	var tip := blade.on_table(Vector2(blade.print_rect().end.x, 0))
	var mouth := holder.on_table(Vector2(opening.position.x, 0))
	return tip.distance_to(mouth) <= maxf(12.0, opening.size.y * 0.52)

func _aim(at: Vector2) -> void:
	_target_box = _find_box(at)
	if _near_mouth(at):
		_target_box = "sheath"
	elif _active == "sword" and _pieces.sheath.grip_distance(at) <= 3.0:
		# Missing the opening must not unpack a model already in the box.
		_target_box = "mouth"
	if _boxes.has(_target_box):
		var box: Rect2 = _boxes[_target_box]
		var dims := Vector2(_extent(_active, _turn))
		_cell = Vector2i(((at - box.position) / _unit - dims * _grip).round())
	else:
		_cell = Vector2i.ZERO
	_preview_target()

func _request(layout: Dictionary) -> String:
	match _target_box:
		"food", "outside", "mouth":
			return _target_box
		"sheath":
			if _active != "sword" or _turn != layout.items.sheath.turn:
				return "mouth"
			layout.items.sword.turn = _turn
			return Rules.change_form(layout, "sword")
	return Rules.place(layout, _active, _target_box, _cell, _turn)

func _preview_target() -> void:
	_preview.hide()
	if not _boxes.has(_target_box) and _target_box != "sheath":
		return
	var obstacle := _request(snapshot())
	var id := "sheath" if _target_box == "sheath" else _active
	var shape: ParcelPiece = _pieces[id]
	_preview.flat = shape.flat
	_preview.compact = shape.compact
	_preview.model = shape.model
	_preview.assembled = shape.assembled
	_preview.face = id
	var bounds := shape.get_rect() if _target_box == "sheath" else _bounds(id, _target_box, _cell, _turn)
	_preview.modulate = Color(1, 1, 1, 0.78 if _keyboard else 0.40) if obstacle.is_empty() else Color(0.67, 0.48, 0.32, 0.51)
	var shown_turn := int(_data.items.sheath.turn) if _target_box == "sheath" else _turn
	_pose(_preview, id, bounds, shown_turn, 0.0, 0.0, _target_box == "sheath" and obstacle.is_empty())
	_preview.show()

func _follow(at: Vector2) -> void:
	_pointer = at
	var piece: ParcelPiece = _pieces[_active]
	var pitch := _unit
	if _data.items[_active].parent == "tray":
		var fraction := smoothstep(0.0, 95.0, at.distance_to(_press_at))
		pitch = lerpf(_tray_unit(_active, _turn), _unit, fraction)
	var dims := Vector2(_extent(_active, _turn)) * pitch
	_pose(piece, _active, Rect2(at - _grip * dims, dims), _turn, 1.0, 0.0)
	_aim(at)
	# Leave the snap preview and the objects below it legible before release.
	piece.selected = not _preview.visible
	piece.modulate = Color(1, 1, 1, 0.68) if _preview.visible else Color.WHITE

func _drop() -> void:
	var trial := snapshot()
	var problem := _request(trial)
	if not problem.is_empty():
		if not _keyboard:
			cancel_drag()
		_warn(problem)
		return
	if trial == _data:
		cancel_drag()
		return
	_data = trial
	if _target_box == "sheath":
		_active = "sheath"
	var cue_id := "paper_stop"
	if _target_box == "sheath" or _active in ["sword_base", "board_game", "pencil_case"]: cue_id = "letter_wood"
	elif _active == "record": cue_id = "needle_land"
	elif _active in ["tote", "towel", "pouch", "padding"]: cue_id = "brush_pass"
	elif _active == "badge": cue_id = "pin_clasp"
	_commit(cue_id, 0.21 if _target_box == "sheath" else 0.13)

func _take(id: String, at: Vector2) -> void:
	cancel_drag()
	grab_focus()
	_active = id
	_pointer = at
	_press_at = at
	_pressed = true
	_turn = int(_data.items[id].turn)
	var piece: ParcelPiece = _pieces[id]
	_grip = piece.grip_at(at, _turn)
	# Preserve the exact pressed point during selection and a re-grab.
	move_child(_preview, -1)
	move_child(piece, -1)
	_sync(0.09)
	piece.stop_motion()
	piece.queue_redraw()
	cue.emit("paper_touch")

func _motion(event: InputEventMouseMotion) -> void:
	if _keyboard:
		return
	if _pressed:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0 or (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			cancel_drag()
			return
		if not _dragging and _press_at.distance_to(event.position) >= DRAG_DISTANCE:
			_dragging = true
			_set_tools()
		if _dragging:
			_follow(event.position)
		return
	var id := _hit(event.position)
	if _hover != id:
		_hover = id
		mouse_default_cursor_shape = CURSOR_DRAG if not id.is_empty() else CURSOR_ARROW
		if not _aiming:
			_sync(0.08)
	if _aiming:
		if id.is_empty() or (_active == "sword" and id == "sheath"):
			_aim(event.position)
		else:
			_preview.hide()

func _button(event: InputEventMouseButton) -> void:
	if event.canceled or (event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		cancel_drag()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		if _keyboard or _pressed:
			cancel_drag()
		var id := _hit(event.position)
		if _aiming and (id.is_empty() or (_active == "sword" and id == "sheath")):
			# Tap-to-place is committed on release, not on button down. A
			# canceled touch or a focus change must still be able to withdraw it.
			_pressed = true
			_dragging = true
			_press_at = event.position
			_aim(event.position)
		elif not id.is_empty():
			_take(id, event.position)
		elif _find_box(event.position) == "food":
			_warn("food")
		else:
			grab_focus()
		return
	if not _pressed:
		return
	# Some input backends only report the initial press and final release.
	if _dragging or event.position.distance_to(_press_at) >= DRAG_DISTANCE:
		_dragging = true
		_follow(event.position)
		_drop()
	else:
		_pressed = false
		_aiming = true
		_grip = Vector2(0.5, 0.5)
		_sync(0.08)

func _keyboard_pick() -> void:
	var pose: Dictionary = _data.items[_active]
	_keyboard = true
	_aiming = false
	_hover = ""
	_turn = int(pose.turn)
	_target_box = "a" if pose.parent == "tray" else str(pose.parent)
	_cell = Vector2i(pose.x, pose.y)
	var origin: ParcelPiece = _pieces[_active]
	origin.modulate = Color(1, 1, 1, 0.30)
	move_child(_preview, -1)
	_preview_target()
	_set_tools()
	cue.emit("paper_touch")

func _move_by(step: Vector2i) -> void:
	var extent := _extent(_active, _turn)
	var last := (Rules.floor_size(_kind, _target_box) - extent).max(Vector2i.ZERO)
	_cell = _cell.clamp(Vector2i.ZERO, last)
	var next := _cell + step
	if _boxes.size() > 1 and (next.x > last.x or next.x < 0):
		_target_box = "b" if _target_box == "a" else "a"
		last = (Rules.floor_size(_kind, _target_box) - extent).max(Vector2i.ZERO)
		next.x = 0 if step.x > 0 else last.x
	_cell = next.clamp(Vector2i.ZERO, last)
	_preview_target()

func _key(event: InputEventKey) -> bool:
	if not event.pressed or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return false
	if event.keycode == KEY_ESCAPE:
		return cancel_drag()
	if DELTA.has(event.keycode):
		if _pressed:
			return true
		var delta: Vector2i = DELTA[event.keycode]
		if _keyboard:
			_move_by(delta)
		else:
			cancel_drag()
			var ids := _visible_ids()
			_active = ids[posmod(ids.find(_active) + delta.x + delta.y, ids.size())]
			_hover = ""
			_sync(0.10)
		return true
	if event.keycode not in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_R, KEY_F, KEY_BACKSPACE]:
		return false
	if event.echo:
		return true
	match event.keycode:
		KEY_R: _rotate_active()
		KEY_F:
			if _modify.visible:
				_change_form()
		KEY_BACKSPACE: _take_back()
		_:
			if _pressed:
				return true
			if _keyboard:
				_drop()
			else:
				_keyboard_pick()
	return true

func _gui_input(event: InputEvent) -> void:
	if _pieces.is_empty():
		return
	if event is InputEventMouseMotion:
		_motion(event)
		accept_event()
	elif event is InputEventMouseButton:
		_button(event)
		accept_event()
	elif event is InputEventKey and _key(event):
		accept_event()

func _input(event: InputEvent) -> void:
	# A second button can land outside the table while the first is held.
	if not is_visible_in_tree() or not (_pressed or _aiming or _keyboard):
		return
	var right:bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	var escape:bool = event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE
	if (right or escape) and cancel_drag():
		get_viewport().set_input_as_handled()

extends Control
## A station is a view into the running kitchen. Stock, temperatures and rigid bodies belong to that kitchen.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Table = preload("res://modules/restaurant/ui/worktop_view.gd")
var table: Control
var _knife_cover := Polygon2D.new()
var counter_only: Array[Control] = []
var service_counter := false
const DESIGN := Vector2(1600,900)
const GUEST_CENTER := Vector2(802,228)
const Cast = preload("res://scripts/rebuild/authored_cast.gd")
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const FRIDGE_DOOR := [Vector2(1427,380),Vector2(1470,343),Vector2(1597,310),Vector2(1597,826),Vector2(1470,817),Vector2(1427,758)]
const CUPBOARD_FACE := [Vector2(3,8),Vector2(165,8),Vector2(165,471),Vector2(3,471)]
const Burner = preload("res://modules/restaurant/world/truck_burner.gd")
const BURNER_RECT := Burner.ART_RECT
# Center and radii of the terracotta dial on the supplied 470 × 273 stove layer.
const BURNER_DIAL_UV := Vector2(367.5 / 470.0, 218.5 / 273.0)
const BURNER_DIAL_RADII_UV := Vector2(36.0 / 470.0, 37.0 / 273.0)
const PAN_BOWL_X := 1223.0
const PAN_WIDTH := 248.0
const OPEN_FRIDGE_X := 575.0
# The deep upper cubby was vacant. Giving the ball its own shelf leaves
# room for the full tube below. Use the same buttons, masks and bottom
# pivots for the room and its close view. These are 1600 x 900 art units.
const OPEN_CUBBIES := {
	"tennis_ball": Rect2(39,48,86,90),
	"toothpaste": Rect2(11,270,140,87),
	"sock": Rect2(0,383,94,82),
	"eraser": Rect2(94,409,70,67),
}
const FOOD_SHELVES := [
	{
		"bounds": Rect2(688,114,447,154),
		"stock": ["zucchini","onion","bell_pepper_yellow","potato"],
		"widths": [1.52,.73,.94,1.02]
	},
	{
		"bounds": Rect2(678,290,459,174),
		"stock": ["bell_pepper_purple","bell_pepper_gold","mushroom","bell_pepper_white","bell_pepper_brown","bell_pepper_green"],
		"widths": [.93,.96,1.26,.95,.96,.98]
	},
	{
		"bounds": Rect2(679,484,463,145),
		"stock": ["bell_pepper_lavender","carrot","eggplant"],
		"widths": [1.00,1.46,1.03]
	}
]
# Leave breathing room for the two 30 px ticket buttons, including their printed borders.
const STORAGE_FOOTER_Y := 822.0
var kitchen: Node
var canvas: Control
var window_note: Control
var flame: Node2D
var cupboard_entry: Button
var fridge_entry: Button
var greeted := false
var window_guest: TextureRect
var window_guest_id := ""
var back: Button
var open_service: Button
var fridge: Control
var fridge_name: Label
var stock_name: Label
var stock_entry: Button
var station := "room"
var motion: Tween
var moving := false
var buttons := {}
var captions := {}

class ObjectButton extends Button:
	var hit_polygon := PackedVector2Array()
	var handle_hint: TextureRect
	var cue: Tween
	var taps := 0
	func _ready() -> void:
		mouse_entered.connect(nudge)
		focus_entered.connect(nudge)
		mouse_exited.connect(clear_hint)
		focus_exited.connect(clear_hint)
		visibility_changed.connect(func():
			if not is_visible_in_tree(): clear_hint(true))
	func _has_point(point: Vector2) -> bool:
		if not Rect2(Vector2.ZERO, size).has_point(point): return false
		return hit_polygon.is_empty() or Geometry2D.is_point_in_polygon(point + position, hit_polygon)
	func owns_interaction_feedback() -> bool:
		return true
	func set_hint(room: Texture2D, outline: Array, bounds: Rect2) -> void:
		hit_polygon = PackedVector2Array(outline)
		# Sample only the painted handle (or the open shelf's wooden edge).
		# Never duplicate, translate, rotate or scale a cabinet door for feedback.
		var crop := AtlasTexture.new()
		crop.atlas = room
		crop.region = Rect2(bounds.position * room.get_size() / DESIGN, bounds.size * room.get_size() / DESIGN)
		handle_hint = TextureRect.new()
		handle_hint.name = "PaintedHandleHint"
		handle_hint.texture = crop
		handle_hint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		handle_hint.position = bounds.position - position
		handle_hint.size = bounds.size
		handle_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		handle_hint.self_modulate = Color(1.18,1.14,1.08)
		handle_hint.modulate.a = 0.0
		add_child(handle_hint)
	func nudge() -> void:
		if not is_instance_valid(handle_hint) or not is_visible_in_tree():
			return
		if cue: cue.kill()
		taps += 1
		cue = create_tween().set_trans(Tween.TRANS_SINE)
		cue.tween_property(handle_hint, "modulate:a", .72, .12)
		cue.tween_property(handle_hint, "modulate:a", .34 if is_hovered() or has_focus() else 0.0, .24)
	func clear_hint(force := false) -> void:
		if not is_instance_valid(handle_hint) or (not force and (is_hovered() or has_focus())): return
		if cue: cue.kill()
		handle_hint.modulate.a = 0.0

class PartButton extends TextureButton:
	var counter_anchor := Vector2.INF
	const HIT_DIRECTIONS := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
		Vector2(-0.707, -0.707), Vector2(0.707, -0.707), Vector2(-0.707, 0.707), Vector2(0.707, 0.707)]
	var mask: BitMap
	var art: Texture2D
	var hit_slop := 0.0
	var moving_art: TextureRect
	var cue: Tween
	func _ready() -> void:
		moving_art = TextureRect.new()
		moving_art.texture = art
		moving_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		moving_art.size = size
		moving_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(moving_art)
		mouse_entered.connect(_nudge)
		focus_entered.connect(_nudge)
		mouse_exited.connect(_clear_tint)
		focus_exited.connect(_clear_tint)
	func owns_interaction_feedback() -> bool:
		return true
	func _nudge() -> void:
		if hit_slop > 0.0: moving_art.modulate = Color(1.14, 1.11, 1.07)
		if cue and cue.is_running(): return
		cue = create_tween().set_trans(Tween.TRANS_SINE)
		cue.tween_property(moving_art, "position", Vector2(0, -6 if hit_slop > 0.0 else -4), .10)
		cue.tween_property(moving_art, "position", Vector2.ZERO, .20)
	func _clear_tint() -> void:
		if not is_hovered() and not has_focus(): moving_art.modulate = Color.WHITE
	func _has_point(point: Vector2) -> bool:
		if hits_ink(point): return true
		if hit_slop <= 0.0 or not Rect2(Vector2.ZERO, size).grow(hit_slop).has_point(point): return false
		# A single ring skips fine strokes between the paint and its outer
		# grab margin. Sample both distances without sharing a neighbour's ink.
		for direction: Vector2 in HIT_DIRECTIONS:
			var reach := direction*hit_slop
			if hits_ink(point+reach*.5) or hits_ink(point+reach):return true
		return false
	func hits_ink(point: Vector2) -> bool:
		# Keep the resting silhouette reachable while the paint lifts under the pointer.
		if _paint_at(point): return true
		return is_instance_valid(moving_art) and _paint_at(point - moving_art.position)
	func _paint_at(point: Vector2) -> bool:
		if not Rect2(Vector2.ZERO,size).has_point(point): return false
		return mask == null or mask.get_bitv(Vector2i(point / size * Vector2(mask.get_size())))

func words(zh: String,en: String) -> String:
	return en if kitchen.context.get("locale","zh")=="en" else zh

func picture(parent: Control, art: Texture2D, rect: Rect2) -> TextureRect:
	var img:=TextureRect.new()
	img.texture=art
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.mouse_filter=MOUSE_FILTER_IGNORE
	img.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.position=rect.position
	img.size=rect.size
	parent.add_child(img)
	return img

func object_caption(parent: Control, text: String, rect: Rect2, font_size := 26) -> Label:
	var label := UI.label(parent, text, rect, font_size, Color("382e25"))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_stylebox_override("normal", UI.label_stock(Color("f5e8ce"), Vector2(9, 4)))
	label.size = rect.size
	return label

func show_stock_name(slot: PartButton) -> void:
	if station == "room" or moving or kitchen.modal.visible:
		return
	stock_name.text = slot.accessibility_name
	stock_name.show()

func clear_stock_name(slot: PartButton) -> void:
	if stock_name.text == slot.accessibility_name and not slot.is_hovered() and not slot.has_focus():
		stock_name.hide()

func area(parent: Control,id: String,title: String,rect: Rect2,action: Callable) -> Button:
	var b:=ObjectButton.new()
	b.name=id
	b.text=""
	b.accessibility_name=title
	b.tooltip_text=title
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.position=rect.position
	b.size=rect.size
	parent.add_child(b)
	b.pressed.connect(action)
	return b

static func _fridge_slots() -> Dictionary:
	var slots := {}
	for shelf: Dictionary in FOOD_SHELVES:
		var bounds: Rect2 = shelf.bounds
		var total := 0.0
		for width: float in shelf.widths:
			total += width
		var left := bounds.position.x
		for i in shelf.stock.size():
			var width := bounds.size.x*float(shelf.widths[i])/total
			slots[shelf.stock[i]] = Rect2(left+4.0,bounds.position.y,width-8.0,bounds.size.y)
			left += width
	return slots

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	name="TruckInterior"
	clip_contents=true
	size=DESIGN
	var base:=ColorRect.new()
	base.color=Color("473c35")
	base.mouse_filter=MOUSE_FILTER_IGNORE
	base.size=size
	add_child(base)
	canvas=Control.new()
	canvas.size=DESIGN
	canvas.clip_contents = true
	canvas.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(canvas)
	var minute:=int(kitchen.context.get("minute",540))
	var sky:=Art.sky_layers(minute)
	var view:=Rect2(310,0,995,661)
	picture(canvas,sky[0],view)
	var sky_overlay:=picture(canvas,sky[1],view)
	sky_overlay.self_modulate.a=float(sky[2])
	var painted_room := Rect2(Vector2.ZERO, DESIGN)
	var room := Art.texture("room")
	# The original window is transparent. The street figure is underneath the
	# entire painting, so the sill, cups and window frame mask it naturally.
	var chef := Cast.scene_figure("chef")
	window_guest = chef
	chef.name = "TruckCook"
	chef.size = Vector2(610.0 * chef.texture.get_size().aspect(), 610.0)
	chef.position = GUEST_CENTER - Vector2(chef.size.x * .5, 0)
	canvas.add_child(chef)
	var window := picture(canvas, room, painted_room)
	window.name = "TruckWindowPainting"
	preload("res://scripts/rebuild/room_light.gd").attach(window,"food_truck",minute)
	preload("res://scripts/rebuild/room_light.gd").seat(chef,"food_truck",minute,631.0)
	_knife_cover.texture=room
	_knife_cover.polygon=PackedVector2Array([Vector2(589,787),Vector2(691,693),Vector2(716,696),Vector2(673,753),Vector2(612,803)])
	var uv:=PackedVector2Array()
	for point in _knife_cover.polygon:uv.append((point+Vector2(368,0))*Vector2(room.get_size())/DESIGN)
	_knife_cover.uv=uv
	_knife_cover.material=window.material
	canvas.add_child(_knife_cover)
	table = Table.new()
	table.room = self
	canvas.add_child(table)
	window_note = kitchen.make_truck_note(canvas, Rect2(1138,197,159,208),5)
	cupboard_entry = area(canvas,"OpenShelf",words("打开储物柜","Open the cupboard"),Rect2(0,0,183,478),zoom.bind("shelf"))
	cupboard_entry.set_hint(room, CUPBOARD_FACE, Rect2(163,50,5,170))
	fridge_entry = area(canvas,"OpenFridge",words("打开冰箱","Open the fridge"),Rect2(1420,298,180,551),zoom.bind("fridge"))
	fridge_entry.set_hint(room, FRIDGE_DOOR, Rect2(1564,419,12,120))
	fridge_name = object_caption(fridge_entry, words("冰箱", "Fridge"), Rect2(24, 174, 132, 46))
	fridge_name.name = "FridgeName"
	var cup:=area(canvas,"UtensilCup",words("拿锅铲","Pick up the spatula"),Table.VIEW * Rect2(68,585,106,76),prep.bind("spatula"))
	var burner := picture(canvas, Art.texture("burner"), Table.VIEW * BURNER_RECT)
	burner.name="GasRange"
	counter_only.assign([window_note,cup,burner])
	var burner_controller := Burner.new()
	burner_controller.world = kitchen.world
	kitchen.world.truck_burner = burner_controller
	kitchen.world.add_child(burner_controller)
	flame = burner_controller.flame
	fridge=Control.new()
	fridge.name="OpenRefrigerator"
	fridge.size=DESIGN
	fridge.mouse_filter=MOUSE_FILTER_STOP
	add_child(fridge)
	picture(fridge,Art.texture("fridge_open"),Rect2(OPEN_FRIDGE_X,0,1025,900))
	var fridge_slots := _fridge_slots()
	var stacking:=Art.parts().keys()
	stacking.reverse()
	for id: String in stacking:
		var part: Dictionary=Art.parts()[id]
		var r: Array=part.rect
		var pos:=Vector2(r[0],r[1])*.625
		var inside:bool=part.group=="fridge"
		if inside:pos.x+=OPEN_FRIDGE_X-540.0*.625
		var b:=PartButton.new()
		b.art = Sprites.food(id)
		if b.art == null:
			b.art = Art.texture(id)
		b.mask=Sprites.truck_mask(b.art)
		b.ignore_texture_size=true
		b.stretch_mode=TextureButton.STRETCH_SCALE
		b.name="Pick_"+id
		var slot: Rect2 = fridge_slots.get(id,Rect2(pos,Vector2(r[2],r[3])*.625))
		if OPEN_CUBBIES.has(id): slot = OPEN_CUBBIES[id]
		if id == "confetti":
			slot = Rect2(37, 703, 72, 58)
		b.rotation_degrees = float(part.get("shelf_rotation_degrees", 0))
		var paint_size := b.art.get_size()
		var horizontal := absf(cos(b.rotation))
		var vertical := absf(sin(b.rotation))
		var rotated_size := Vector2(
			horizontal*paint_size.x+vertical*paint_size.y,
			vertical*paint_size.x+horizontal*paint_size.y)
		# Fit the painting with its original angle. The shelf surface sets the
		# foot position, and its usable width determines the space between items.
		var available := slot.size*Vector2(.94,.92)
		b.size = paint_size*minf(available.x/rotated_size.x,available.y/rotated_size.y)
		if minf(b.size.x,b.size.y) < 84.0:b.hit_slop = 7.0
		b.pivot_offset = b.size * .5
		var anchor := slot.get_center()
		if id != "confetti":
			# Scale around the painted shelf contact when the cupboard is opened.
			var half_height := (absf(sin(b.rotation)) * b.size.x + absf(cos(b.rotation)) * b.size.y) * .5
			b.pivot_offset += Vector2(0, half_height).rotated(-b.rotation)
			anchor.y = slot.end.y
		b.position = anchor - b.pivot_offset
		if id in ["soap_smooth","confetti"]:
			b.counter_anchor=anchor
		b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		var title: String = words("拿起盘里的彩带", "Pick up the ribbon") if id == "confetti" else kitchen.ingredient_label(id)
		captions[id]=title
		b.accessibility_name=title
		b.tooltip_text=title
		b.mouse_entered.connect(show_stock_name.bind(b))
		b.focus_entered.connect(show_stock_name.bind(b))
		b.mouse_exited.connect(clear_stock_name.bind(b))
		b.focus_exited.connect(clear_stock_name.bind(b))
		b.pressed.connect(select.bind(id))
		(fridge if inside else canvas).add_child(b)
		buttons[id]=b
	fridge.hide()
	back=kitchen._dock_button(self,words("回到餐车","Back to truck"),func():zoom("room"),178,30)
	back.custom_minimum_size.y = 46.0
	# The bottle at the foot of the fridge door extends to x=1346.
	back.position=Vector2(maxf(1356.0,1562.0-back.get_combined_minimum_size().x),STORAGE_FOOTER_Y)
	back.hide()
	stock_name = object_caption(self, "", Rect2(554, STORAGE_FOOTER_Y, 492, 46), 30)
	stock_name.name = "StockName"
	stock_name.hide()
	open_service = kitchen._dock_button(kitchen.hud.get_node("KitchenActionDock"), words("开门营业", "Open for orders"), kitchen._start_shift, 194)
	open_service.name = "TruckOpenService"
	stock_entry=kitchen._dock_button(self,words("其余库存","More stock"),other_stock,160,30)
	stock_entry.custom_minimum_size.y = 46.0
	stock_entry.position=Vector2(39,STORAGE_FOOTER_Y)
	stock_entry.hide()
	refresh()

func introduce_storage() -> void:
	if greeted or not visible or station != "room":
		return
	greeted = true
	if window_note.first_dish_offer:
		# The invitation comes first. The handle responds after accepting it.
		window_note.mark_first_order()
		return
	var cue := create_tween()
	cue.tween_interval(.25)
	cue.tween_callback(func():
		if visible and not moving and station == "room": fridge_entry.nudge())


func other_stock()->void:
	if moving:return
	kitchen._show_pantry()

func present_service_counter() -> void:
	service_counter = true
	set_process_input(false)
	canvas.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	cupboard_entry.hide()
	fridge_entry.hide()
	_knife_cover.hide()
	table.present_service_surface()
	refresh()

func refresh()->void:
	if not is_instance_valid(canvas):return
	refresh_guest()
	if is_instance_valid(open_service):
		open_service.visible = station == "room" and kitchen.session.phase == "prep"
	table.visible=(station=="room" and not moving) or fridge.get_parent()==kitchen.layer
	var use_worktop := table.visible and not service_counter
	for id:String in buttons:
		var stocked:=bool(kitchen._stock.get(id,true))
		var held:bool=is_instance_valid(kitchen.world._held) and kitchen.world._held.get_meta("id","")==id
		var b:PartButton=buttons[id]
		# Only tabletop items follow the change of view. The button carries
		# both the painted item and its hit mask; always use the original anchor.
		if b.counter_anchor.is_finite():
			var foot:=Table.VIEW*b.counter_anchor if use_worktop else b.counter_anchor
			b.scale=Table.VIEW.get_scale() if use_worktop else Vector2.ONE/canvas.scale
			b.position=foot-b.pivot_offset
		# Leave the cupboard stocked in the painting. The basket owns picking.
		b.visible = (b.get_parent()==canvas and stocked) if service_counter else (stocked or held)
		# An adjacent bottle cannot take a return click meant for the item in hand.
		var selectable := not service_counter and (held or not is_instance_valid(kitchen.world._held))
		b.mouse_filter = Control.MOUSE_FILTER_STOP if selectable else Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_ALL if selectable else Control.FOCUS_NONE
		b.moving_art.visible = stocked
		b.tooltip_text = "" if service_counter else (captions[id] if stocked else words("放回原位","Return to its place"))
		b.accessibility_name = b.tooltip_text

	for item in counter_only:item.visible=not service_counter and table.visible

func refresh_guest() -> void:
	if not is_instance_valid(window_guest): return
	var id := str(kitchen.session.current_customer.get("id",""))
	# During practice the owner shows the tools. Service puts the actual waiting
	# resident at the window, under the original sill and cups.
	if kitchen.session.phase == "prep": id = "shi_yongqi"
	if id == window_guest_id: return
	window_guest_id = id
	window_guest.visible = not id.is_empty()
	if id.is_empty(): return
	var texture: Texture2D = preload("res://modules/restaurant/domain/truck_guests.gd").texture(id,true)
	window_guest.texture = texture
	window_guest.visible = texture != null
	if texture == null: return
	var height := 610.0
	window_guest.size = Vector2(height*texture.get_size().aspect(),height)
	window_guest.position.x = GUEST_CENTER.x - window_guest.size.x*.5
	window_guest.material.set_shader_parameter("figure_size",window_guest.size)
	window_guest.set_meta("guest_id",id)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		pending_slot = null

func reveal()->void:
	pending_slot = null
	if motion:motion.kill()
	station="room"
	moving=false
	_set_room_zoom(1.0)
	canvas.position=Vector2.ZERO
	back.hide()
	fridge.hide()
	fridge_name.show()
	stock_name.hide()
	stock_entry.hide()
	modulate.a=1
	kitchen.hud.show()
	kitchen.set_truck_storage_view(false)
	kitchen.world.set_controls_enabled(not kitchen.modal.visible)
	show()
	refresh()

func zoom(next:String)->void:
	if moving or next == station:return
	cupboard_entry.clear_hint(true)
	fridge_entry.clear_hint(true)
	pending_slot = null
	var opening := next != "room"
	if opening: kitchen.set_truck_storage_view(true,next=="fridge")
	kitchen.world.set_controls_enabled(false,true)
	var storage := next if opening else station
	var cue := storage + ("_open" if opening else "_close")
	kitchen.world.audio.play_effect(cue)
	moving=true
	station=next
	refresh()
	fridge_name.visible = not opening
	stock_name.hide()
	var k:=1.65 if next=="shelf" else 1.0
	if motion:motion.kill()
	motion=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_set_room_zoom, canvas.scale.x, k, .22)
	if next=="fridge":
		fridge.show()
		fridge.modulate.a=0
		motion.tween_property(fridge,"modulate:a",1.0,.22)
	elif fridge.visible:
		motion.tween_property(fridge,"modulate:a",0.0,.17)
	back.visible=next!="room"
	stock_entry.visible = opening
	open_service.visible = false
	motion.chain().tween_callback(func():
		fridge.visible=station=="fridge"
		moving=false
		if station=="room":
			kitchen.set_truck_storage_view(false)
			kitchen.world.set_controls_enabled(not kitchen.modal.visible)
		refresh()
		if opening:
			# A pointer can reach the ingredient while the door is still opening.
			var slot := get_viewport().gui_get_hovered_control() as PartButton
			if slot == null:
				slot = get_viewport().gui_get_focus_owner() as PartButton
			if slot != null and slot.is_visible_in_tree() and slot.get_parent() == (fridge if station == "fridge" else canvas):
				show_stock_name(slot))

func _set_room_zoom(zoom_level: float) -> void:
	canvas.scale = Vector2.ONE * zoom_level
	for button: PartButton in buttons.values():
		if button.get_parent() == canvas:
			button.scale = Vector2.ONE / zoom_level

# The board's pantry and the painted fridge supply the very same vegetable.
# Use the shelf's visible size, but leave the pickup anchor to the active view.
func stock_paint(id: String) -> Dictionary:
	var button: PartButton = buttons.get(id)
	if not is_instance_valid(button): return {}
	var from_slot := button.moving_art.get_global_transform_with_canvas()
	var art_size := Sprites.fit(button.art, Vector2.ZERO, Vector2(78, 78)).size
	var pose := from_slot.scaled_local(button.moving_art.size / art_size)
	pose.origin = from_slot * (button.moving_art.size * 0.5)
	return {"transform":pose,"shelf_texture":button.art}

func select(id:String, press_position:Vector2 = Vector2.INF)->void:
	if moving:return
	if not kitchen._stock.get(id,true):
		var held: RigidBody2D = kitchen.world._held
		if is_instance_valid(held) and held.get_meta("id", "") == id:
			if kitchen._return_to_storage(held, true) and id == "confetti":
				kitchen.world.audio.play_effect("paper", .38)
		refresh()
		return
	if station=="room" and Art.parts()[id].group=="shelf" and buttons[id].position.y<495:
		zoom("shelf")
		return
	if is_instance_valid(kitchen.world._held):
		prep("counter")
		return
	# The same sprite leaves the painted slot and becomes the physical ingredient.
	var view := stock_paint(id)
	view.align_grip = true
	kitchen._take_ingredient(kitchen._definition(id), press_position, view)
	if is_instance_valid(kitchen.world._held) and kitchen.world._held.get_meta("id") == id:
		if id == "confetti": kitchen.world.audio.play_effect("paper", .42)
		prep("counter")
		refresh()

func prep(which:String)->void:
	if station!="room":reveal()
	activate(which)

func activate(which:String)->void:
	kitchen.world.set_controls_enabled(true)
	if which=="knife" and not is_instance_valid(kitchen.world._held):
		kitchen.world.pickup_knife_at_cursor()
	elif which=="spatula" and not is_instance_valid(kitchen.world._held):
		var spatula:Node2D=kitchen.world._spatula
		var grip_point:Vector2 = spatula.art_rect().position + spatula.art_rect().size*Vector2(.72,.50)
		spatula.take(kitchen.world.to_local(spatula.to_global(grip_point)),true)
	elif which=="plate":kitchen._show_plating()

func _storage_slot_at(storage: Control, pointer: Vector2) -> PartButton:
	var nearest: PartButton
	var nearest_distance := INF
	for index in range(storage.get_child_count()-1, -1, -1):
		var slot := storage.get_child(index) as PartButton
		if not is_instance_valid(slot) or not slot.visible or slot.mouse_filter == Control.MOUSE_FILTER_IGNORE: continue
		var point: Vector2 = slot.get_global_transform_with_canvas().affine_inverse() * pointer
		if slot.hits_ink(point): return slot
		var distance: float = point.distance_squared_to(slot.size * .5)
		if distance < nearest_distance and slot._has_point(point):
			nearest = slot
			nearest_distance = distance
	return nearest



var pending_slot: PartButton
var slot_press_position := Vector2.ZERO

func _input(event: InputEvent) -> void:
	if moving or not is_visible_in_tree() or kitchen.modal.visible or kitchen.world.get_meta("closeup_live",false):
		pending_slot = null
		return
	if event is InputEventMouseMotion and is_instance_valid(pending_slot):
		var id := str(pending_slot.name).trim_prefix("Pick_")
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			pending_slot = null
		elif kitchen.world.is_food_drag(event.position - slot_press_position) and kitchen._stock.get(id, true):
			pending_slot = null
			select(id, slot_press_position)
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.canceled:
		pending_slot = null
		return
	# A click carries the object. Moving a pressed object transfers the same grip to the counter.
	if not event.pressed:
		if not is_instance_valid(pending_slot): return
		var slot := pending_slot
		pending_slot = null
		var id := str(slot.name).trim_prefix("Pick_")
		if slot.is_visible_in_tree() and slot._has_point(slot.get_global_transform_with_canvas().affine_inverse() * event.position):
			select(id)
		elif kitchen.world.is_food_drag(event.position - slot_press_position) and kitchen._stock.get(id, true):
			# Some devices deliver only press and release for a very quick drag.
			select(id, slot_press_position)
			var world = kitchen.world
			if world._dragging and is_instance_valid(world._held) and world._held.get_meta("id", "") == id:
				world._move_dragged_food(world.get_global_transform_with_canvas().affine_inverse() * event.position)
				world._finish_food_drag()
		get_viewport().set_input_as_handled()
		return
	var slot := get_viewport().gui_get_hovered_control() as PartButton
	if station != "room":
		slot = _storage_slot_at(fridge if station == "fridge" else canvas, event.position)
	if station == "room" and not is_instance_valid(slot):
		# The front rim overlaps the ribbon and the return outline on the counter.
		var held: RigidBody2D = kitchen.world._held
		var id := str(held.get_meta("id", "")) if is_instance_valid(held) else "confetti"
		slot = buttons.get(id)
	var open_storage := fridge if station == "fridge" else canvas
	if not is_instance_valid(slot) or slot.get_parent() != open_storage or not slot.is_visible_in_tree() or slot.mouse_filter == Control.MOUSE_FILTER_IGNORE: return
	if slot._has_point(slot.get_global_transform_with_canvas().affine_inverse() * event.position):
		pending_slot = slot
		slot_press_position = event.position
		get_viewport().set_input_as_handled()

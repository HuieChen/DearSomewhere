extends Control
## A station is a view into the running kitchen. Stock, temperatures and rigid bodies belong to that kitchen.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const DESIGN := Vector2(1600,900)
const Foreground = preload("res://scripts/rebuild/scene_foreground.gd")
const Cast = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Edge = preload("res://scripts/ui/icon_white_edge.gdshader")
const CONTOURS := {
	"OpenShelf":[Vector2(3,3),Vector2(166,3),Vector2(166,484),Vector2(3,484)],
	"OpenFridge":[Vector2(3,79),Vector2(37,44),Vector2(178,3),Vector2(178,526),Vector2(51,518),Vector2(3,458),Vector2(3,79)],
	"PrepBoard":[Vector2(27,30),Vector2(345,28),Vector2(388,91),Vector2(40,103),Vector2(8,62),Vector2(27,30)],
	"WashAtSink":[Vector2(42,35),Vector2(263,26),Vector2(321,51),Vector2(287,94),Vector2(48,107),Vector2(8,84),Vector2(42,35)],
	"UtensilCup":[Vector2(29,33),Vector2(77,21),Vector2(99,31),Vector2(83,151),Vector2(46,159),Vector2(20,124),Vector2(29,33)],
	"ServePlate":[Vector2(21,17),Vector2(115,18),Vector2(152,56),Vector2(125,99),Vector2(23,112)],
	"PickPan":[Vector2(8,41),Vector2(19,17),Vector2(84,9),Vector2(130,22),Vector2(190,19),Vector2(196,31),Vector2(137,44),Vector2(122,69),Vector2(48,73),Vector2(8,41)],
	"Stove":[Vector2(45,23),Vector2(301,19),Vector2(321,78),Vector2(26,76),Vector2(45,23)],
}
var kitchen: Node
var canvas: Control
var window_note: Control
var cupboard_entry: Button
var fridge_entry: Button
var greeted := false
var back: Button
var fridge: Control
var station := "room"
var motion: Tween
var moving := false
var buttons := {}
var captions := {}

class ObjectButton extends Button:
	var contour := PackedVector2Array()
	var first_glimpse := 0.0:
		set(strength):
			first_glimpse = strength
			queue_redraw()
	func _ready() -> void:
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
	func owns_interaction_feedback() -> bool:
		return true
	func _draw() -> void:
		var engaged := is_hovered() or has_focus()
		var strength := 1.0 if engaged else first_glimpse
		if strength <= .01 or contour.is_empty():
			return
		var offset := Vector2(0, 1.5) if button_pressed else Vector2.ZERO
		var points := PackedVector2Array()
		for point: Vector2 in contour:
			points.append(point + offset)
		draw_polyline(points, Color(.31, .22, .16, .42 * strength), 5.8, true)
		draw_polyline(points, Color(1.0, .98, .91, .86 * strength), 2.6, true)

class PartButton extends TextureButton:
	var mask: BitMap
	var edge: ShaderMaterial
	func _ready() -> void:
		edge = ShaderMaterial.new()
		edge.shader = Edge
		material = edge
		mouse_entered.connect(_show_edge)
		focus_entered.connect(_show_edge)
		mouse_exited.connect(_clear_edge)
		focus_exited.connect(_clear_edge)
	func owns_interaction_feedback() -> bool:
		return true
	func _show_edge() -> void:
		edge.set_shader_parameter("radius_source_pixels", 2.5 * texture_normal.get_width() / maxf(size.x, 1))
	func _clear_edge() -> void:
		if not is_hovered() and not has_focus():
			edge.set_shader_parameter("radius_source_pixels", 0.0)
	func _has_point(point: Vector2) -> bool:
		if not Rect2(Vector2.ZERO,size).has_point(point):return false
		if mask==null:return true
		var px:=Vector2i(point / size * Vector2(mask.get_size()))
		return mask.get_bitv(px.clamp(Vector2i.ZERO,mask.get_size()-Vector2i.ONE))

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

func area(parent: Control,id: String,title: String,rect: Rect2,action: Callable) -> Button:
	var b:=ObjectButton.new()
	b.contour = PackedVector2Array(CONTOURS[id])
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

func _ready()->void:
	name="TruckInterior"
	clip_contents=true
	size=Vector2(1600,946)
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
	picture(canvas,Art.sky(int(kitchen.context.get("minute",540))),Rect2(310,104,995,557))
	var painted_room := Rect2(Vector2.ZERO, DESIGN)
	var room := Art.texture("room")
	picture(canvas, room, painted_room)
	_place_chef(room, painted_room)
	window_note = kitchen.make_truck_note(canvas, Rect2(1138, 202, 159, 202), 4)
	cupboard_entry = area(canvas,"OpenShelf",words("打开储物柜","Open the cupboard"),Rect2(0,0,245,490),zoom.bind("shelf"))
	fridge_entry = area(canvas,"OpenFridge",words("打开冰箱","Open the fridge"),Rect2(1420,298,180,551),zoom.bind("fridge"))
	area(canvas,"PrepBoard",words("在菜板上备菜","Work at the cutting board"),Rect2(579,692,389,116),prep.bind("knife"))
	area(canvas,"WashAtSink",words("使用水槽","Use the sink"),Rect2(247,680,328,122),prep.bind("sink"))
	area(canvas,"UtensilCup",words("拿锅铲","Pick up the spatula"),Rect2(88,470,113,173),prep.bind("spatula"))
	area(canvas,"ServePlate",words("摆盘","Plate the dish"),Rect2(0,690,160,130),prep.bind("plate"))
	picture(canvas,Art.texture("skillet"),Rect2(1012,649,202,101))
	area(canvas,"PickPan",words("拿平底锅","Use the skillet"),Rect2(1012,665,202,78),prep.bind("pan"))
	area(canvas,"Stove",words("用平底锅做菜","Cook at the skillet"),Rect2(1078,813,350,87),prep.bind("pan"))
	fridge=Control.new()
	fridge.name="OpenRefrigerator"
	fridge.size=DESIGN
	fridge.mouse_filter=MOUSE_FILTER_STOP
	add_child(fridge)
	picture(fridge,Art.texture("wall"),Rect2(0,0,1600,900))
	picture(fridge,Art.texture("fridge_open"),Rect2(293,0,1025,900))
	var stacking:=Art.parts().keys()
	stacking.reverse()
	for id: String in stacking:
		var part: Dictionary=Art.parts()[id]
		var r: Array=part.rect
		var pos:=Vector2(r[0],r[1])*.625
		var inside:bool=part.group=="fridge"
		if inside:pos.x+=293.0-540.0*.625
		var b:=PartButton.new()
		b.texture_normal=Art.texture(id)
		b.mask=BitMap.new()
		b.mask.create_from_image_alpha(b.texture_normal.get_image(),.10)
		b.ignore_texture_size=true
		b.stretch_mode=TextureButton.STRETCH_SCALE
		b.name="Pick_"+id
		b.position=pos
		b.size=Vector2(r[2],r[3])*.625
		b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		var title:=str(kitchen._definition(id).get("name",id))
		captions[id]=title
		b.accessibility_name=title
		b.tooltip_text=title
		b.pressed.connect(select.bind(id))
		(fridge if inside else canvas).add_child(b)
		buttons[id]=b
	fridge.hide()
	back=kitchen._dock_button(self,words("回到餐车","Back to the truck"),func():zoom("room"),142)
	back.position=Vector2(710,905)
	back.hide()
	var counter_button:Button=kitchen._dock_button(self,words("在台面做饭","Work at the counter"),prep.bind("counter"),158)
	counter_button.position=Vector2(1385,905)
	counter_button.name="WorkAtCounter"
	var supplies:Button=kitchen._dock_button(self,words("其余库存","Other supplies"),other_stock,138)
	supplies.position=Vector2(39,905)
	refresh()

func _place_chef(room: Texture2D, painted_room: Rect2) -> void:
	var chef := Cast.portrait("chef_source.jpg")
	chef.name = "TruckCook"
	chef.position = Vector2(805, 333)
	chef.size = Vector2(270, 664)
	canvas.add_child(chef)
	var silhouette := PackedVector2Array([
		Vector2(759, 722), Vector2(989, 720), Vector2(1103, 699),
		Vector2(1103, 900), Vector2(759, 900),
	])
	var front := Foreground.foreground(canvas, room, painted_room, silhouette)
	front.name = "WorktopForeground"

func introduce_storage() -> void:
	if greeted or not visible or station != "room":
		return
	greeted = true
	var cue := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	cue.tween_property(fridge_entry, "first_glimpse", .8, .34).set_delay(.25)
	cue.tween_property(cupboard_entry, "first_glimpse", .8, .34).set_delay(.48)
	cue.chain().tween_interval(.48)
	cue.chain().tween_property(fridge_entry, "first_glimpse", 0.0, .5)
	cue.parallel().tween_property(cupboard_entry, "first_glimpse", 0.0, .5)

func other_stock()->void:
	if moving:return
	kitchen._show_pantry()

func refresh()->void:
	if not is_instance_valid(canvas):return
	for id:String in buttons:
		var stocked:=bool(kitchen._stock.get(id,true))
		var held:bool=is_instance_valid(kitchen.world._held) and kitchen.world._held.get_meta("id","")==id
		var b:TextureButton=buttons[id]
		b.visible=stocked or held
		b.modulate.a=1.0 if stocked else .3
		b.tooltip_text=captions[id] if stocked else words("放回原位","Return to its place")

func reveal()->void:
	if motion:motion.kill()
	station="room"
	moving=false
	canvas.scale=Vector2.ONE
	canvas.position=Vector2.ZERO
	back.hide()
	fridge.hide()
	modulate.a=1
	kitchen.hud.hide()
	kitchen.world.set_controls_enabled(false, not kitchen.modal.visible)
	refresh()
	show()

func zoom(next:String)->void:
	if moving:return
	moving=true
	station=next
	kitchen.world.audio.play_effect("tap", .28)
	var k:=1.0 if next=="room" else (1.65 if next=="shelf" else 1.32)
	var offset:=Vector2.ZERO if next=="room" else (Vector2.ZERO if next=="shelf" else Vector2(1600*(1-k),-150))
	if motion:motion.kill()
	motion=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(canvas,"scale",Vector2.ONE*k,.28)
	motion.tween_property(canvas,"position",offset,.28)
	if next=="fridge":
		fridge.show()
		fridge.modulate.a=0
		motion.tween_property(fridge,"modulate:a",1.0,.21).set_delay(.12)
	elif fridge.visible:
		motion.tween_property(fridge,"modulate:a",0.0,.17)
	back.visible=next!="room"
	motion.chain().tween_callback(func():
		fridge.visible=station=="fridge"
		moving=false
		refresh())

func select(id:String)->void:
	if moving:return
	if not kitchen._stock.get(id,true):
		if is_instance_valid(kitchen.world._held):kitchen._return_to_storage(kitchen.world._held,true)
		refresh()
		return
	if station=="room" and Art.parts()[id].group=="shelf" and buttons[id].position.y<495:
		zoom("shelf")
		return
	if is_instance_valid(kitchen.world._held):
		prep("counter")
		return
	# The same sprite leaves the painted slot and becomes the physical ingredient.
	var button: TextureButton = buttons[id]
	var from_slot := button.get_global_transform_with_canvas()
	var stock_rect := from_slot * Rect2(Vector2.ZERO, button.size)
	var factor := maxf(stock_rect.size.x, stock_rect.size.y) / 78.0
	var pose := Transform2D(0, Vector2.ONE * factor, 0, stock_rect.get_center())
	kitchen._take_ingredient(kitchen._definition(id), Vector2.INF, {"transform": pose, "shelf_texture": button.texture_normal, "rest_angle": deg_to_rad(float(Art.parts()[id].get("shelf_rotation_degrees", 0)))})
	if is_instance_valid(kitchen.world._held) and kitchen.world._held.get_meta("id") == id:
		button.hide()
		prep("counter")

func prep(which:String)->void:
	if moving:return
	moving=true
	if which == "spatula" or which == "pan":
		kitchen.world.audio.play_effect("pan", .22)
	elif which in ["knife", "sink", "plate"]:
		kitchen.world.audio.play_effect("tap", .24)
	kitchen.hud.show()
	if motion:motion.kill()
	motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(self,"modulate:a",0.0,.23)
	motion.tween_callback(func():
		hide()
		moving=false
		activate(which))

func activate(which:String)->void:
	kitchen.world.set_controls_enabled(true)
	if which=="knife" and not is_instance_valid(kitchen.world._held):
		kitchen.world.pickup_knife_at_cursor()
	elif which=="spatula" and not is_instance_valid(kitchen.world._held):
		var spatula:Node2D=kitchen.world._spatula
		var grip_point:Vector2 = spatula.art_rect().position + spatula.art_rect().size*Vector2(.72,.50)
		spatula.take(kitchen.world.to_local(spatula.to_global(grip_point)),true)
	elif which=="plate":kitchen._show_plating()




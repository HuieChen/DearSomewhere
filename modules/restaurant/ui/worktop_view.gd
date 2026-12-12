extends Control
## The counter, masks, fire dial and hands share this view of the physical table.
## A CanvasLayer projects depth without changing gravity, supports or the stove grip.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sink = preload("res://modules/restaurant/world/sink_faucet.gd")
const VIEW := Transform2D(Vector2.RIGHT,Vector2(0,1.72),Vector2(0,-705))
const TRAY := ["carrot","mushroom","bell_pepper_yellow","potato","onion","zucchini"]
var room: Control
var slots := {}
var board: Rect2

func _ready() -> void:
	name = "Worktop"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = room.canvas.size
	board = VIEW * room.kitchen.world.cutting_board.rect()

func _draw() -> void:
	var wood := Art.texture("worktop")
	var edge := Color("a37a50")
	var rim := Color("f9e4bc")
	var shade := Color("784c3036")
	# Cropped original upper cabinets and fridge stay put. A broad slab runs
	# from the service window down to the front of the truck.
	draw_rect(Rect2(0,327,1423,514),edge)
	draw_texture_rect(wood,Rect2(0,333,1423,494),false)
	draw_rect(Rect2(0,329,1423,7),rim)
	draw_rect(Rect2(0,815,1423,12),Color("dec096"))
	# The live utensil cup face is painted by the world in front of the handles.
	draw_texture_rect(wood,Rect2(0,128,196,245),false)
	draw_rect(Rect2(0,125,196,7),edge)
	draw_rect(Rect2(195,125,6,210),edge)
	draw_rect(Rect2(0,841,1600,59),Color("b6885e"))
	draw_rect(Rect2(1423,815,177,26),edge)
	draw_texture_rect(wood,Rect2(1423,698,177,117),false)
	draw_rect(Rect2(1423,815,177,12),Color("dec096"))
	draw_texture_rect(Art.texture("basin"),VIEW*Sink.BASIN_RECT,false)
	draw_rect(Rect2(board.position+Vector2(12,14),board.size-Vector2(21,12)),shade)
	draw_texture_rect(Art.texture("board"),board,false)
	# A low ingredient rail, with the same produce and stock as the fridge.
	for i in TRAY.size():
		var box := cell(i)
		draw_rect(box.grow(3),edge)
		draw_rect(box,Color("f9e2bd"))
		draw_rect(box.grow(-6),Color("cfaa78"))
		draw_rect(box.grow_individual(-6,-12,-6,-6),Color("e1c095"))
		draw_line(box.position+Vector2(11,box.size.y-10),box.end-Vector2(11,10),shade,2,true)

func cell(i: int) -> Rect2:
	return Rect2(249+118*i,346,112,94)

func set_up_slots() -> void:
	for i in TRAY.size():
		var id:String=TRAY[i]
		var source=room.buttons[id]
		var part=source.get_script().new()
		part.name="Rail_"+id
		part.art=source.art
		part.mask=source.mask
		part.ignore_texture_size=true
		part.size=source.art.get_size()*(96.0/maxf(source.art.get_width(),source.art.get_height()))
		if part.size.y>80:part.size*=80.0/part.size.y
		part.position=cell(i).get_center()-part.size*.5
		part.accessibility_name=source.accessibility_name
		part.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		part.pressed.connect(room.select.bind(id,Vector2.INF,part))
		room.canvas.add_child(part)
		slots[id]=part

func sync() -> void:
	var active:bool=room.station=="room" and not room.moving
	visible=active
	for id:String in slots:
		var slot=slots[id]
		var original=room.buttons[id]
		slot.visible=active and original.visible
		slot.moving_art.visible=original.moving_art.visible
		slot.mouse_filter=original.mouse_filter
		slot.focus_mode=original.focus_mode
		slot.accessibility_name=original.accessibility_name

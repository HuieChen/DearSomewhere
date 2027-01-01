extends Control

# The plate and the rack share one bottle selection and one dispenser.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")
const TruckArt = preload("res://modules/restaurant/assets/truck_art.gd")
const COLUMNS := 6
const ROW_HEIGHT := 134.0
const JAR_HEIGHT := 112.0
const BORDER := 6.0
var _wood: Texture2D
var _plate: Control
var _list: OptionButton
var _jars: Array[Texture2D] = []
var _hover := -1
var _lift := 0.0
var _away := -1
var _picked := -1
var _previous := -1
var _previous_mode := ""
var _empty_caption := ""

func setup(plate: Control, menu: OptionButton) -> void:
	name = "PlateJars"
	_plate = plate
	_list = menu
	_wood = TruckArt.texture("board")
	custom_minimum_size.y = 2.0 * BORDER + ROW_HEIGHT * ceilf(menu.item_count / float(COLUMNS))
	for i in menu.item_count:
		var id := str(menu.get_item_metadata(i))
		_jars.append(Art.food(Art.art_id(plate.game._definition(id))))
	mouse_exited.connect(_point_to.bind(-1))
	menu.item_selected.connect(func(_index: int): queue_redraw())
	plate.mode_changed.connect(func(_mode: String): queue_redraw())
	plate.jar_cancelled.connect(_restore_tool)

func _restore_tool() -> void:
	if _previous >= 0 and not _list.is_item_disabled(_previous):
		_list.select(_previous)
		_plate.sauce_id = str(_list.get_item_metadata(_previous))
		_plate.mode = _previous_mode
	else:
		# The last drop disables its jar before the deferred deselection.
		# Cancelling a same-frame swap must not keep the replacement.
		_plate.clear_jar(_list)
		_empty_caption = _list.text
	queue_redraw()

func _jar_rect(index: int) -> Rect2:
	var slot := _slot(index)
	var extent := _jars[index].get_size()
	extent *= minf((slot.size.x - 8) / extent.x,JAR_HEIGHT / extent.y)
	return Rect2(Vector2(slot.get_center().x,slot.end.y - 10.0) - Vector2(extent.x*.5,extent.y),extent)

func _slot(index: int) -> Rect2:
	var width := (size.x - 2.0 * BORDER) / COLUMNS
	return Rect2(BORDER + (index % COLUMNS) * width, BORDER + floorf(float(index) / COLUMNS) * ROW_HEIGHT, width, ROW_HEIGHT)

func _target(at: Vector2) -> int:
	for i in _jars.size():
		if _slot(i).has_point(at): return i
	return -1

func _point_to(index: int) -> void:
	if index == _hover: return
	if _hover < 0 and _list.selected < 0: _empty_caption = _list.text
	_hover = index
	_lift = 0.0
	var active := index >= 0 and not _list.is_item_disabled(index)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if active else CURSOR_ARROW
	var caption := index if index >= 0 else _list.selected
	if caption >= 0: _list.text = _list.get_item_text(caption)
	else: _list.text = _empty_caption
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not _plate.drawing:
		_point_to(_target(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _target(event.position)
		if i < 0 or _list.is_item_disabled(i) or not is_instance_valid(_jars[i]): return
		if _hover < 0 and _list.selected < 0: _empty_caption = _list.text
		_previous = _list.selected
		_previous_mode = _plate.mode
		_picked = i
		_point_to(-1)
		_list.select(i)
		_list.item_selected.emit(i)
		var to_plate := _plate.get_global_transform_with_canvas().affine_inverse() * get_global_transform_with_canvas()
		_plate.take_jar(to_plate * event.position, to_plate * _jar_rect(i))
		accept_event()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var away := _picked if _plate.carrying_jar() else -1
	if _away != away:
		_away = away
		queue_redraw()
	if _hover >= 0 and _lift < 1.0 and not _list.is_item_disabled(_hover):
		_lift = minf(1.0, _lift + delta * 9.0)
		queue_redraw()

func _draw() -> void:
	if _jars.is_empty(): return
	var frame := Rect2(Vector2.ZERO, size)
	draw_style_box(UI.label_stock(Color("915b38"),Vector2.ZERO), frame)
	draw_style_box(UI.label_stock(Color("dbad72"),Vector2.ZERO), frame.grow(-3))
	for i in _jars.size():
		var slot := _slot(i)
		if i % COLUMNS == 0:
			var board := Rect2(BORDER,slot.position.y,size.x - 2.0 * BORDER,ROW_HEIGHT)
			draw_texture_rect_region(_wood,board,Rect2(60,6,324,92),Color("fff0d5"))
			draw_rect(Rect2(BORDER,board.position.y,board.size.x,6),Color("764528",.22))
			draw_rect(Rect2(BORDER,board.end.y - 7,board.size.x,7),Color("8a5536"))
			draw_rect(Rect2(BORDER,board.end.y - 8,board.size.x,4),Color("efc488"))
		var foot := Vector2(slot.get_center().x,slot.end.y - 10.0)
		var selected: bool = _plate.mode == "sauce" and i == _list.selected
		if selected or _hover == i:
			draw_style_box(UI.label_stock(Color("fff2c0",.65 if selected else .37),Vector2.ZERO),slot.grow_individual(-3,-3,-3,-8))
		if selected: draw_rect(Rect2(foot.x - 21,foot.y + 2,42,5),Color("ffdc83"))
		if _away == i or not is_instance_valid(_jars[i]): continue
		var lift := (1.0 - pow(1.0 - _lift,3)) * 9.0 if _hover == i else 0.0
		var jar := _jar_rect(i)
		draw_set_transform(foot,0,Vector2(1,.19))
		draw_circle(Vector2(1,1),jar.size.x*.44 - lift*.30,Color("613c26",.26),true,-1,true)
		draw_set_transform(Vector2.ZERO)
		jar.position.y -= lift
		var tint := Color.WHITE if not _list.is_item_disabled(i) else Color(1,1,1,.36)
		draw_texture_rect(_jars[i],jar,false,tint)

extends Control

signal closed
signal cue(kind: String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Ink = preload("res://scripts/tarot/shop_ink.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const WORDS = "res://data/tarot_table/answer_book.json"
# Front edge of the closed volume. Each horizontal layer is one depth,
# with the cover at the top and the final sheet at the bottom.
const FORE_EDGE := Rect2(510,586,580,115)
const FIBRE = preload("res://scripts/ui/paper_fibre.gd")
var contact_x := 800.0
var edge_hover := false
var fore_lift:=0.0
var fore_motion:Tween
var edge_fraction := 0.0
var tilting := 0.0
var choosing_by_key := false
var return_mark := 0
const OPEN := Rect2(268,134,1064,568)
const PAGE_EDGES := Rect2(268,684,1064,38)
const JACKET = preload("res://scripts/bookshop/press_jacket.gd")
const INK := Color("#423035")
var boards: SubViewport
const GOLD := JACKET.GOLD
const PAPER := Color("#fcf0d7")
const LINEN := Color("#592e49")
const SPINE := 800.0
const ROWS := 12
const COLS := 32
const GRAIN := Color(1,1,1,.215)
var closing := false
const FACE_POINTS := (ROWS+1)*(COLS+1)
var locale := "zh"
var cover_only := false
var on_pile := false
var entries: Array
var page := -1
var marked := 0
var thumbing := false
var drag_side := 0
var drag_origin := Vector2.ZERO
var turn := 0.0
var target := -1
var motion: Tween
var opening := false
var answer: Label
var turning_leaf: Control
var guide: Label
var close_cover: Button
var table: Texture2D
var coast: Texture2D
var cover: Texture2D
var sheet_atlas: SubViewport
var vertices := PackedVector2Array()
var texcoords := PackedVector2Array()
var tones := PackedColorArray()
var faces := PackedInt32Array()
var sheet_print: Control
var sheet_words: Label
var grabbed_depth := 1.0
var grabbed_height := .9
var lift_y := 0.0
var furthest_pull := 0.0
var last_sample := Vector2.ZERO
var last_sample_ms := 0
var inward_speed := 0.0
var hover_corner := Vector2.ZERO
var last_rustle := 0
var shown_turn := 0.0
var shown_lift := 0.0

func words(zh: String, en: String) -> String:
	return en if locale == "en" else zh

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cover = Bitmap.texture("res://assets/authoring/tarot_table/answer_book_cover.png")
	_make_board()
	if cover_only:
		if not on_pile: coast = Bitmap.texture("res://assets/authoring/coastal_shop_interiors_20261206/tarot_shop.webp")
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process_input(false)
		return
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	entries = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	table = Bitmap.texture("res://assets/authoring/tarot_table/cloth.webp")
	answer = UI.label(self,"",Rect2(864,278,386,242),38,INK)
	answer.add_theme_font_override("font", JACKET.PEN)
	answer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	answer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	answer.name = "PrintedAnswer"
	_build_sheet()
	turning_leaf = Control.new()
	turning_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(turning_leaf,self,Rect2(0,0,1600,900))
	turning_leaf.draw.connect(_leaf_art)
	mouse_exited.connect(func():
		hover_corner = Vector2.ZERO
		edge_hover = false
		queue_redraw())
	guide = UI.label(self,"",Rect2(200,750,1200,60),23,Ink.INK)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.add_theme_font_override("font",UI.ACTION_FONT)
	guide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_cover = Ink.paper_action(self,words("合上书","Close book"),Rect2(665,781,270,62),_shut)
	close_cover.name = "CloseCover"
	var leave := Ink.paper_action(self,"×",Rect2(1462,57,74,62),request_close)
	leave.name = "PutBookDown"
	leave.add_theme_font_size_override("font_size",44)
	leave.accessibility_name = words("放回桌上","Put the book down")
	get_window().focus_exited.connect(_cancel_gesture)
	_refresh()
	grab_focus()

func _refresh() -> void:
	answer.visible = page >= 0
	close_cover.visible = page >= 0
	if page >= 0:
		_set_print(answer,page)
	guide.text = words("心里问一句“要不要……”或“会不会……”，沿书口挑一页。","Think of a yes or no question. Pick a spot along the page edges.")
	guide.visible = page < 0 and not opening
	accessibility_name = words("答案之书","Book of Answers")
	var controls := words("沿书边拖动选页。拖左右页边或按左右键翻一页，按翻页键跳二十页。","Slide along the edge to pick a page. Drag either outer edge or use the arrows for one page. Page Up and Page Down skip twenty.")
	accessibility_description = (answer.text + " " + controls) if page >= 0 else guide.text + " " + words("方向键选页，回车翻开。","Choose with the arrows and press Enter to open.")
	queue_redraw()
	turning_leaf.queue_redraw()

func request_close() -> void:
	cue.emit("paper")
	closed.emit()

func _shut() -> void:
	if opening or page < 0: return
	var previous := page
	if motion and motion.is_valid(): motion.kill()
	closing = true
	opening = true
	thumbing = false
	target = previous
	page = -1
	drag_side = 1
	tilting = 1.0
	hover_corner = Vector2.ZERO
	close_cover.hide()
	_prepare_sheet(previous)
	_paint_turn(1.0)
	cue.emit("paper")
	motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_paint_turn,1.0,0.0,.54)
	motion.tween_method(func(value:float):
		answer.hide()
		tilting = value
		queue_redraw()
		turning_leaf.queue_redraw(),1.0,0.0,.17)
	motion.tween_callback(_finish_shut)

func _finish_shut() -> void:
	if fore_motion and fore_motion.is_valid():fore_motion.kill()
	fore_lift=0.0
	closing = false
	if motion and motion.is_valid(): motion.kill()
	page = -1
	edge_hover = false
	choosing_by_key = false
	tilting = 0
	target = -1
	opening = false
	turn = 0
	drag_side = 0
	thumbing = false
	hover_corner = Vector2.ZERO
	answer.position.x = 1066-answer.size.x*.5
	answer.modulate.a = 1
	_refresh()
	grab_focus()

func _cancel_gesture() -> void:
	if thumbing:
		marked = return_mark
		if page<0:_part_fore_edge(0.0)
	edge_hover = false
	thumbing = false
	hover_corner = Vector2.ZERO
	if drag_side != 0 and not (motion and motion.is_running()): _settle(false)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	# Closing is reversible. A second selection must not be eaten by the animation.
	if closing and (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_finish_shut()
	if (thumbing or drag_side != 0) and not (motion and motion.is_running()):
		if event is InputEventMouseButton and event.canceled:
			_cancel_gesture()
			return
	if event is InputEventKey and event.pressed:
		if event.keycode != KEY_ESCAPE and (thumbing or drag_side != 0):
			return
		match event.keycode:
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				if thumbing or (drag_side != 0 and not (motion and motion.is_running())): _cancel_gesture()
				else: request_close()
				return
			KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END:
				if motion and motion.is_running(): return
				var step := 1 if event.keycode in [KEY_RIGHT, KEY_DOWN, KEY_PAGEDOWN] else -1
				if page < 0:
					choosing_by_key = true
					marked = clampi(marked + step * (20 if event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN] else 1), 0, entries.size()-1)
					if event.keycode == KEY_HOME: marked = 0
					if event.keycode == KEY_END: marked = entries.size()-1
					_rustle()
					queue_redraw()
				else:
					var chosen := page + step
					match event.keycode:
						KEY_HOME: chosen = 0
						KEY_END: chosen = entries.size()-1
						KEY_PAGEUP, KEY_PAGEDOWN: chosen = page + step*20
					_turn_to(chosen)
			KEY_ENTER, KEY_SPACE:
				if page >= 0 or (get_viewport().gui_get_focus_owner() != self): return
				if not event.echo: _open_at(marked)
			_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and (thumbing or drag_side != 0):
		if motion and motion.is_running(): return
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT): return
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if thumbing: _thumb(at)
		else: _move_corner(at)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if not thumbing and drag_side == 0: return
		if motion and motion.is_running(): return
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if thumbing:
			_thumb(at)
			if page < 0: _open_at(marked)
			else:
				thumbing = false
				_turn_to(marked)
				queue_redraw()
		else:
			_move_corner(at)
			var flick := inward_speed > 780.0 and turn > .07 and Time.get_ticks_msec() - last_sample_ms < 90
			_settle(turn >= .25 or flick or furthest_pull < 8)
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and page < 0 and not opening and not thumbing:
		var was := edge_hover
		edge_hover = FORE_EDGE.has_point(event.position)
		if edge_hover:
			contact_x = event.position.x
			edge_fraction = _depth(event.position)
			choosing_by_key = false
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if edge_hover else CURSOR_ARROW
		if was or edge_hover: queue_redraw()
		return
	if event is InputEventMouseMotion and page >= 0 and drag_side == 0 and not thumbing:
		var p: Vector2 = event.position
		var side := signf(p.x-SPINE)
		var corner := _page_corner_at(p)
		var available := page + int(side) >= 0 and page + int(side) < entries.size()
		var hovered := corner if available else Vector2.ZERO
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hovered!=Vector2.ZERO or PAGE_EDGES.has_point(p) else CURSOR_ARROW
		if hover_corner != hovered:
			hover_corner = hovered
			queue_redraw()
		return
	if not event is InputEventMouseButton or not event.pressed: return
	if thumbing or drag_side != 0 or (motion and motion.is_running()): return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if page >= 0: _turn_page(step)
		else:
			if edge_hover and not choosing_by_key: marked = roundi(edge_fraction * (entries.size()-1))
			choosing_by_key = true
			marked = clampi(marked + step,0,entries.size()-1)
			_rustle()
			queue_redraw()
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		if page >= 0 and _page_corner_at(event.position) != Vector2.ZERO:
			var side := 1 if event.position.x > SPINE else -1
			if _start_turn(side,event.position): accept_event()
		elif (page < 0 and FORE_EDGE.grow(6).has_point(event.position)) or (page >= 0 and PAGE_EDGES.has_point(event.position)):
			return_mark = marked
			thumbing = true
			if page<0:_part_fore_edge(1.0)
			choosing_by_key = false
			_thumb(event.position)
			queue_redraw()
			accept_event()

func _page_corner_at(at: Vector2) -> Vector2:
	if not OPEN.has_point(at): return Vector2.ZERO
	var corner := Vector2(OPEN.position.x if at.x < SPINE else OPEN.end.x,
			OPEN.position.y if at.y < OPEN.get_center().y else OPEN.end.y)
	if at.distance_to(corner) <= 85: return corner
	# The foot of the book is a separate stack selector. Keep it accessible.
	if absf(at.x-corner.x) <= 56.0 and not PAGE_EDGES.has_point(at):
		return Vector2(corner.x,at.y)
	return Vector2.ZERO

# The fore-edge is cut at a slight slant. At small window sizes a horizontal
# movement can still find the leaves between two neighbouring screen rows.
func _slope(x:float) -> float:
	return clampf((x-800.0)/FORE_EDGE.size.x,-.5,.5)*7.0

func _depth(point:Vector2) -> float:
	return clampf((point.y-FORE_EDGE.position.y-_slope(point.x))/FORE_EDGE.size.y,0.0,1.0)

func _part_fore_edge(value:float)->void:
	if fore_motion and fore_motion.is_valid():fore_motion.kill()
	fore_motion=create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	fore_motion.tween_method(func(x:float):
		fore_lift=x
		queue_redraw(),fore_lift,value,.14)

func _thumb(at: Vector2) -> void:
	contact_x = clampf(at.x,FORE_EDGE.position.x,FORE_EDGE.end.x)
	var depth := _depth(at) if page < 0 else clampf((at.x-PAGE_EDGES.position.x)/PAGE_EDGES.size.x,0,1)
	var next := roundi(depth * (entries.size()-1))
	queue_redraw()
	if next != marked:
		marked = next
		_rustle()
		queue_redraw()

func _rustle() -> void:
	var now := Time.get_ticks_msec()
	if now - last_rustle >= 115:
		cue.emit("journal_turn")
		last_rustle = now

func _open_at(index: int) -> void:
	if motion and motion.is_running(): return
	thumbing = false
	opening = true
	guide.hide()
	target = clampi(index,0,entries.size()-1)
	drag_side = 1
	turn = 0
	grabbed_depth = 1.0
	grabbed_height = .88
	lift_y = 0
	edge_hover = false
	_prepare_sheet(target)
	cue.emit("paper")
	# First level the book, then hinge the selected stack around its spine.
	motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(func(value: float):
		tilting = value
		queue_redraw(), 0.0, 1.0, .21)
	motion.tween_callback(_settle.bind(true))

func _start_turn(side: int, at := Vector2.ZERO, destination := -1) -> bool:
	var next := page + side if destination < 0 else destination
	if drag_side != 0 or next < 0 or next >= entries.size(): return false
	target = next
	drag_side = side
	turn = 0
	hover_corner = Vector2.ZERO
	drag_origin = at if at != Vector2.ZERO else Vector2(SPINE+side*525,650)
	grabbed_depth = clampf(absf(drag_origin.x-SPINE)/532.0,.05,1.0)
	grabbed_height = clampf((drag_origin.y-134)/564.0,0,1)
	shown_turn = 0.0
	shown_lift = 0.0
	last_sample = drag_origin
	last_sample_ms = Time.get_ticks_msec()
	inward_speed = 0
	lift_y = 0
	furthest_pull = 0
	_prepare_sheet(page if side > 0 else target)
	return true

func _turn_to(index: int) -> void:
	index = clampi(index,0,entries.size()-1)
	if index != page and _start_turn(signi(index-page),Vector2.ZERO,index):
		_settle(true)

func _turn_page(side: int) -> void:
	if _start_turn(side): _settle(true)

func _move_corner(at: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if at != last_sample:
		inward_speed = (last_sample.x-at.x)*drag_side*1000.0/maxi(1,now-last_sample_ms)
		last_sample = at
		last_sample_ms = now
	furthest_pull = maxf(furthest_pull,at.distance_to(drag_origin))
	lift_y = clampf(at.y-drag_origin.y,-105,105)
	_paint_turn(clampf((drag_origin.x-at.x)*drag_side/(1064.0*grabbed_depth),0,1))

func _paint_turn(value: float) -> void:
	turn = value
	if target >= 0 and (opening or page >= 0):
		answer.visible = true
		_set_print(answer,target if drag_side > 0 else page)
		answer.position.x = 1066-answer.size.x*.5-(260.0*(1.0-turn) if opening else 0.0)
	queue_redraw()
	turning_leaf.queue_redraw()

func _settle(commit: bool) -> void:
	# A short flick can begin and end between two rendered frames. Decide the
	# destination from the full gesture, then show the trip from the last frame.
	if not opening and absf(turn-shown_turn) > .12:
		turn = move_toward(shown_turn,turn,.08)
		lift_y = move_toward(shown_lift,lift_y,16.0)
	var start_lift := lift_y
	if commit and not opening: _rustle()
	motion = create_tween()
	var end := 1.0 if commit else 0.0
	var start := turn
	var remaining:=absf(end-start)
	var duration:=.16+.32*remaining if commit else .16+.24*remaining
	if opening:duration=.66
	var from_corner:=clampf((.5-grabbed_height)*2,-1,1)
	var arch:=from_corner*(103.0 if commit else 12.0)*remaining
	# Do not skip the arc on a sub-frame flick. The free corner leads the
	# first half of a tap, then relaxes as the sheet settles on the left.
	motion.tween_method(func(weight: float):
		var sweep:=weight*weight*(3.0-2.0*weight) if start<.11 else 1.0-pow(1.0-weight,2.0)
		lift_y = lerpf(start_lift,0.0,sweep)+arch*sin(PI*sweep)
		_paint_turn(lerpf(start,end,sweep)),0.0,1.0,duration)
	motion.tween_callback(func():
		if commit: page = target
		marked = maxi(0,page)
		drag_side = 0
		target = -1
		opening = false
		turn = 0.0
		answer.modulate.a = 1
		_refresh())

func _round_box(rect: Rect2, color: Color, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box,rect)

func _center(text: String, center: Vector2, px: int, color: Color) -> void:
	draw_string(UI.ACTION_FONT,Vector2(center.x-255,center.y),text,HORIZONTAL_ALIGNMENT_CENTER,510,px,color)

func _star(pos: Vector2, radius: float, color: Color) -> void:
	_draw_star(self,pos,radius,color)

func _draw_star(canvas: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(pos+Vector2.UP.rotated(i*PI/4.0)*radius*(1.0 if i%2==0 else .24))
	canvas.draw_colored_polygon(points,color)

# The closed prop samples the plum book painted beside the shop candle.
func _shop_book(rect: Rect2) -> void:
	var pixels := PackedVector2Array([
		Vector2(1766,1055),Vector2(1919,1000),Vector2(2164,1070),
		Vector2(2156,1120),Vector2(2166,1127),Vector2(1992,1200),
		Vector2(1775,1112),Vector2(1766,1099)
	])
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	for point in pixels:
		shape.append(rect.position+(point-Vector2(1766,1000))/Vector2(400,200)*rect.size)
		uv.append(point/Vector2(2528,1685))
	if coast: draw_polygon(shape,PackedColorArray([Color.WHITE]),uv,coast)
	if cover:
		var face := PackedVector2Array()
		for point:Vector2 in [pixels[0],pixels[1],pixels[2],Vector2(1986,1143)]:
			face.append(rect.position+(point-Vector2(1766,1000))/Vector2(400,200)*rect.size)
		draw_polygon(face,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),boards.get_texture())

func _make_board() -> void:
	# Render once and reuse on the shop counter, the tilted case and the moving board.
	boards = SubViewport.new()
	boards.disable_3d = true
	boards.transparent_bg = true
	boards.gui_disable_input = true
	boards.size = Vector2i(840,1050) if not cover_only else Vector2i(160,200)
	boards.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(boards)
	var print_face := Control.new()
	print_face.size = Vector2(560,700)
	print_face.scale = Vector2.ONE * boards.size.x/560.0
	boards.add_child(print_face)
	print_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_face.draw.connect(_imprint.bind(print_face))

func _imprint(c:Control) -> void:
	var rect := Rect2(0,0,560,700)
	if cover: c.draw_texture_rect(cover,rect,false)
	else: c.draw_rect(rect,LINEN)
	var title:=words("答案之书","Book of Answers")
	var points:=72 if locale=="zh" else 49
	while JACKET.SERIF.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>433: points-=1
	# The same plate appears on the table, on the shelf and on the turning cover.
	# Keep the moon and the gold star clear of both language editions.
	var at:=Vector2(77,223)
	c.draw_string(JACKET.SERIF,at+Vector2(0,2),title,HORIZONTAL_ALIGNMENT_CENTER,444,points,Color("3f1d38"))
	c.draw_string(JACKET.SERIF,at,title,HORIZONTAL_ALIGNMENT_CENTER,444,points,JACKET.IVORY)
	if not cover_only:
		c.draw_string(JACKET.SERIF,Vector2(77,275),"S O L M E R E",HORIZONTAL_ALIGNMENT_CENTER,444,17,GOLD)

func _binding(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_texture_rect(boards.get_texture(),rect,false)

func _draw() -> void:
	if cover_only:
		if on_pile or coast:_shop_book(Rect2(Vector2.ZERO,size))
		return
	if table == null: return
	draw_texture_rect(table,Rect2(0,0,1600,900),false)
	if page < 0 and (not opening or tilting < 1.0):
		_closed_art()
	else:
		var offset := -260.0*(1.0-turn) if opening else 0.0
		draw_set_transform(Vector2(offset,0))
		_open_art()
		draw_set_transform(Vector2.ZERO)
		if opening:
			# Only the right stack rests on the table while the other one is
			# in the air. Its leather and paper edges move with the lifted board.
			var until := SPINE+offset
			var mask := Rect2(0,0,until,900)
			draw_texture_rect_region(table,mask,Rect2(0,0,table.get_width()*until/1600.0,table.get_height()))

func _closed_art() -> void:
	var tilt := tilting if opening else 0.0
	var gap:=fore_lift*(1.0-tilt)*15.0
	var thickness := lerpf(FORE_EDGE.size.y,12.0,tilt)+gap
	var near := lerpf(FORE_EDGE.position.y,698.0,tilt)-gap
	var half := lerpf(FORE_EDGE.size.x*.5,262.0,tilt)
	var base := near+thickness
	var left := 800-half
	var width := 2.0*half
	var margin := lerpf(23.0,5.0,tilt)
	var outer := left-margin
	var span := width+2*margin
	# A continuous case wraps around the page block. The end of the rounded
	# spine overlaps both boards, including the frame before the cover rises.
	for i in 5:
		var r := 4.0*i
		_round_box(Rect2(outer+9-r,near-38,span+r*2,base-near+65+r),Color("1b0d221f"),14+i)
	_round_box(Rect2(outer,base-15,span,35),Color("351b33"),10)
	_round_box(Rect2(outer+1,base-17,span-2,29),LINEN,9)
	draw_line(Vector2(left,base+9),Vector2(800+half+margin-8,base+9),Color("83516a"),2,true)
	_round_box(Rect2(outer,near-21,margin+24,thickness+40),Color("40203a"),11)
	_round_box(Rect2(outer+4,near-18,margin+18,thickness+30),LINEN,9)
	# The end of the page block is solid. Rubbed edges are denser at the
	# boards. No per-strip X jitter or open gaps between adjacent sheets.
	draw_rect(Rect2(left-1,near-9,width+2,thickness+10),Color("e8cea0"))
	for i in 12:
		var value := float(i)/11.0
		var tint := Color("c3a374").lerp(Color("f9e8c5"),sin(PI*value)*.80+.16)
		draw_rect(Rect2(left,near+thickness*i/12.0,width,thickness/12.0+1),tint)
	var binding := clampf(margin*.73,3.0,16.0)
	# A shallow, rounded fore-edge. Successive signatures bow together.
	for i in 18:
		var v := (i+.4)/18.0
		var edge := PackedVector2Array()
		for j in 17:
			var u := j/16.0
			var rise := sin(u*PI)*(1.0+cos(v*PI)*2.4)+.7*sin(5*u+v)
			edge.append(Vector2(left+binding+(width-binding)*u,near+thickness*v+rise*(1-tilt)))
		draw_polyline(edge,Color("98724a",.18 if i%4==0 else .095),1.1,true)
		if i%4==0:
			for j in edge.size():edge[j].y+=1.65
			draw_polyline(edge,Color("fff9e4",.48),1.2,true)
	draw_texture_rect(FIBRE.MASK,Rect2(left,near,width,thickness),false,Color(1,1,1,.15))
	for i in 8:
		var shade := Color("643853").lerp(Color("caab82"),float(i)/8.0)
		draw_rect(Rect2(left-2+binding*i/8,near-1,binding/8+1,thickness+2),shade)
	# Wrap the end of the spine into both boards with a turned cloth lip.
	var lip:=PackedVector2Array()
	var inner:=PackedVector2Array()
	for i in 19:
		var f := float(i)/18.0
		var x := outer+4+8.0*pow(2.0*f-1,2)
		var y := lerpf(near-9.0,base+8.0,f)
		lip.append(Vector2(x,y))
		inner.append(Vector2(left+binding*.4-3.5*sin(f*PI),y))
	draw_polyline(lip,Color("ac7890"),1.9,true)
	draw_polyline(inner,Color("452239b0"),2.2,true)
	# Pressing parts a few leaves at the fingertip. The binding never opens
	# and the full width of the book never moves with a passing mouse.
	if (edge_hover or choosing_by_key or thumbing or opening) and tilt < .94:
		var fraction := edge_fraction if edge_hover and not thumbing and not choosing_by_key else float(marked)/maxi(1,entries.size()-1)
		var at := clampf(contact_x,left+binding+18,800+half-14)
		var level := clampf(near+thickness*fraction+_slope(at),near+6,base-3)
		var rise := (3.1+fore_lift*11.0)*(1.0-tilt)
		var arc := PackedVector2Array()
		var shade := PackedVector2Array()
		for i in 25:
			var t := (float(i)-12)/12.0
			var x := at+t*minf(74.0+fore_lift*105.0,at-left-binding if t<0 else 800+half-at)
			var y := level-rise*pow(1.0-t*t,2)
			arc.append(Vector2(x,y))
			shade.append(Vector2(x,lerpf(y,level,.65)))
		if fore_lift>.01:
			for idx in range(1,arc.size()):
				var delta:=Vector2(0,level-arc[idx].y)
				if delta.y<.01 or level-arc[idx-1].y<.01:continue
				var bottom:=Vector2(arc[idx].x,level)
				var previous:=Vector2(arc[idx-1].x,level)
				draw_polygon(PackedVector2Array([arc[idx-1],arc[idx],bottom,previous]),PackedColorArray([Color("684438",.66*fore_lift),Color("684438",.66*fore_lift),Color("b89167",.04),Color("b89167",.04)]))
		draw_polyline(shade,Color("875c4060"),maxf(1.0,rise*.25),true)
		draw_polyline(arc,Color("fff2cf"),1.7,true)
	# Project the cloth in narrow bands to avoid a diagonal warp through
	# the spine and the printed title on a single skewed textured quad.
	_round_box(Rect2(outer,near-26,span,29),Color("391d35"),9)
	var far_y := lerpf(52.0,134.0,tilt)
	var far_width := lerpf(267.0,266.0,tilt)
	var board := boards.get_texture()
	var steps := 30
	for i in steps:
		var a := float(i)/steps
		var b := float(i+1)/steps
		var w0 := lerpf(far_width,half+margin,a)
		var w1 := lerpf(far_width,half+margin,b)
		var y0 := lerpf(far_y,near-7,a)
		var y1 := lerpf(far_y,near-7,b)
		var strip := PackedVector2Array([Vector2(800-w0,y0),Vector2(800+w0,y0),Vector2(800+w1,y1),Vector2(800-w1,y1)])
		draw_polygon(strip,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,a),Vector2(1,a),Vector2(1,b),Vector2(0,b)]),board)
	for side in [-1,1]:
		draw_line(Vector2(800+side*far_width,far_y),Vector2(800+side*(half+margin),near-7),Color("47213a"),1.6,true)
	draw_line(Vector2(outer+3,near-6),Vector2(outer+span-3,near-6),Color("85546a"),1.6,true)
	if not opening:
		var strip:=Rect2(330,750,940,60)
		_round_box(strip,Ink.PALE,10)
		draw_texture_rect(FIBRE.MASK,strip,false,Color(1,1,1,.34))

func _open_art() -> void:
	_round_box(Rect2(252,144,1104,596),Color("#362a34"),13)
	_round_box(Rect2(250,127,1100,599),LINEN,13)
	var thickness := 18.0 * lerpf(float(maxi(0,page)),float(maxi(0,target)),turn)/maxi(1,entries.size()-1)
	for i in range(12,0,-1):
		var c := Color("#d1b897") if i%3 else Color("#bfa78a")
		_round_box(Rect2(268-i*thickness/12.0,140+i,532+i*thickness/12.0,561),c,8)
		_round_box(Rect2(800,140+i,532+i*(18.0-thickness)/12.0,561),c,8)
	_round_box(Rect2(268,134,534,564),Color("#f4e6ca"),9)
	_round_box(Rect2(800,134,532,564),PAPER,9)
	for x in [268,800]:draw_texture_rect(FIBRE.MASK,Rect2(x,134,532,564),false,GRAIN)
	for i in 48:
		var alpha := .23 * pow(1.0-i/48.0,3)
		draw_rect(Rect2(800+i,137,1,556),Color(.30,.20,.16,alpha))
		draw_rect(Rect2(799-i,137,1,556),Color(.30,.20,.16,alpha*.8))
	draw_line(Vector2(800,136),Vector2(800,696),Color("#ae957a"),1.5,true)
	if not opening:_endpaper(self,Vector2(268,134),target if drag_side<0 else page)
	_star(Vector2(1066,259),8,Color("#b39167"))
	var n := maxi(0,target if opening or drag_side>0 else page)+1
	_center(str(n),Vector2(1066,652),21,Color("#8e7665"))
	# The sewn ribbon peeks from the foot of the gutter.
	draw_colored_polygon(PackedVector2Array([Vector2(793,692),Vector2(810,692),Vector2(808,737),Vector2(799,730),Vector2(791,737)]),Color("#9a5561"))
	if hover_corner != Vector2.ZERO and drag_side == 0:
		var dx := signf(SPINE-hover_corner.x)*23.0
		if hover_corner.y in [OPEN.position.y,OPEN.end.y]:
			var dy := 19.0 if hover_corner.y < 416 else -19.0
			draw_colored_polygon(PackedVector2Array([hover_corner+Vector2(dx,0),hover_corner+Vector2(0,dy),hover_corner+Vector2(dx*.65,dy*.66)]),Color("#dbc6a8"))
		else:
			draw_polyline(PackedVector2Array([hover_corner+Vector2(0,-29),hover_corner+Vector2(dx*.21,-5),hover_corner+Vector2(0,28)]),Color("b5987169"),2.5,true)

	if thumbing:
		var x := PAGE_EDGES.position.x + PAGE_EDGES.size.x * marked / float(maxi(1,entries.size()-1))
		for i in 7:
			var lift := Vector2(x, 707 - i*1.8)
			draw_polyline(PackedVector2Array([lift+Vector2(-26,1), lift, lift+Vector2(24,-6-i)]),PAPER,1.5,true)

func _endpaper(c:CanvasItem, origin:Vector2, leaf_number:int) -> void:
	var gold:=Color("#ae875f",.65)
	# A tipped-in oval plate from the same coast on the case. Both the loose
	# back and fixed endpaper call this so no ornament pops at the spine.
	var centre:=origin+Vector2(266,275)
	for y in [58,506]:
		c.draw_line(origin+Vector2(62,y),origin+Vector2(470,y),gold,1.4,true)
	if cover:
		var rim:=PackedVector2Array()
		var uv:=PackedVector2Array()
		# Take different details from the same printed illustration. The back
		# of a lifted leaf belongs to the next spread, not the exposed one.
		var detail := posmod(leaf_number,4)
		var focus:Vector2 = [Vector2(.536,.684),Vector2(.766,.62),Vector2(.327,.747),Vector2(.453,.551)][detail]
		var span:Vector2 = [Vector2(.432,.244),Vector2(.191,.108),Vector2(.185,.106),Vector2(.219,.125)][detail]
		for i in 72:
			var unit:=Vector2.from_angle(i*TAU/72)
			rim.append(centre+unit*Vector2(139,99))
			uv.append(focus+unit*span)
		c.draw_polygon(rim,PackedColorArray([Color("f4e0ccdc")]),uv,cover)
		rim.append(rim[0])
		c.draw_polyline(rim,Color("a57b56"),2.6,true)
		for i in rim.size():rim[i]=centre+(rim[i]-centre)*1.055
		c.draw_polyline(rim,gold,1.4,true)
	for sign_y in [-1,1]:
		var mid:=centre+Vector2(0,sign_y*132)
		_draw_star(c,mid,9,gold)
		for sign_x in [-1,1]:
			var start:=mid+Vector2(sign_x*15,0)
			c.draw_line(start,mid+Vector2(sign_x*43,0),gold,1.25,true)

func _build_sheet() -> void:
	vertices.resize(FACE_POINTS*2)
	texcoords.resize(FACE_POINTS*2)
	tones.resize(FACE_POINTS*2)
	faces.resize(COLS*ROWS*6)
	for row in ROWS+1:
		for col in COLS+1:
			var i := row*(COLS+1)+col
			var u := clampf(float(col)/COLS*.5,.0005,.4995)
			texcoords[i] = Vector2(.5+u,float(row)/ROWS)
			texcoords[i+FACE_POINTS] = Vector2(.5-u,float(row)/ROWS)
	sheet_atlas = SubViewport.new()
	sheet_atlas.size = Vector2i(1064,564)
	sheet_atlas.disable_3d = true
	sheet_atlas.gui_disable_input = true
	sheet_atlas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sheet_atlas.transparent_bg = false
	add_child(sheet_atlas)
	sheet_print = Control.new()
	sheet_print.size = Vector2(sheet_atlas.size)
	sheet_atlas.add_child(sheet_print)
	sheet_print.draw.connect(_draw_sheet_faces)
	sheet_words = answer.duplicate() as Label
	sheet_print.add_child(sheet_words)
	sheet_words.position = answer.position - OPEN.position
	# A SubViewport has its own window theme. Use exactly the type in the open spread.
	sheet_words.add_theme_font_override("font",answer.get_theme_font("font"))
	sheet_words.add_theme_font_size_override("font_size",answer.get_theme_font_size("font_size"))

func _set_print(label:Label,index:int)->void:
	var text:=str(entries[index][1 if locale=="en" else 0])
	if label.text==text:return
	# One 532 px leaf. Keep at least 34 px clear of both the fold and the edge.
	const COLUMN:=464.0
	var width:=COLUMN
	var points:=38
	var pen:Font=JACKET.PEN
	var span:=pen.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	if span>COLUMN-4.0 and (locale!="en" or text.count(" ")<4):
		# Keep compact replies together. Measure each size since glyph
		# advances round independently, especially in the smaller window.
		while points>30 and span>COLUMN-4.0:
			points-=1
			span=pen.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	if span>COLUMN-4.0 and locale=="en":
		# Prefer a slightly longer first line. Break on an actual space so
		# the printed copy and the text read aloud stay identical.
		var best:=INF
		var gap:=text.find(" ")
		# Word wrapping reserves the separator even when the ink ends
		# before it. A tight width can otherwise push a word to line three.
		var separator:=pen.get_string_size(" ",HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		while gap>0:
			var left:=pen.get_string_size(text.left(gap),HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
			var right:=pen.get_string_size(text.substr(gap+1),HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
			var needed:=ceilf(maxf(left+separator,right))+8.0
			var cost:=absf(left-right-28.0)
			if text.find(" ",gap+1)<0:cost+=COLUMN
			if needed<=COLUMN and cost<best:
				width=needed
				best=cost
			if left>=right+28.0:break
			gap=text.find(" ",gap+1)
	label.add_theme_font_size_override("font_size",points)
	label.size.x=width
	label.text=text
	# Check the shaped text once on a new page. A scaled window can round
	# advances differently from the offscreen turning sheet.
	if width<COLUMN and label.get_line_count()>2:
		label.size.x=COLUMN
	label.position.x=(266.0+532.0 if label==sheet_words else 1066.0)-label.size.x*.5

func _prepare_sheet(ink_page: int) -> void:
	_set_print(sheet_words,ink_page)
	sheet_words.visible = not opening
	sheet_print.queue_redraw()
	sheet_atlas.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_sheet_faces() -> void:
	sheet_print.draw_rect(Rect2(0,0,532,564),Color("#f4e6ca"))
	sheet_print.draw_texture_rect(FIBRE.MASK,Rect2(0,0,532,564),false,GRAIN)
	_endpaper(sheet_print,Vector2.ZERO,target if drag_side>0 else page)
	if opening:
		_binding(sheet_print,Rect2(532,0,532,564))
		return
	sheet_print.draw_rect(Rect2(532,0,532,564),PAPER)
	sheet_print.draw_texture_rect(FIBRE.MASK,Rect2(532,0,532,564),false,GRAIN)
	_draw_star(sheet_print,Vector2(798,125),8,Color("#b39167"))
	var ink_page := page if drag_side > 0 else target
	sheet_print.draw_string(UI.ACTION_FONT,Vector2(543,518),str(ink_page+1),HORIZONTAL_ALIGNMENT_CENTER,510,21,Color("#8e7665"))

# The moving page is a sheet wrapped over a rolling cylinder. Distances are
# measured on the unbent leaf. Points before the roll lie flat, the paper
# crossing the roll follows its arc, and the lifted part exposes its back.
# A diagonal pull changes the axis without ever moving the sewn edge.
func _roll() -> Vector4:
	var grip:=532.0*grabbed_depth
	var travel:=2.0*grip*turn
	var tilt:=clampf(-lift_y/maxf(1.0,travel),-.44,.44)
	if absf(grabbed_height-.5)<.19:tilt=0
	var span:=564.0*(1.0-grabbed_height if tilt>0 else grabbed_height)
	# Hold back some slack at the spine even on a very steep pull.
	tilt=clampf(tilt,-.69*(grip-travel*.5)/maxf(1,span),.69*(grip-travel*.5)/maxf(1,span))
	var unit:=sqrt(1.0+tilt*tilt)
	var pivot:=grip-travel*.5*unit*unit
	var available:=minf((pivot-absf(tilt)*span)/unit,travel*.5*unit)
	var radius:=minf(99.0,maxf(0.0,available*.612))
	return Vector4(tilt,pivot,unit,radius)

func _sheet_point(depth: float, height: float) -> Vector2:
	if opening:
		var hinge := SPINE-260.0*(1.0-turn)
		return _board_point(hinge,depth,height,turn)
	var geometry:=_roll()
	var slope:=geometry.x
	var unit:=geometry.z
	var r:=geometry.w
	var y:=564.0*height
	var x:=532.0*depth
	var travel:=1064.0*grabbed_depth*turn
	var dist:=(x-geometry.y+(y-564.0*grabbed_height)*slope)/unit
	var shift:=0.0
	var arc:=0.0
	if dist>=r*PI*.5:
		shift=2.0*dist/unit
	elif dist> -r*PI*.5:
		var phi:=PI*.5+dist/r
		shift=r*(phi-sin(phi))/unit
		arc=r*sin(phi)
	var follow:=minf(depth/grabbed_depth,1.0)*(1.0-absf(height-grabbed_height))
	y+=-shift*slope+(lift_y+travel*slope)*follow
	# Height of the turning ridge above the cloth as seen from the reader.
	y+=arc*((height-.5)*.16-.22)
	return Vector2(SPINE+drag_side*(x-shift),134+y)

func _board_point(hinge:float,depth:float,height:float,phase:float)->Vector2:
	var raised:=sin(phase*PI)*depth
	return Vector2(hinge+532.0*depth*cos(phase*PI),134+564*height+raised*((height-.5)*46-53))

func _leaf_value(depth:float,height:float,geometry:Vector4)->float:
	if opening:return 1.0-.12*sin(PI*turn)*(1.0-depth)
	if geometry.w<.01:return 1.0
	var dist:=(532.0*depth-geometry.y+564.0*(height-grabbed_height)*geometry.x)/geometry.z
	var angle:=clampf(PI*.5+dist/geometry.w,0,PI)
	var weight:=minf(1.0,geometry.w/36.0)
	return 1.0-weight*(.21*sin(angle)+.06*(1.0-cos(angle))*.5-.045*sin(2.0*angle))

func _cast_shadow(bend:float) -> void:
	# The contact shadow follows the curved silhouette rather than the
	# straight line joining its corners. Fade it across the receiving page.
	var start:=_sheet_point(0,0).x
	var left:=0
	var right:=0
	for col in range(1,COLS+1):
		var x:=_sheet_point(float(col)/COLS,.5).x
		if x<_sheet_point(float(left)/COLS,.5).x:left=col
		if x>_sheet_point(float(right)/COLS,.5).x:right=col
	for side in [-1,1]:
		var column:=left if side<0 else right
		if column==0:continue
		var u:=float(column)/COLS
		var a:=_sheet_point(u,0)
		var b:=_sheet_point(u,1)
		var mid:=Vector2(start,697)
		var cast := Vector2((32.0+30.0*absf(turn-.5))*side,10.0)*bend
		var dark := Color(.22,.11,.08,.29*bend)
		var clear := Color(.22,.11,.08,0)
		turning_leaf.draw_polygon(PackedVector2Array([a,b,b+cast,a+cast]),PackedColorArray([dark,dark,clear,clear]))
		if absf(mid.x-b.x)>4:
			turning_leaf.draw_polygon(PackedVector2Array([mid,b,b+cast,mid+cast]),PackedColorArray([dark,dark,clear,clear]))

func _raised_stack() -> void:
	var top:=_sheet_point(1,0)
	var foot:=_sheet_point(1,1)
	var hinge:=_sheet_point(0,1)
	var side:=signf(top.x-hinge.x)
	if side==0.0:return
	var visible:=absf(cos(turn*PI))
	var depth:=float(maxi(0,target))/maxi(1,entries.size()-1)
	var edge:=Vector2(side*(4.0+depth*14.0)*visible,13.0)
	# The cloth overhang protects the page block. It travels with it,
	# including the narrow edge-on instant when the spine bears the weight.
	var overhang:=Vector2(12.0*side*visible,13.0)
	var outer:=edge+overhang
	var base:=PackedVector2Array([top,top+outer,foot+outer,hinge+Vector2.DOWN*outer.y,hinge,foot])
	if visible>.015:
		turning_leaf.draw_colored_polygon(base,LINEN)
		for i in range(5,0,-1):
			var t:=float(i)/5.0
			var offset:=edge*t
			var tint:=Color("c9a67b").lerp(Color("f3dfb9"),1.0-t)
			turning_leaf.draw_colored_polygon(PackedVector2Array([top,top+offset,foot+offset,foot]),tint)
			turning_leaf.draw_colored_polygon(PackedVector2Array([foot,foot+offset,hinge+Vector2.DOWN*offset.y,hinge]),tint)

# The case is stiff. A handful of signatures slips behind it at different
# angles. Their leading corners trail the binding, in reverse order on close.
func _fan_count()->int:
	return 1+roundi(3.0*sqrt(float(maxi(0,target))/maxi(1,entries.size()-1)))

func _fan_time(layer:int,total:int)->float:
	var share:=float(layer)/total
	var depth:=float(maxi(0,target))/maxi(1,entries.size()-1)
	return turn-sin(PI*turn)*pow(share,1.35)*(.10+.096*sqrt(depth))

func _fan_point(u:float,height:float,phase:float)->Vector2:
	var hinge:=SPINE-260.0*(1.0-turn)
	var bow:=sin(u*PI)*sin(phase*PI)
	var point:=_board_point(hinge,u,height,phase)
	var slack:=sin(phase*PI)*u
	point.x+=26.0*bow+(height-.5)*slack*50.0*cos(phase*PI)
	point.y-=bow*29.0
	point.y+=slack*(sin(phase*PI*2.0)*17.0+height*9.0)
	return point

func _fan(before_cover:bool)->void:
	var count:=_fan_count()
	var tex:=sheet_atlas.get_texture()
	# First the far sheets on the right, then the cover, then those falling
	# over the left board. Only the last sheet carries the chosen illustration.
	for step in count:
		var layer:=count-step if before_cover else step+1
		var phase:=_fan_time(layer,count)
		if (phase<.5)!=before_cover or absf(phase-.5)<.003:continue
		var light:=sin(PI*phase)
		var tone:=Color("f8e7ca").lerp(Color("c8aa86"),light*(.18+.44*(1.0-float(layer)/count)))
		var illustrated:=not before_cover and layer==count
		var rim:=PackedVector2Array()
		for col in 16:
			var start:=col/16.0
			var end:=(col+1)/16.0
			var a:=_fan_point(start,0,phase)
			var b:=_fan_point(end,0,phase)
			var c:=_fan_point(end,1,phase)
			var d:=_fan_point(start,1,phase)
			var poly:=PackedVector2Array([a,b,c,d])
			var dim:=light*(.08+.14*pow(1.0-start,2))
			var light_face:=Color.WHITE if illustrated else tone
			var near_tint:=light_face.darkened(dim)
			var far_tint:=light_face.darkened(light*(.08+.14*pow(1.0-end,2)))
			var ink:=PackedColorArray([near_tint,far_tint,far_tint,near_tint])
			if illustrated:
				var u0:=maxf(.0005,(1.0-start)*.4995)
				var u1:=maxf(.0005,(1.0-end)*.4995)
				turning_leaf.draw_primitive(poly,ink,PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)]),tex)
			else:
				turning_leaf.draw_primitive(poly,ink,PackedVector2Array())
			if col==0:rim.append(d)
			rim.append(c)
		var top:=_fan_point(1,0,phase)
		rim.append(top)
		turning_leaf.draw_polyline(rim,Color("8d6642",.52*light),2.2,true)
		turning_leaf.draw_line(top+Vector2(1.7,0),rim[-2]+Vector2(1.7,0),Color("fff6da",.63*light),1.6,true)

func _leaf_art() -> void:
	if drag_side == 0 or (opening and tilting < 1.0): return
	shown_turn = turn
	shown_lift = lift_y
	var bend := sin(PI*turn)
	var geometry:=_roll()
	if bend>.01:_cast_shadow(bend)
	if opening:
		_fan(true)
		_raised_stack()
		if turn>=.5:
			# Tinted lining of the cover, visible until the endpaper lands.
			if turn>.5001:turning_leaf.draw_colored_polygon(PackedVector2Array([_sheet_point(0,0),_sheet_point(1,0),_sheet_point(1,1),_sheet_point(0,1)]),Color("e5cfac"))
			_fan(false)
			return
	elif bend>.001:
		# Occlusion sits under the free edge, not under the flat part of the sheet.
		var edge_a:=_sheet_point(1.0,0.0)
		var edge_b:=_sheet_point(1.0,1.0)
		var cast:=Vector2(-drag_side*54,16)*bend
		var dark:=Color(.22,.11,.06,.32*bend)
		var clear:=Color(.22,.11,.06,0)
		turning_leaf.draw_polygon(PackedVector2Array([edge_a,edge_b,edge_b+cast,edge_a+cast]),PackedColorArray([dark,dark,clear,clear]))
	for row in ROWS+1:
		for col in COLS+1:
			var i := row*(COLS+1)+col
			var depth := float(col)/COLS
			var point := _sheet_point(depth,float(row)/ROWS)
			var shade:=_leaf_value(depth,float(row)/ROWS,geometry)
			vertices[i] = point
			vertices[i+FACE_POINTS] = point
			tones[i] = Color(lerpf(shade,1.0,.15),shade,shade)
			tones[i+FACE_POINTS] = tones[i]
	# At the crest two parts of the leaf project onto the same pixels. Paint
	# a complete column before coming closer to the finger. Row-major order
	# lets the next row of distant ink cut through a nearer turned margin.
	for col in COLS:
		for row in ROWS:
			var a := row*(COLS+1)+col
			var d := a+COLS+1
			var index := (col*ROWS+row)*6
			_face(index,a,a+1,d+1)
			_face(index+3,a,d+1,d)
	RenderingServer.canvas_item_add_triangle_array(turning_leaf.get_canvas_item(),faces,vertices,tones,texcoords,PackedInt32Array(),PackedFloat32Array(),sheet_atlas.get_texture().get_rid())

func _face(index: int, a: int, b: int, c: int) -> void:
	var offset := 0 if (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])>0 else FACE_POINTS
	faces[index] = a+offset
	faces[index+1] = b+offset
	faces[index+2] = c+offset

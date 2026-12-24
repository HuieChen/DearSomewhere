extends Control

signal closed
signal cue(kind: String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const WORDS = "res://data/tarot_table/answer_book.json"
# Front edge of the closed volume. Each horizontal layer is one depth,
# with the cover at the top and the final sheet at the bottom.
const FORE_EDGE := Rect2(510,552,580,149)
const FIBRE = preload("res://scripts/ui/paper_fibre.gd")
var contact_x := 800.0
var edge_hover := false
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
const LINEN := Color("#735265")
const SPINE := 800.0
const ROWS := 6
const COLS := 20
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
	guide = UI.label(self,"",Rect2(200,750,1200,60),23,UI.INK)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.add_theme_font_override("font",UI.ACTION_FONT)
	guide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_cover = UI.paper_action(self,words("合上书","Close book"),Rect2(665,781,270,62),_shut)
	close_cover.name = "CloseCover"
	var leave := UI.paper_action(self,"×",Rect2(1462,57,74,62),request_close)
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
		answer.text = str(entries[page][1 if locale == "en" else 0])
	guide.text = words("想好要问的事。摸摸书边，停在哪儿就翻哪页。","Think of your question. Tap or slide along the page edges to open the book.")
	guide.visible = page < 0 and not opening
	accessibility_name = words("答案之书","Book of Answers")
	var controls := words("沿书边拖动选页。拖页角或按左右键翻一页，按翻页键跳二十页。","Slide along the edge to pick a page. Drag a corner or use the arrows for one page. Page Up and Page Down skip twenty.")
	accessibility_description = (answer.text + " " + controls) if page >= 0 else guide.text + " " + words("方向键选页，回车翻开。","Choose with the arrows and press Enter to open.")
	queue_redraw()
	turning_leaf.queue_redraw()

func request_close() -> void:
	cue.emit("paper")
	closed.emit()

func _shut() -> void:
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
	answer.position.x = 864
	answer.modulate.a = 1
	cue.emit("paper")
	_refresh()
	grab_focus()

func _cancel_gesture() -> void:
	if thumbing: marked = return_mark
	edge_hover = false
	thumbing = false
	hover_corner = Vector2.ZERO
	if drag_side != 0 and not (motion and motion.is_running()): _settle(false)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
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
			choosing_by_key = false
			_thumb(event.position)
			queue_redraw()
			accept_event()

func _page_corner_at(at: Vector2) -> Vector2:
	if not OPEN.has_point(at): return Vector2.ZERO
	var corner := Vector2(OPEN.position.x if at.x < SPINE else OPEN.end.x,
			OPEN.position.y if at.y < OPEN.get_center().y else OPEN.end.y)
	return corner if at.distance_to(corner) <= 85 else Vector2.ZERO

# The fore-edge is cut at a slight slant. At small window sizes a horizontal
# movement can still find the leaves between two neighbouring screen rows.
func _slope(x:float) -> float:
	return clampf((x-800.0)/FORE_EDGE.size.x,-.5,.5)*7.0

func _depth(point:Vector2) -> float:
	return clampf((point.y-FORE_EDGE.position.y-_slope(point.x))/FORE_EDGE.size.y,0.0,1.0)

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
		answer.position.x = 864 - (260.0*(1.0-turn) if opening else 0.0)
		answer.text = str(entries[target if drag_side > 0 else page][1 if locale == "en" else 0])
	queue_redraw()
	turning_leaf.queue_redraw()

func _settle(commit: bool) -> void:
	var start_lift := lift_y
	if commit and not opening: _rustle()
	motion = create_tween()
	motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if turn > .01 else Tween.EASE_IN_OUT)
	var end := 1.0 if commit else 0.0
	var start := turn
	motion.tween_method(func(weight: float):
		lift_y = lerpf(start_lift,0.0,weight)
		_paint_turn(lerpf(start,end,weight)),0.0,1.0,maxf(.12,absf(end-turn)*(.47 if opening else .36)))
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
	c.draw_texture_rect(FIBRE.MASK,rect,false,Color(1,1,1,.16))
	var cream := JACKET.IVORY
	var title:=words("答案之书","Book of Answers")
	var points:=68 if locale=="zh" else 46
	while JACKET.SERIF.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>426: points-=1
	c.draw_line(Vector2(48,12),Vector2(48,688),Color(GOLD,.43),1.6,true)
	for y in [68,630]:
		c.draw_line(Vector2(79,y),Vector2(516,y),Color(GOLD,.87),1.9,true)
	c.draw_set_transform(Vector2(0,-46),0,Vector2(1,1.23))
	c.draw_string(JACKET.SERIF,Vector2(80,228),title,HORIZONTAL_ALIGNMENT_CENTER,434,points,cream)
	if cover_only:
		# Keep the gold title readable even where the room projects it to 50 px.
		c.draw_string_outline(JACKET.SERIF,Vector2(80,228),title,HORIZONTAL_ALIGNMENT_CENTER,434,points,2,cream)
	c.draw_set_transform(Vector2(0,-81.6),0,Vector2(1,1.2))
	# Foil plate of the tide below the shop's four-point star.
	var mid:=Vector2(297,408)
	c.draw_arc(mid,116,PI*.86,PI*2.14,96,GOLD,2.3,true)
	c.draw_arc(mid,109,PI*1.06,PI*1.94,80,Color(GOLD,.58),1.35,true)
	c.draw_circle(mid-Vector2(0,21),42,cream,true,-1,true)
	for i in 5:
		var right:=116.0-i*12.0
		var wave:=PackedVector2Array()
		for j in 49:
			var x := lerpf(-right,right,j/48.0)
			wave.append(mid+Vector2(x,34+i*12+sin(x*.044+i*.6)*4))
		c.draw_polyline(wave,GOLD,2.8-i*.24,true)
	for p in [Vector2(-65,-46),Vector2(55,-66),Vector2(78,-10),Vector2(-82,7)]:
		_draw_star(c,mid+p,8 if p.y < -30 else 5,cream)
	c.draw_set_transform(Vector2(0,-116),0,Vector2(1,1.2))
	c.draw_string(JACKET.SERIF,Vector2(80,580),"SOLMERE    ·    EDITIONS",HORIZONTAL_ALIGNMENT_CENTER,434,19,cream)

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
			var until := SPINE+offset-548.0*smoothstep(.43,1,turn)
			var mask := Rect2(0,0,until,900)
			draw_texture_rect_region(table,mask,Rect2(0,0,table.get_width()*until/1600.0,table.get_height()))

func _closed_art() -> void:
	var tilt := tilting if opening else 0.0
	var fraction := edge_fraction if edge_hover and not thumbing and not choosing_by_key else float(marked)/maxi(1,entries.size()-1)
	var lift := (16.0 if thumbing or opening else 6.0) if thumbing or opening or choosing_by_key or edge_hover else 0.0
	var thickness := lerpf(FORE_EDGE.size.y,12.0,tilt)
	var near := lerpf(FORE_EDGE.position.y,698.0,tilt)
	var half := lerpf(FORE_EDGE.size.x*.5,262.0,tilt)
	var base_y := near + thickness
	_round_box(Rect2(800-half-17,base_y-18,half*2+48,58),Color("#180e2969"),17)
	_round_box(Rect2(800-half-23,base_y-25,half*2+46,45),Color("#46293e"),12)
	_round_box(Rect2(800-half-23,base_y-29,half*2+46,40),LINEN,11)
	draw_rect(Rect2(800-half,near-13,half*2,thickness+13),Color("#cda979"))
	var skew:=(1.0-tilt)*_slope(800+half)
	var edge_transform:=Transform2D(Vector2(1.0,skew/half),Vector2.DOWN,Vector2(0,-800*skew/half))
	draw_set_transform_matrix(edge_transform)
	var layers := 72
	var cut := clampi(roundi(fraction * layers),0,layers)
	var level := near + cut * thickness/layers
	var pressure := lift*(1-tilt)
	# Both halves keep their order. Only the leaves over the finger rise.
	for i in range(layers-1,-1,-1):
		var amt := float(i)/layers
		var inset := sin(amt*PI)*9 + sin(i*1.37)*1.6
		var y := near+amt*thickness
		if i < cut: y -= pressure
		var shade := .055*sin(i*2.15)+.027*sin(i*.34)+.12*amt
		var strip := Rect2(800-half+inset,y,2*(half-inset),thickness/layers+1.0)
		draw_rect(strip,Color("#f8e8c7").darkened(shade))
		if i%3==0:draw_line(strip.position,Vector2(strip.end.x,y),Color("#89623e52"),1.0)
	if pressure>0:
		var at:=clampf(contact_x,800-half+43,800+half-43)
		draw_rect(Rect2(800-half+5,level-pressure,half*2-10,pressure+1),Color("#805540"))
		draw_polyline(PackedVector2Array([Vector2(800-half+7,level-pressure),Vector2(at-35,level-pressure),Vector2(at,level-pressure*1.34),Vector2(at+35,level-pressure),Vector2(800+half-7,level-pressure)]),Color("#fff4d6"),3,true)
	draw_texture_rect(FIBRE.MASK,Rect2(800-half,near,half*2,thickness),false,Color(1,1,1,.16))
	draw_set_transform(Vector2.ZERO)
	var front_y := near-pressure
	_round_box(Rect2(800-half-23,front_y-27,half*2+46,30),Color("#43293c"),10)
	var far_y := lerpf(83.0,134.0,tilt)
	var far_width := lerpf(529.0,532.0,tilt)*.5
	var near_width := half+lerpf(23.0,4.0,tilt)
	var shape:=PackedVector2Array([Vector2(800-far_width,far_y),Vector2(800+far_width,far_y),Vector2(800+near_width,front_y-7),Vector2(800-near_width,front_y-7)])
	if cover:draw_polygon(shape,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),boards.get_texture())
	if not opening:
		var strip:=Rect2(330,750,940,60)
		_round_box(strip,Color("#efdfbe"),10)
		draw_texture_rect(FIBRE.MASK,strip,false,Color(1,1,1,.14))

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
	for x in [268,800]:draw_texture_rect(FIBRE.MASK,Rect2(x,134,532,564),false,Color(1,1,1,.13))
	for i in 26:
		var alpha := .19 * pow(1.0-i/26.0,2)
		draw_rect(Rect2(800+i,137,1,556),Color(.30,.20,.16,alpha))
		draw_rect(Rect2(799-i,137,1,556),Color(.30,.20,.16,alpha*.8))
	draw_line(Vector2(800,136),Vector2(800,696),Color("#ae957a"),1.5,true)
	_endpaper(self,Vector2(268,134))
	_star(Vector2(1066,259),8,Color("#b39167"))
	var n := maxi(0,target if opening or drag_side>0 else page)+1
	_center(str(n),Vector2(1066,652),21,Color("#8e7665"))
	# The sewn ribbon peeks from the foot of the gutter.
	draw_colored_polygon(PackedVector2Array([Vector2(793,692),Vector2(810,692),Vector2(808,737),Vector2(799,730),Vector2(791,737)]),Color("#9a5561"))
	if hover_corner != Vector2.ZERO and drag_side == 0:
		var dx := signf(SPINE-hover_corner.x)*23.0
		var dy := 19.0 if hover_corner.y < 416 else -19.0
		draw_colored_polygon(PackedVector2Array([hover_corner+Vector2(dx,0),hover_corner+Vector2(0,dy),hover_corner+Vector2(dx*.65,dy*.66)]),Color("#dbc6a8"))

	if thumbing:
		var x := PAGE_EDGES.position.x + PAGE_EDGES.size.x * marked / float(maxi(1,entries.size()-1))
		for i in 7:
			var lift := Vector2(x, 707 - i*1.8)
			draw_polyline(PackedVector2Array([lift+Vector2(-26,1), lift, lift+Vector2(24,-6-i)]),PAPER,1.5,true)

func _endpaper(c:CanvasItem, origin:Vector2) -> void:
	var gold:=Color("#ae875f",.65)
	for y in [58,506]:
		c.draw_line(origin+Vector2(62,y),origin+Vector2(470,y),gold,1.4,true)
	_draw_star(c,origin+Vector2(266,271),18,gold)
	c.draw_arc(origin+Vector2(266,271),37,0,TAU,64,gold,1.3,true)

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

func _prepare_sheet(ink_page: int) -> void:
	sheet_words.text = str(entries[ink_page][1 if locale == "en" else 0])
	sheet_words.visible = not opening
	sheet_print.queue_redraw()
	sheet_atlas.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_sheet_faces() -> void:
	sheet_print.draw_rect(Rect2(0,0,532,564),Color("#f4e6ca"))
	sheet_print.draw_texture_rect(FIBRE.MASK,Rect2(0,0,532,564),false,Color(1,1,1,.13))
	_endpaper(sheet_print,Vector2.ZERO)
	if opening:
		_binding(sheet_print,Rect2(532,0,532,564))
		return
	sheet_print.draw_rect(Rect2(532,0,532,564),PAPER)
	sheet_print.draw_texture_rect(FIBRE.MASK,Rect2(532,0,532,564),false,Color(1,1,1,.13))
	_draw_star(sheet_print,Vector2(798,125),8,Color("#b39167"))
	var ink_page := page if drag_side > 0 else target
	sheet_print.draw_string(UI.ACTION_FONT,Vector2(543,518),str(ink_page+1),HORIZONTAL_ALIGNMENT_CENTER,510,21,Color("#8e7665"))

func _sheet_point(depth: float, height: float) -> Vector2:
	var distance_from_finger := absf(height-grabbed_height)
	var progress := turn - .22*sin(PI*turn)*distance_from_finger
	var bend := sin(PI*progress)
	var curl := sin(PI*depth) - depth*sin(PI*grabbed_depth)/grabbed_depth
	var offset_x := 532.0*depth*(1.0-2.0*progress) + 58.0*bend*curl
	var follow := minf(depth/grabbed_depth,1.0)*(1.0-distance_from_finger)
	var hinge := SPINE - (260.0*(1.0-turn) if opening else 0.0)
	return Vector2(hinge+drag_side*offset_x,134+564*height + lift_y*follow - 35*bend*sin(PI*depth)*distance_from_finger)

func _leaf_art() -> void:
	if drag_side == 0 or (opening and tilting < 1.0): return
	var bend := sin(PI*turn)
	var top := _sheet_point(1,0)
	var bottom := _sheet_point(1,1)
	if bend > .01:
		var shift := Vector2(12*drag_side,8)*bend
		turning_leaf.draw_colored_polygon(PackedVector2Array([top,bottom,bottom+shift,top+shift]),Color(.23,.16,.15,.20*bend))
	for row in ROWS+1:
		for col in COLS+1:
			var i := row*(COLS+1)+col
			var depth := float(col)/COLS
			var point := _sheet_point(depth,float(row)/ROWS)
			var shade := 1.0-bend*(.045+.105*sin(PI*depth))
			vertices[i] = point
			vertices[i+FACE_POINTS] = point
			tones[i] = Color(shade,shade,shade)
			tones[i+FACE_POINTS] = tones[i]
	for row in ROWS:
		for col in COLS:
			var a := row*(COLS+1)+col
			var d := a+COLS+1
			var index := (row*COLS+col)*6
			_face(index,a,a+1,d+1)
			_face(index+3,a,d+1,d)
	RenderingServer.canvas_item_add_triangle_array(turning_leaf.get_canvas_item(),faces,vertices,tones,texcoords,PackedInt32Array(),PackedFloat32Array(),sheet_atlas.get_texture().get_rid())

func _face(index: int, a: int, b: int, c: int) -> void:
	var offset := 0 if (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])>0 else FACE_POINTS
	faces[index] = a+offset
	faces[index+1] = b+offset
	faces[index+2] = c+offset

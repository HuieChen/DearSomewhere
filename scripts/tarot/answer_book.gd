extends Control

signal closed
signal cue(kind: String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const WORDS = "res://data/tarot_table/answer_book.json"
const BOARD := Rect2(540,134,520,560)
const OPEN := Rect2(268,134,1064,568)
const PAGE_EDGES := Rect2(268,684,1064,38)
const INK := Color("#513d46")
const GOLD := Color("#e5be80")
const PAPER := Color("#f4e4c7")
const LINEN := Color("#735265")
const SPINE := 800.0
const ROWS := 6
const COLS := 20
const FACE_POINTS := (ROWS+1)*(COLS+1)
var locale := "zh"
var cover_only := false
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
var grain: Texture2D
var coast: Texture2D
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
	grain = Bitmap.texture("res://assets/authoring/loading_20261114/paper_texture.png")
	coast = Bitmap.texture("res://assets/authoring/coastal_shop_interiors_20261206/tarot_shop.webp")
	if cover_only:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process_input(false)
		return
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	entries = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	table = Bitmap.texture("res://assets/authoring/tarot_table/cloth.webp")
	answer = UI.label(self,"",Rect2(864,278,386,242),38,INK)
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
		queue_redraw())
	guide = UI.label(self,"",Rect2(200,750,1200,60),23,Color("#f4dfb9"))
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_cover = UI.paper_action(self,words("合上书","Close cover"),Rect2(700,812,200,50),_shut)
	close_cover.name = "CloseCover"
	var leave := UI.paper_action(self,"×",Rect2(1462,57,74,62),request_close)
	leave.name = "PutBookDown"
	leave.accessibility_name = words("放回桌上","Put the book down")
	get_window().focus_exited.connect(_cancel_gesture)
	_refresh()
	grab_focus()

func _refresh() -> void:
	answer.visible = page >= 0
	close_cover.visible = page >= 0
	if page >= 0:
		answer.text = str(entries[page][1 if locale == "en" else 0])
	guide.text = words("沿书口滑动，松手翻开。","Slide along the edge. Let go to open.")
	guide.visible = page < 0 and not opening
	accessibility_name = words("答案之书","Book of Answers")
	var controls := words("拖书口选页，拖页角单翻。左右键单翻，翻页键跳二十页。","Slide along the edge to pick a page. Drag a corner or use the arrows for one page. Page Up and Page Down skip twenty.")
	accessibility_description = (answer.text + " " + controls) if page >= 0 else guide.text + " " + words("方向键选页，回车翻开。","Choose with the arrows and press Enter to open.")
	queue_redraw()
	turning_leaf.queue_redraw()

func request_close() -> void:
	cue.emit("paper")
	closed.emit()

func _shut() -> void:
	if motion and motion.is_valid(): motion.kill()
	page = -1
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
	thumbing = false
	hover_corner = Vector2.ZERO
	if drag_side != 0 and not (motion and motion.is_running()): _settle(false)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey and event.pressed:
		if event.keycode != KEY_ESCAPE and thumbing:
			return
		match event.keycode:
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				if thumbing or (drag_side != 0 and not (motion and motion.is_running())): _cancel_gesture()
				else: request_close()
				return
			KEY_RIGHT, KEY_LEFT, KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END:
				if motion and motion.is_running(): return
				var step := 1 if event.keycode in [KEY_RIGHT, KEY_PAGEDOWN] else -1
				if page < 0:
					marked = clampi(marked + step, 0, entries.size()-1)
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
	if event is InputEventMouseMotion and page >= 0 and drag_side == 0:
		var p: Vector2 = event.position
		var side := signf(p.x-SPINE)
		var corner := _page_corner_at(p)
		var available := page + int(side) >= 0 and page + int(side) < entries.size()
		var hovered := corner if available else Vector2.ZERO
		if hover_corner != hovered:
			hover_corner = hovered
			queue_redraw()
		return
	if not event is InputEventMouseButton or not event.pressed: return
	if motion and motion.is_running(): return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if page >= 0: _turn_page(step)
		else:
			marked = clampi(marked + step,0,entries.size()-1)
			_rustle()
			queue_redraw()
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		if page >= 0 and _page_corner_at(event.position) != Vector2.ZERO:
			var side := 1 if event.position.x > SPINE else -1
			if _start_turn(side,event.position): accept_event()
		elif (page < 0 and BOARD.grow(22).has_point(event.position)) or (page >= 0 and PAGE_EDGES.has_point(event.position)):
			thumbing = true
			_thumb(event.position)
			queue_redraw()
			accept_event()

func _page_corner_at(at: Vector2) -> Vector2:
	if not OPEN.has_point(at): return Vector2.ZERO
	var corner := Vector2(OPEN.position.x if at.x < SPINE else OPEN.end.x,
			OPEN.position.y if at.y < OPEN.get_center().y else OPEN.end.y)
	return corner if at.distance_to(corner) <= 85 else Vector2.ZERO

func _thumb(at: Vector2) -> void:
	var edge := BOARD if page < 0 else PAGE_EDGES
	var next := roundi(clampf((at.x - edge.position.x) / edge.size.x,0,1) * (entries.size()-1))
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
	_prepare_sheet(target)
	cue.emit("paper")
	_settle(true)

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

func _print(canvas: CanvasItem, pos: Vector2, ink: Color) -> void:
	canvas.draw_arc(pos,77,PI,TAU,40,ink,2,true)
	canvas.draw_line(pos+Vector2(-77,0),pos+Vector2(-77,68),ink,2,true)
	canvas.draw_line(pos+Vector2(77,0),pos+Vector2(77,68),ink,2,true)
	canvas.draw_line(pos+Vector2(-77,68),pos+Vector2(77,68),ink,2,true)
	for row in 4:
		var wave := PackedVector2Array()
		for x in range(-74,75,4):
			var y := 20 + row*11 + sin(x*.037+row*.7)*3
			wave.append(pos+Vector2(x,y))
		canvas.draw_polyline(wave,ink,1.5,true)
	_draw_star(canvas,pos+Vector2(-12,-25),18,ink)
	_draw_star(canvas,pos+Vector2(34,-5),6,ink)
	_draw_star(canvas,pos+Vector2(-45,0),4,ink)

func _binding(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect,LINEN)
	canvas.draw_texture_rect(grain,rect.grow(-3),false,Color(.61,.44,.54,.23))
	var hinge := rect.position+Vector2(25,0)
	canvas.draw_rect(Rect2(hinge,Vector2(8,rect.size.y)),Color("#513949"))
	canvas.draw_line(hinge+Vector2(10,4),hinge+Vector2(10,rect.size.y-4),Color("#a17d82"),2,true)
	for fraction in [.15,.5,.85]:
		var band := rect.position+Vector2(1,rect.size.y*fraction)
		canvas.draw_line(band,band+Vector2(22,0),Color("#ba9290"),4,true)
	var trim := rect.grow(-32)
	trim.position.x += 16
	trim.size.x -= 16
	canvas.draw_rect(trim,GOLD.darkened(.12),false,2,true)
	var center := rect.get_center()+Vector2(9,-46)
	var arch := PackedVector2Array()
	for i in 41:
		var a := PI+PI*i/40.0
		arch.append(center+Vector2(cos(a)*113,sin(a)*113))
	arch.append(center+Vector2(113,71))
	arch.append(center+Vector2(-113,71))
	var uv := PackedVector2Array()
	for point in arch:
		var rel := (point-center+Vector2(113,113))/Vector2(226,184)
		uv.append((Vector2(279,104)+rel*Vector2(167,131))/Vector2(780,520))
	if coast:
		canvas.draw_polygon(arch,PackedColorArray([Color("#ffeddb")]),uv,coast)
	arch.append(arch[0])
	canvas.draw_polyline(arch,GOLD,4,true)
	var title_line := center+Vector2(0,143)
	canvas.draw_string(UI.ACTION_FONT,title_line-Vector2(217,0),words("答案之书","Book of Answers"),HORIZONTAL_ALIGNMENT_CENTER,434,43,GOLD)
	canvas.draw_line(title_line+Vector2(-39,29),title_line+Vector2(-10,29),GOLD,1.5,true)
	canvas.draw_line(title_line+Vector2(10,29),title_line+Vector2(39,29),GOLD,1.5,true)
	_draw_star(canvas,title_line+Vector2(0,29),6,GOLD)

func _draw() -> void:
	if cover_only:
		var fit := minf(size.x/(BOARD.size.x+22),size.y/(BOARD.size.y+35))
		draw_set_transform(-BOARD.position*fit,0,Vector2.ONE*fit)
		_closed_art()
		return
	if table == null: return
	draw_texture_rect(table,Rect2(0,0,1600,900),false)
	if page < 0 and not opening:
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
	var rect := BOARD
	_round_box(Rect2(rect.position+Vector2(8,16),rect.size+Vector2(8,18)),Color("#382a37"),12)
	for i in range(20,0,-1):
		_round_box(Rect2(rect.position+Vector2(i*.57,i*1.25),rect.size),Color("#dfc9a9") if i%4 else Color("#bda388"),9)
	_binding(self,rect)
	var thumb_x := rect.position.x+rect.size.x*float(marked)/maxi(1,entries.size()-1)
	if thumbing or has_focus():
		draw_line(Vector2(thumb_x,rect.end.y+1),Vector2(thumb_x+9,rect.end.y+22),Color("#775765"),3,true)
	if thumbing:
		var lift := Vector2(thumb_x,rect.end.y+13)
		for i in 6:
			draw_line(lift+Vector2(-36,-i*2),lift+Vector2(18-i,-9-i*2),Color("#f4e3c4"),2,true)

func _open_art() -> void:
	_round_box(Rect2(252,144,1104,596),Color("#362a34"),13)
	_round_box(Rect2(250,127,1100,599),LINEN,13)
	var thickness := 18.0 * float(maxi(page,0))/maxi(1,entries.size()-1)
	for i in range(12,0,-1):
		var c := Color("#d1b897") if i%3 else Color("#bfa78a")
		_round_box(Rect2(268-i*thickness/12.0,140+i,532+i*thickness/12.0,561),c,8)
		_round_box(Rect2(800,140+i,532+i*(18.0-thickness)/12.0,561),c,8)
	_round_box(Rect2(268,134,534,564),Color("#ecdbbc"),9)
	_round_box(Rect2(800,134,532,564),PAPER,9)
	draw_texture_rect(grain,Rect2(275,140,523,552),false,Color(.91,.83,.73,.45))
	draw_texture_rect(grain,Rect2(802,140,523,552),false,Color(1,.98,.91,.43))
	for i in 26:
		var alpha := .19 * pow(1.0-i/26.0,2)
		draw_rect(Rect2(800+i,137,1,556),Color(.30,.20,.16,alpha))
		draw_rect(Rect2(799-i,137,1,556),Color(.30,.20,.16,alpha*.8))
	draw_line(Vector2(800,136),Vector2(800,696),Color("#ae957a"),1.5,true)
	_print(self,Vector2(533,403),Color("#9c795e"))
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
	sheet_print.draw_rect(Rect2(0,0,532,564),Color("#ecdbbc"))
	sheet_print.draw_texture_rect(grain,Rect2(7,6,523,552),false,Color(.91,.83,.73,.45))
	_print(sheet_print,Vector2(265,269),Color("#9c795e"))
	if opening:
		_binding(sheet_print,Rect2(532,0,532,564))
		return
	sheet_print.draw_rect(Rect2(532,0,532,564),PAPER)
	sheet_print.draw_texture_rect(grain,Rect2(534,6,523,552),false,Color(1,.98,.91,.43))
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
	if drag_side == 0: return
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

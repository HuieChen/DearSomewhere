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
var last_rustle := 0

func words(zh: String, en: String) -> String:
	return en if locale == "en" else zh

func _ready() -> void:
	grain = Bitmap.texture("res://assets/authoring/loading_20261114/paper_texture.png")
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
	turning_leaf = Control.new()
	turning_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(turning_leaf,self,Rect2(0,0,1600,900))
	turning_leaf.draw.connect(_leaf_art)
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
	guide.text = words("按住书口，沿着纸边滑动，松手翻开。","Hold the page edges. Slide your thumb, then release to open.") if page < 0 else words("沿下方书口滑动选页，松手翻开。页角可单翻。","Slide along the lower page edges and release to open there. Drag a corner for one page.")
	accessibility_name = words("答案之书","Book of Answers")
	accessibility_description = answer.text if page >= 0 else guide.text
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
	answer.modulate.a = 1
	cue.emit("paper")
	_refresh()
	grab_focus()

func _cancel_gesture() -> void:
	thumbing = false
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
			_settle(turn > .19 or at.distance_to(drag_origin) < 9)
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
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
		if (page < 0 and BOARD.grow(22).has_point(event.position)) or (page >= 0 and PAGE_EDGES.has_point(event.position)):
			thumbing = true
			_thumb(event.position)
			queue_redraw()
			accept_event()
		elif page >= 0 and OPEN.has_point(event.position):
			var side := 1 if event.position.x > SPINE else -1
			if _start_turn(side):
				drag_origin = event.position
				accept_event()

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
	target = clampi(index,0,entries.size()-1)
	drag_side = 1
	turn = 0
	cue.emit("flip")
	_settle(true)

func _start_turn(side: int) -> bool:
	var next := page + side
	if next < 0 or next >= entries.size(): return false
	target = next
	drag_side = side
	turn = 0
	return true

func _turn_to(index: int) -> void:
	index = clampi(index,0,entries.size()-1)
	if index != page and _start_turn(signi(index-page)):
		target = index
		_settle(true)

func _turn_page(side: int) -> void:
	if _start_turn(side): _settle(true)

func _move_corner(at: Vector2) -> void:
	_paint_turn(clampf((drag_origin.x-at.x)*drag_side / 490.0,0,.99))

func _paint_turn(value: float) -> void:
	turn = value
	if target >= 0 and (opening or page >= 0):
		answer.visible = true
		answer.text = str(entries[target if drag_side > 0 else page][1 if locale == "en" else 0])
	queue_redraw()
	turning_leaf.queue_redraw()

func _settle(commit: bool) -> void:
	if commit and not opening: cue.emit("flip")
	motion = create_tween()
	motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var end := 1.0 if commit else 0.0
	motion.tween_method(_paint_turn,turn,end,maxf(.09,absf(end-turn)*(.47 if opening else .36)))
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
	var points := PackedVector2Array()
	for i in 8:
		points.append(pos+Vector2.UP.rotated(i*PI/4.0)*radius*(1.0 if i%2==0 else .24))
	draw_colored_polygon(points,color)

func _print(pos: Vector2, ink: Color) -> void:
	draw_arc(pos,77,PI,TAU,40,ink,2,true)
	draw_line(pos+Vector2(-77,0),pos+Vector2(-77,68),ink,2,true)
	draw_line(pos+Vector2(77,0),pos+Vector2(77,68),ink,2,true)
	draw_line(pos+Vector2(-77,68),pos+Vector2(77,68),ink,2,true)
	for row in 4:
		var wave := PackedVector2Array()
		for x in range(-74,75,4):
			var y := 20 + row*11 + sin(x*.037+row*.7)*3
			wave.append(pos+Vector2(x,y))
		draw_polyline(wave,ink,1.5,true)
	_star(pos+Vector2(-12,-25),18,ink)
	_star(pos+Vector2(34,-5),6,ink)
	_star(pos+Vector2(-45,0),4,ink)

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
		_open_art()

func _closed_art() -> void:
	var rect := BOARD
	_round_box(Rect2(rect.position+Vector2(8,16),rect.size+Vector2(8,18)),Color("#382a37"),12)
	for i in range(20,0,-1):
		_round_box(Rect2(rect.position+Vector2(i*.57,i*1.25),rect.size),Color("#dfc9a9") if i%4 else Color("#bda388"),9)
	_round_box(rect,LINEN,10)
	draw_texture_rect(grain,rect.grow(-5),false,Color(.61,.44,.54,.26))
	draw_rect(Rect2(rect.position+Vector2(24,0),Vector2(9,rect.size.y)),Color("#4e394a"))
	for margin in [44,50]:
		draw_rect(rect.grow(-margin),GOLD,false,1.5,true)
	for x in [603,996]:
		for y in [201,628]: _star(Vector2(x,y),7,GOLD)
	_print(Vector2(800,346),GOLD)
	_center(words("答案之书","Book of Answers"),Vector2(800,514),45,GOLD)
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
	_print(Vector2(533,403),Color("#9c795e"))
	_star(Vector2(1066,259),8,Color("#b39167"))
	var n := maxi(0,target if opening or (drag_side != 0 and turn>=.5) else page)+1
	_center(str(n),Vector2(1066,652),21,Color("#8e7665"))
	# The sewn ribbon peeks from the foot of the gutter.
	draw_colored_polygon(PackedVector2Array([Vector2(793,692),Vector2(810,692),Vector2(808,737),Vector2(799,730),Vector2(791,737)]),Color("#9a5561"))

	if thumbing:
		var x := PAGE_EDGES.position.x + PAGE_EDGES.size.x * marked / float(maxi(1,entries.size()-1))
		for i in 7:
			var lift := Vector2(x, 707 - i*1.8)
			draw_polyline(PackedVector2Array([lift+Vector2(-26,1), lift, lift+Vector2(24,-6-i)]),PAPER,1.5,true)

func _leaf_art() -> void:
	if drag_side == 0: return
	var bend := sin(turn*PI)
	var angle := turn*PI
	var side := float(drag_side)
	for i in 32:
		var a := float(i)/32.0
		var b := float(i+1)/32.0
		var xa := SPINE+side*(cos(angle)*532*a + bend*87*sin(a*PI))
		var xb := SPINE+side*(cos(angle)*532*b + bend*87*sin(b*PI))
		if absf(xb-xa)<.02:continue
		var ya := -bend*56*pow(a,.8)
		var yb := -bend*56*pow(b,.8)
		var tone := (LINEN if opening and turn<.50 else PAPER).darkened(bend*(.06+.16*(1.0-a)))
		turning_leaf.draw_colored_polygon(PackedVector2Array([Vector2(xa,135+ya),Vector2(xb,135+yb),Vector2(xb,696+yb*.55),Vector2(xa,696+ya*.55)]),tone)
	var width_scale := side*cos(angle)
	if not opening and width_scale > .08:
		var ink_page := page if drag_side > 0 else target
		var phrase := str(entries[ink_page][1 if locale == "en" else 0])
		var font := answer.get_theme_font("font")
		var px := answer.get_theme_font_size("font_size")
		var ink_size := font.get_multiline_string_size(phrase,HORIZONTAL_ALIGNMENT_CENTER,386,px)
		var anchor := Vector2(SPINE + side*bend*75, -bend*25)
		turning_leaf.draw_set_transform(anchor,0,Vector2(width_scale,1))
		turning_leaf.draw_multiline_string(font,Vector2(64,399-ink_size.y*.5+font.get_ascent(px)),phrase,HORIZONTAL_ALIGNMENT_CENTER,386,px,-1,INK)
		turning_leaf.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

extends Control
## Same lavender cabinet, dark platter and left-hand arm as the shop foreground.
signal toggle_requested
signal cue_requested(fraction:float)

const Art=preload("res://scripts/town_sound/record_shop/PackagingArtwork.gd")
const CENTER:=Vector2(395,260)
const HINGE:=Vector2(84,69)
const REACH:=316.0
const REST:=PI*.5
const INK:=Color("54465f")
var angle:=REST
var rotation_phase:=0.0
var spinning:=false
var fraction:=0.0
var tint:=Color("d0827b")
var serial:=1
var label_scan:Texture2D
var label_rim:=PackedVector2Array()
var label_uv:=PackedVector2Array()
var arm_held:=false
var _start:=Vector2.ZERO
var _moved:=false
var _case:=StyleBoxFlat.new()

func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 72:
		var direction:=Vector2.from_angle(TAU*i/72.0)
		label_rim.append(direction*39.0)
		label_uv.append(direction*.48+Vector2(.5,.5))
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	focus_mode=FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	get_window().focus_exited.connect(_release)
	_case.set_corner_radius_all(15)
	_case.bg_color=Color("c9c3d0")
	_case.shadow_size=5
	_case.shadow_offset=Vector2(3,14)
	_case.shadow_color=Color("63496245")
	_case.border_width_bottom=16
	_case.border_color=Color("a39aad")

func groove(progress:float)->float:
	# Fixed pivot and reach. The stylus traces the actual outer-to-inner radii.
	var d:=CENTER.distance_to(HINGE)
	var radius:=lerpf(224,98,progress)
	return (CENTER-HINGE).angle()+acos((d*d+REACH*REACH-radius*radius)/(2*d*REACH))

func _process(delta:float)->void:
	var before:=angle
	if not arm_held:
		angle=move_toward(angle,groove(fraction) if spinning else REST,delta*1.26)
	if spinning:rotation_phase=fposmod(rotation_phase+TAU*delta/1.8,TAU)
	if before!=angle or spinning:queue_redraw()

func _release()->void:
	arm_held=false
	queue_redraw()

func _gui_input(event:InputEvent)->void:
	if event.is_action_pressed("ui_accept"):
		accept_event()
		toggle_requested.emit()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			grab_focus()
			_start=event.position
			_moved=false
			arm_held=true
		elif arm_held:
			_release()
			if not _moved:
				toggle_requested.emit()
			elif event.position.distance_to(CENTER)<=247:
				cue_requested.emit(clampf((224-event.position.distance_to(CENTER))/126.0,0,1))
	elif event is InputEventMouseMotion and arm_held:
		_moved=_moved or event.position.distance_to(_start)>8
		if _moved:
			angle=groove(clampf((224-event.position.distance_to(CENTER))/126.0,0,1))
			queue_redraw()

func _draw()->void:
	draw_style_box(_case,Rect2(Vector2.ZERO,size))
	draw_line(Vector2(17,3),Vector2(size.x-17,3),Color("ede6e9"),3,true)
	draw_circle(CENTER+Vector2(0,5),246,INK,true,-1,true)
	draw_circle(CENTER,246,Color("75677d"),true,-1,true)
	draw_circle(CENTER,242,Color("a59aa9"),true,-1,true)
	draw_set_transform(CENTER,rotation_phase,Vector2.ONE*2.1)
	Art.disc(self,Vector2.ZERO,false,false)
	draw_circle(Vector2.ZERO,40,tint,true,-1,true)
	if label_scan:
		draw_colored_polygon(label_rim,Color.WHITE,label_uv,label_scan)
	else:
		draw_arc(Vector2.ZERO,37,0,TAU,96,Color("f7debf"),.75,true)
		draw_string(get_theme_default_font(),Vector2(-34,-13),"S O L",HORIZONTAL_ALIGNMENT_CENTER,68,11,Color("fff1d7"))
		draw_string(get_theme_default_font(),Vector2(-34,22),"Nº %03d"%serial,HORIZONTAL_ALIGNMENT_CENTER,68,10,Color("fff1d7"))
	draw_circle(Vector2.ZERO,4,INK)
	draw_circle(Vector2(0,-1),3,Color("ece5df"))
	draw_set_transform(Vector2.ZERO)
	for i in 2:
		var at:=Vector2(53+i*49,462)
		draw_circle(at+Vector2(0,4),16,Color("918199"))
		draw_circle(at,16,(Color("ffcba0") if spinning else Color("b397c7")) if i==0 else Color("ead1b2"))
	draw_rect(Rect2(56,335,56,15),Color("a194aa"))
	draw_circle(HINGE,40,Color("b3a8b9"))
	draw_circle(HINGE,33,INK)
	draw_set_transform(HINGE,angle)
	draw_line(Vector2(-34,0),Vector2(272,0),Color("46375447"),21,true)
	draw_line(Vector2(270,0),Vector2(REACH,0),Color("46375447"),32,true)
	draw_line(Vector2(-34,-5),Vector2(300,-5),INK,17,true)
	draw_line(Vector2(18,-8),Vector2(276,-8),Color("a699b2"),6,true)
	draw_rect(Rect2(-47,-23,44,36),Color("746684"))
	draw_rect(Rect2(270,-20,52,32),INK)
	draw_rect(Rect2(304,-20,15,32),Color("efb69e"))
	draw_line(Vector2(287,0),Vector2(279,34),INK,6,true)
	draw_circle(Vector2.ZERO,15,Color("958ba1"))
	draw_circle(Vector2.ZERO,9,Color("d9cfdd"))
	draw_set_transform(Vector2.ZERO)
	if has_focus():draw_arc(CENTER,249,0,TAU,128,Color("ffefcd"),3,true)

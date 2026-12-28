extends Control
## Same lavender cabinet, dark platter and left-hand arm as the shop foreground.
signal toggle_requested
signal cue_requested(fraction:float)
signal needle_lifted

const Art=preload("res://scripts/town_sound/record_shop/PackagingArtwork.gd")
const Light=preload("res://scripts/ui/lamplight.gd")
const CENTER:=Vector2(395,260)
const HINGE:=Vector2(84,69)
const REACH:=316.0
const REST:=PI*.5
const INK:=Color("54465f")
var angle:=REST
var rotation_phase:=0.0
var spinning:=false
var motor:=0.0
var lamp:=0.0
var light:=preload("res://scripts/town_sound/record_shop/ListeningLight.gd").new()
var sky_print:Texture2D
var sky_rim:=PackedVector2Array()
var sky_uv:=PackedVector2Array()
var lift:=1.0
var fraction:=0.0
var tint:=Color("d0827b")
var serial:=1
var label_scan:Texture2D
var label_rim:=PackedVector2Array()
var label_uv:=PackedVector2Array()
var _full_label_uv:=PackedVector2Array()
var arm_held:=false
var _start:=Vector2.ZERO
var _moved:=false
var _case:=StyleBoxFlat.new()

# Reuse the exact jacket framing when the sleeve goes on the deck.
# The ordinary label mapping is restored even when the next side has no scan.
func mount_label(scan:Texture2D,frame:Rect2)->void:
	label_scan=scan
	label_uv=_full_label_uv
	if scan==null or not frame.has_area():return
	var extent:=scan.get_size()
	var scale_uv:=frame.size/extent
	var region:=Transform2D(Vector2(scale_uv.x,0),Vector2(0,scale_uv.y),frame.position/extent)
	label_uv=region*_full_label_uv

func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 72:
		var direction:=Vector2.from_angle(TAU*i/72.0)
		if sky_print:
			# A stationary reflection, clipped to the vinyl. Preserve the
			# print's aspect even when the camera used the square setting.
			var extent:=sky_print.get_size()
			sky_rim.append(direction*110)
			sky_uv.append(direction*.49*minf(extent.x,extent.y)/extent+Vector2(.5,.5))
		label_rim.append(direction*39.0)
		_full_label_uv.append(direction*.48+Vector2(.5,.5))
	label_uv=_full_label_uv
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
	# The needle can come off the groove at once. The heavy platter coasts.
	var previous:=motor
	var last_lift:=lift
	var last_light:=lamp
	motor=move_toward(motor,1.0 if spinning else 0.0,delta*(3.8 if spinning else 1.42))
	rotation_phase=fposmod(rotation_phase+TAU*delta*(motor+previous)/3.6,TAU)
	var lowering:=spinning and not (arm_held and _moved) and absf(angle-groove(fraction))<.12
	lift=move_toward(lift,0.0 if lowering else 1.0,delta*10.0)
	lamp=move_toward(lamp,1.0 if spinning else 0.0,delta*(2.5 if spinning else 1.2))
	if before!=angle or motor>0 or previous!=motor or last_lift!=lift or last_light!=lamp:
		queue_redraw()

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
		if not _moved and event.position.distance_to(_start)>8:
			_moved=true
			needle_lifted.emit()
		if _moved:
			angle=groove(clampf((224-event.position.distance_to(CENTER))/126.0,0,1))
			queue_redraw()

# Two windows reflected in opposite sectors of the grooves. The highlight
# rocks a little with the pressing, rather than orbiting like the label.
func _reflection(bearing:float,width:float,tint_color:Color)->void:
	var points:=PackedVector2Array()
	var colours:=PackedColorArray()
	for outer in [false,true]:
		for i in 13:
			var f:float=(12-i if outer else i)/12.0
			var axis:=Vector2.from_angle(bearing+width*(f-.5))
			points.append(CENTER+axis*(234.0 if outer else 86.0))
			colours.append(Color(tint_color,tint_color.a*sin(PI*f)))
	draw_polygon(points,colours)

func _draw()->void:
	_case.bg_color=light.case_colour
	draw_style_box(_case,Rect2(Vector2.ZERO,size))
	draw_line(Vector2(17,3),Vector2(size.x-17,3),Color("ede6e9"),3,true)
	light.on_case(self)
	draw_circle(CENTER+Vector2(0,5),246,INK,true,-1,true)
	draw_circle(CENTER,246,Color("75677d"),true,-1,true)
	draw_circle(CENTER,242,Color("a59aa9"),true,-1,true)
	draw_set_transform(CENTER,rotation_phase,Vector2.ONE*2.1)
	Art.disc(self,Vector2.ZERO,false,false)
	if sky_print and lamp>0:
		draw_set_transform(CENTER,0,Vector2.ONE*2.1)
		draw_colored_polygon(sky_rim,Color(1,1,1,.36*lamp*(1.0-lift)),sky_uv,sky_print)
		draw_set_transform(CENTER,rotation_phase,Vector2.ONE*2.1)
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
	var accent:=light.level*smoothstep(.16,.82,light.pulse)*(.52+.67*light.pace)
	var bearing:=-.94+.055*sin(rotation_phase)+(.18*(light.warmth-.5)+.085*sin(light.tide))*light.level
	_reflection(bearing,.45+.24*accent,Color(light.lamp,.07+.12*lamp+.19*accent))
	_reflection(bearing+.32+.05*light.level*sin(light.tide*1.4),.08+.035*light.level*light.treble,Color("ffe5ba",.04+.09*lamp+.21*accent))
	_reflection(bearing+PI,.58+.32*accent,Color(light.reflected,.04+.14*lamp+.235*accent))
	light.on_vinyl(self,CENTER,bearing,accent)
	# Grazing light falls on the metal lip. The opposite edge picks up
	# the window, while the warmer edge follows the attack of the sound.
	if light.level>.002:
		var width:float=.34+.32*light.openness
		var glint:float=bearing+.10*sin(light.tide*.73)
		draw_arc(CENTER,243,glint-width,glint+width,44,Color(light.lamp,light.level*(.36+.5*accent)),3.4,true)
		draw_arc(CENTER,244,glint+PI-.63,glint+PI+.63,44,Color(light.reflected,light.level*(.44+.31*light.treble)),3,true)
		var spot:=CENTER+Vector2.from_angle(glint)*241
		Light.pool(self,spot,Vector2(56,52),Color(light.lamp,light.level*(.19+.35*accent)))
	# A stationary pin above the rotating label.
	draw_circle(CENTER+Vector2(1,2),8,Color("2923319e"),true,-1,true)
	draw_circle(CENTER,6.5,Color("c3a489"),true,-1,true)
	draw_circle(CENTER-Vector2(1,1),4.5,Color("f8e7c6"),true,-1,true)
	Light.pool(self,Vector2(53,462),Vector2(69,58)*(1.0+.37*accent),Color(light.lamp,.43*lamp+.45*accent))
	for i in 2:
		var at:=Vector2(53+i*49,462)
		draw_circle(at+Vector2(0,2),20,Color("50465c"),true,-1,true)
		draw_circle(at+Vector2(0,4),16,Color("918199"))
		draw_circle(at,16,(Color("ffcba0") if spinning else Color("b397c7")) if i==0 else Color("ead1b2"))
		draw_arc(at,13,3.4,4.9,12,Color("fff7d4"),1.5,true)
		if i==1:draw_line(at+Vector2(2,-13),at+Vector2(1,-4),Color("835967"),2.6,true)
	Light.pool(self,Vector2(52,458),Vector2(18,18),Color("fff6c9",minf(1.0,lamp*.65+accent*.60)))
	# The tonearm passes over the focus rim and the padded rest.
	if has_focus():draw_arc(CENTER,249,0,TAU,144,Color("ffefcd"),2.5,true)
	draw_rect(Rect2(57,338,56,15),Color("51436666"))
	draw_rect(Rect2(55,333,58,16),Color("837687"))
	draw_rect(Rect2(62,333,44,8),Color("51465e"))
	draw_line(Vector2(55,334),Vector2(62,334),Color("f6dab4"),2)
	draw_line(Vector2(106,334),Vector2(113,334),Color("f6dab4"),2)
	draw_circle(HINGE+Vector2(2,5),40,Color("39233646"),true,-1,true)
	draw_circle(HINGE,40,Color("b3a8b9"))
	draw_circle(HINGE,33,INK)
	draw_arc(HINGE,37,3.1,5.0,24,Color("ffedd2"),2,true)
	draw_arc(HINGE,25,-.18,1.73,24,Color("af9ca4"),2,true)
	draw_set_transform(HINGE,angle)
	var shadow:=Vector2(275,3+lift*14)
	draw_line(Vector2(-34,0),shadow,Color("24192f",.39-.17*lift),21+lift*3,true)
	draw_line(shadow,shadow+Vector2(46,0),Color("24192f",.45-.18*lift),32+lift*3,true)
	draw_line(Vector2(-34,-5),Vector2(300,-5),INK,17,true)
	draw_line(Vector2(18,-8),Vector2(276,-8),Color("a699b2"),6,true)
	draw_rect(Rect2(-47,-23,44,36),Color("746684"))
	for k in 3:draw_line(Vector2(-41+5*k,-21),Vector2(-41+5*k,11),Color("ad97a4"),2,true)
	draw_line(Vector2(23,-11),Vector2(269,-11),Color("ffefd9",.52+.32*light.level),1.7,true)
	draw_rect(Rect2(223,-14,7,18),Color("caa87a"))
	draw_rect(Rect2(270,-20,52,32),INK)
	draw_rect(Rect2(304,-20,15,32),Color("efb69e"))
	draw_line(Vector2(306,-18),Vector2(317,-18),Color("fff2cd",.55+.4*lift),3,true)
	draw_line(Vector2(287,0),Vector2(279,34),INK,6,true)
	draw_circle(Vector2.ZERO,15,Color("958ba1"))
	draw_circle(Vector2.ZERO,9,Color("d9cfdd"))
	draw_line(Vector2(-5,-1),Vector2(5,-1),INK,2,true)
	draw_circle(Vector2(290,-5),3,Color("d9cfdd"),true,-1,true)
	draw_set_transform(Vector2.ZERO)

extends Control
## A reserved egg stays on the board until a deliberate strike. Both shell
## halves use the actual ingredient painting. The filling is the live pan body.
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
const Crack = preload("res://modules/restaurant/world/egg_crack_effect.gd")
const SHELL_SIZE := Vector2(139,156)
const ANGLE := .99
const START := Vector2(963,295)
const SEAM := [Vector2(0,.5),Vector2(.15,.46),Vector2(.27,.51),Vector2(.43,.45),
	Vector2(.58,.54),Vector2(.72,.49),Vector2(.86,.55),Vector2(1,.51)]

var egg: RigidBody2D
var opening := false
var pan
var shell: Texture2D
var prompt: Label
var held := false
var at := START
var strike := Vector2.INF
var _from: Vector2
var _time := 0.0
var _impact := 0.0
var _grip_offset := Vector2.ZERO
var _returning := false
var _hover := false
var _lift := 0.0
var _touching := false
var _stream_end := Vector2.INF
var _drop := Vector2.INF
var _halves: Array[PackedVector2Array] = []

func _ready() -> void:
	name = "RimEgg"
	pan = get_parent()
	size = pan.size
	z_index = 3
	shell = Sprites.food("egg")
	for y in [0,1]:
		var poly := PackedVector2Array(SEAM)
		poly.append(Vector2(1,y))
		poly.append(Vector2(0,y))
		_halves.append(poly)
	prompt = pan.game.truck_room.object_caption(self,
		"Tap the rim or drag the egg to it." if pan.english else "点锅沿，或把鸡蛋拖到锅沿。",
		Rect2(434,818,714,56),29)
	focus_mode = Control.FOCUS_ALL
	grab_focus()
	queue_redraw()

func _on_edge(p:Vector2) -> bool:
	# The light metal lip is outside the food's safe turning radius.
	return absf(p.distance_to(pan.CENTER)-pan.RIM-26)<41

func _release() -> void:
	held = false
	_touching = false
	_hover = false
	_returning = true
	mouse_default_cursor_shape = CURSOR_ARROW

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and not opening and not strike.is_finite():
		_release()
		at = START

func _gui_input(event:InputEvent) -> void:
	accept_event()
	if pan.game.modal.visible or strike.is_finite(): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_knock(START)
		return
	if event is InputEventMouseMotion:
		_hover = at.distance_to(event.position)<83
		if held:
			# Keep the point of contact under the hand. Ease the last few
			# pixels onto the metal, without opening a shell over the centre.
			at = event.position + _grip_offset
			_touching = _on_edge(at) or _on_edge(event.position)
			if _touching:
				var lip:Vector2 = pan.CENTER+pan.CENTER.direction_to(at)*(pan.RIM+26)
				at = at.lerp(lip,.52)
		mouse_default_cursor_shape = CURSOR_DRAG if held else (CURSOR_POINTING_HAND if _on_edge(event.position) or _hover else CURSOR_ARROW)
	if not event is InputEventMouseButton: return
	var p:Vector2 = event.position
	if event.pressed and (event.button_index==MOUSE_BUTTON_RIGHT or pan.get_node("SwapView").get_rect().has_point(p)):
		pan.game.prep.cancel()
		pan.game.service.board()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT: return
	if event.canceled:
		_release()
	elif event.pressed:
		if at.distance_to(p)<85:
			held = true
			_grip_offset = at-p
			_returning = false
		elif _on_edge(p):
			_knock(p)
	elif held:
		# A quick drag can have no intermediate motion event.
		var end := p+_grip_offset
		if _on_edge(end) or _on_edge(p):
			_knock(end if _on_edge(end) else p)
		else: _release()

func _knock(p:Vector2) -> void:
	_from = at
	_release()
	_returning = false
	strike = pan.CENTER+pan.CENTER.direction_to(p)*(pan.RIM+26)
	prompt.hide()
	mouse_default_cursor_shape = CURSOR_ARROW

func _process(dt:float) -> void:
	if pan.game.modal.visible: return
	if not is_instance_valid(egg) or egg.is_queued_for_deletion() or pan.game.service.phase!="pan":
		queue_free()
		return
	_time += dt
	_lift = move_toward(_lift,1.0 if held or _hover else 0.0,dt*10)
	if _returning:
		at = at.lerp(START,1.0-exp(-dt*23.0))
		if at.distance_squared_to(START)<.16:
			at = START
			_returning = false
	if strike.is_finite():
		_impact += dt
		if not opening:
			var beat := minf(_impact/.105,1.0)
			at = _from.lerp(strike,beat*beat) + Vector2.UP*18.0*sin(beat*PI)
			if _impact>=.105:
				opening = pan.game.prep.knock_egg()
				if not opening:
					pan.game.prep.cancel()
					return
				_impact = 0
		else:
			# Bring the tapped egg in over the pan before the two halves part.
			var over:Vector2 = _stream_end if _stream_end.is_finite() else pan.CENTER
			at = strike.lerp(over+Vector2.UP*74,smoothstep(.01,.26,_impact)) + Vector2.UP*12*sin(PI*minf(_impact/.095,1.0))
			if not egg.get_meta("egg_cracking",false) and _impact>=.62:
				pan.game.prep.rim_egg = null
				queue_free()
				return
	queue_redraw()

func pour(body:RigidBody2D,face:Node2D) -> void:
	if body!=egg: return
	# A small drop becomes the very same white and yolk that go on the plate.
	_stream_end = face.position
	_drop = at.lerp(_stream_end,smoothstep(.19,Crack.DURATION*.82,_impact))
	face.position = _drop
	face.scale *= smoothstep(.095,Crack.DURATION*.81,_impact)

func _draw() -> void:
	if not opening:
		var angle:float = (at-pan.CENTER).angle()
		var arc := .33 if _touching else .23
		draw_arc(pan.CENTER,pan.RIM+26,angle-arc,angle+arc,22,Color("fff6ce") if _touching else Color("ffe9a2",.73+.22*sin(_time*4)),12 if _touching else 9,true)
		var press := .045 if _touching else 0.0
		draw_set_transform(at-Vector2(0,_lift*5),ANGLE-.05*_lift,Vector2(1+press,1-press))
		draw_texture_rect(shell,Rect2(-SHELL_SIZE*.5+Vector2(8,-6),SHELL_SIZE),false,Color(.16,.08,.04,.24))
		draw_texture_rect(shell,Rect2(-SHELL_SIZE*.5,SHELL_SIZE),false)
		return
	var spread := smoothstep(.075,.36,_impact)
	var fade := 1.0-smoothstep(.42,Crack.DURATION,_impact)
	if _drop.is_finite() and _impact>.19 and _impact<.54:
		# Stretch the last thread of white from the broken edge of the
		# left half. Keep it behind the shell and off the falling yolk.
		var lip := at+Vector2(-69,-29)*spread
		lip += ((SEAM[1]-Vector2(.5,.5))*SHELL_SIZE).rotated(ANGLE-spread*.46)
		var tail := _drop+Vector2(-12,-3)
		var taper := 1.0-smoothstep(.32,.54,_impact)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for step in 13:
			var f := step/12.0
			var mid := lip.lerp(tail,f)
			mid.x += sin(f*PI)*12*taper
			var side := Vector2.RIGHT*taper*(3+7*pow(1-f,4)+6*pow(f,3))
			left.append(mid-side)
			right.append(mid+side)
		right.reverse()
		draw_colored_polygon(left+right,Color("fff3cf",.56*taper))
		draw_circle(tail,8*taper,Color("fff3cf",.44*taper))
	for i in 2:
		var side := 1 if i==0 else -1
		draw_set_transform(at+Vector2(side*69,-29)*spread,ANGLE+side*spread*.46)
		var uv := _halves[i]
		var points := PackedVector2Array()
		for p in uv: points.append((p-Vector2(.5,.5))*SHELL_SIZE)
		draw_polygon(points,PackedColorArray([Color(1,1,1,fade)]),uv,shell)
		if spread<.45:
			draw_polyline(points.slice(0,SEAM.size()),Color("86583f",fade),3,true)

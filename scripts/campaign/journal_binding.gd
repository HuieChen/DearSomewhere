extends Control
## The strap is attached to the back board. The front board pivots at the binding.
signal lift_changed(amount: float)
signal reading_ready
signal material_sound(cue: String)

const CLOSED := preload("res://assets/authoring/grandma_notebook_20261205/closed.png")
const BODY := preload("res://assets/authoring/grandma_notebook_20261205/cover_body.png")
const STRAP := preload("res://assets/authoring/grandma_notebook_20261205/clasp_front.png")
const UNDERSIDE := preload("res://assets/authoring/grandma_notebook_20261205/clasp_back.png")
const SHELL_SCALE := .647
const COVER_TOP := 64.0
const CLOSED_SPINE := 519.0
const OPEN_SPINE := 800.0
const SOURCE_HINGE := 102.0
const STRAP_RECT := Rect2(759, 514, 264, 184)
const STUD := Vector2(860, 605)
enum State { FASTENED, LOOSE, READING }

var state := State.FASTENED
var release_amount := 0.0
var lift := 0.0
var _clasp: Control
var _cover: Control
var _motion: Tween
var _held := false
var _down := Vector2.ZERO
var _max_travel := 0.0
var _focus_ink := false
var _cover_sounding := false

func setup(already_opened := false) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var origin := Vector2(CLOSED_SPINE - SOURCE_HINGE * SHELL_SCALE, COVER_TOP)
	_clasp = _hotspot("JournalClasp", Rect2(origin + STRAP_RECT.position * SHELL_SCALE - Vector2(6, 6), STRAP_RECT.size * SHELL_SCALE + Vector2(12, 12)))
	_cover = _hotspot("JournalCoverEdge", Rect2(origin + Vector2(150, 0) * SHELL_SCALE, Vector2(835, 1193) * SHELL_SCALE))
	if already_opened:
		state = State.LOOSE
		release_amount = 1.0
		_clasp.hide()
		_cover.grab_focus()
	else:
		_cover.hide()
		_clasp.grab_focus()
	get_window().focus_exited.connect(_cancel_gesture)

func set_names(fastener: String, lid: String) -> void:
	_clasp.accessibility_name = fastener
	_cover.accessibility_name = lid

func _hotspot(id: String, rect: Rect2) -> Control:
	var hit := BaseButton.new()
	hit.name = id
	hit.position = rect.position
	hit.size = rect.size
	hit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	hit.focus_mode = FOCUS_ALL
	hit.gui_input.connect(_gesture.bind(hit))
	hit.focus_entered.connect(queue_redraw)
	hit.focus_exited.connect(queue_redraw)
	add_child(hit)
	return hit

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		_focus_ink = true
		queue_redraw()

func _busy() -> bool:
	return is_instance_valid(_motion) and _motion.is_running()

func _gesture(event: InputEvent, hit: Control) -> void:
	if event is InputEventKey and (event.is_action("ui_accept") or event.keycode == KEY_SPACE):
		hit.accept_event()
		if event.pressed and not event.echo and not _held and not _busy():
			_focus_ink = true
			_commit()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		hit.accept_event()
		if _busy(): return
		var at: Vector2 = hit.position + event.position
		if event.pressed:
			_focus_ink = false
			_held = true
			_down = at
			_max_travel = 0.0
			queue_redraw()
		elif _held:
			_track(at)
			_held = false
			var tap := _max_travel < 9.0 and hit.get_rect().has_point(at)
			var enough := at.x - _down.x >= 38.0 if state == State.FASTENED else lift >= .24
			if not event.canceled and (tap or enough):
				_commit()
			else:
				_return_to_rest()
	elif event is InputEventMouseMotion and _held:
		_track(hit.position + event.position)
		hit.accept_event()

func _track(at: Vector2) -> void:
	var delta := at - _down
	_max_travel = maxf(_max_travel, delta.length())
	if state == State.FASTENED:
		_set_strap(.145 * clampf((delta.x - 3.0) / 98.0, 0.0, 1.0))
	else:
		_set_lift(clampf((-delta.x - 4.0) / 450.0, 0.0, .90))
		if lift >= .15: _sound_cover()

func _cancel_gesture() -> void:
	if _held:
		_held = false
		_return_to_rest()

func _return_to_rest() -> void:
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if state == State.FASTENED:
		_motion.tween_method(_set_strap, release_amount, 0.0, .19)
	else:
		_motion.tween_method(_set_lift, lift, 0.0, .24)
		_motion.tween_callback(func(): _cover_sounding = false)

func _sound_cover() -> void:
	if not _cover_sounding:
		_cover_sounding = true
		material_sound.emit("journal_cover")

func _commit() -> void:
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if state == State.FASTENED:
		material_sound.emit("journal_clasp")
		_motion.tween_method(_set_strap, release_amount, 1.0, lerpf(.38, .22, release_amount))
		_motion.tween_callback(func():
			state = State.LOOSE
			_clasp.hide()
			_cover.show()
			_cover.grab_focus()
			queue_redraw())
	elif state == State.LOOSE:
		_sound_cover()
		_motion.tween_method(_set_lift, lift, 1.0, maxf(.24, .74 * (1.0 - lift)))
		_motion.tween_callback(func():
			state = State.READING
			_cover.hide()
			reading_ready.emit()
			hide())

func _set_strap(value: float) -> void:
	release_amount = value
	queue_redraw()

func _set_lift(value: float) -> void:
	lift = value
	lift_changed.emit(value)
	queue_redraw()

static func spine_at(amount: float) -> float:
	return lerpf(CLOSED_SPINE, OPEN_SPINE, smoothstep(0.0, 1.0, amount))

func _draw() -> void:
	var spine := spine_at(lift)
	var origin := Vector2(spine - SOURCE_HINGE * SHELL_SCALE, COVER_TOP)
	if release_amount <= .0001 and lift <= .0001:
		draw_texture_rect(CLOSED, Rect2(origin, CLOSED.get_size() * SHELL_SCALE), false)
	else:
		var angle := PI * lift
		var face_width := cos(angle)
		var shoulder := sin(angle)
		# During the turn the loose tongue slips behind the stationary back board.
		if release_amount > .5 and lift < .86:
			_draw_loose_strap(origin, maxf(0.0, 1.0 - smoothstep(.10, .86, lift)))
		if lift < .5:
			var hinge := Vector2(spine, COVER_TOP)
			var shade := 1.0 - .14 * shoulder
			var left := -SOURCE_HINGE * SHELL_SCALE * face_width
			var right := (BODY.get_width() - SOURCE_HINGE) * SHELL_SCALE * face_width
			var height := BODY.get_height() * SHELL_SCALE
			var tilt := 13.0 * shoulder
			var quad := PackedVector2Array([hinge + Vector2(left, 0), hinge + Vector2(right, -tilt),
				hinge + Vector2(right, height + tilt * .45), hinge + Vector2(left, height)])
			draw_polygon(quad, PackedColorArray([Color(shade, shade, shade)]),
				PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]), BODY)
			var stud_at := hinge + Vector2((STUD.x - SOURCE_HINGE) * SHELL_SCALE * face_width,
				STUD.y * SHELL_SCALE - tilt * .27)
			_socket(stud_at, face_width, .74)
		if lift <= .0001 and release_amount <= .5:
			_draw_loose_strap(origin, 1.0)
	if _focus_ink and ((_clasp and _clasp.has_focus()) or (_cover and _cover.has_focus())):
		if state == State.FASTENED:
			var clasp_at := origin + STUD * SHELL_SCALE
			preload("res://scripts/ui/interaction_feedback.gd").draw_local_light(self,Rect2(clasp_at-Vector2(64,55),Vector2(128,110)),1.0)
		elif state == State.LOOSE and lift == 0:
			var corner := origin + Vector2(880, 480) * SHELL_SCALE
			preload("res://scripts/ui/interaction_feedback.gd").draw_local_light(self,Rect2(corner,Vector2(110,145)),1.0)

func _draw_loose_strap(origin: Vector2, visibility_ratio: float) -> void:
	var projection := cos(PI * release_amount)
	if absf(projection) * visibility_ratio < .04: return
	var reverse := projection < 0
	var bend := smoothstep(.45, 1.0, release_amount)
	var x_scale := projection * lerpf(1.0, .49 * visibility_ratio, bend)
	var texture := UNDERSIDE if reverse else STRAP
	var anchor := origin + Vector2(990, STRAP_RECT.position.y) * SHELL_SCALE
	var edge := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		var distance := 990.0 - (STRAP_RECT.position.x + u * STRAP_RECT.size.x)
		var t := clampf(distance / 231.0, 0, 1)
		var sag := (35.0 * bend * t * t - 24.0 * sin(PI * release_amount) * t) * SHELL_SCALE
		var tip := anchor + Vector2(-distance * SHELL_SCALE * x_scale, sag + 14.0 * bend * t)
		edge.append(tip)
		lower.append(tip + Vector2(0.0, STRAP_RECT.size.y * SHELL_SCALE * (1 - .24 * t * bend)))
	for i in 12:
		var u := i / 12.0
		var v := (i + 1) / 12.0
		var shade := 1.0 - bend * (.12 + .18 * sin(PI * u))
		draw_polygon(PackedVector2Array([edge[i], edge[i+1], lower[i+1], lower[i]]),
			PackedColorArray([Color(shade, shade, shade)]),
			PackedVector2Array([Vector2(u,0),Vector2(v,0),Vector2(v,1),Vector2(u,1)]), texture)
	if reverse:
		var k := (STUD.x - STRAP_RECT.position.x) / STRAP_RECT.size.x * 12
		var top := edge[floori(k)].lerp(edge[ceili(k)], fmod(k, 1))
		var bottom := lower[floori(k)].lerp(lower[ceili(k)], fmod(k, 1))
		_socket(top.lerp(bottom, .495), absf(x_scale), .8)

func _socket(at: Vector2, width: float, radius_scale: float) -> void:
	draw_set_transform(at, 0.0, Vector2(maxf(width, .005), 1) * radius_scale)
	draw_circle(Vector2.ZERO, 13, Color("ba817c"), true, -1, true)
	draw_circle(Vector2.ZERO, 10.8, Color("efd0b4"), true, -1, true)
	draw_circle(Vector2.ZERO, 6, Color("a07470"), true, -1, true)
	draw_set_transform(Vector2.ZERO)


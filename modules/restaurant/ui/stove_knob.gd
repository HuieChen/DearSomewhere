extends Control

signal heat_selected(level: String)

const LEVELS := ["off", "low", "medium", "high"]
const DETENTS := [-1.18, -.39, .39, 1.18]
const CENTER := Vector2(57, 55)
const FACE_RADIUS := 26.0
const FONT = preload("res://modules/restaurant/ui/paper_ink.gd")
var english := false
var level_index := 0
var enabled := true
var turning := false

func _ready() -> void:
	name = "StoveKnob"
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func sync_heat(level: String, temperature: float, available: bool) -> void:
	var next := maxi(LEVELS.find(level), 0)
	if next != level_index or available != enabled:
		level_index = next
		enabled = available
		if not enabled: finish_turn()
		queue_redraw()
	var setting: String = (["Off", "Low", "Medium", "High"] if english else ["关火", "小火", "中火", "大火"])[level_index]
	accessibility_name = ("%s, pan %d°" if english else "%s，锅温 %d°") % [setting, roundi(temperature)]
	# Godot keeps an already-open tooltip's text until the pointer leaves.
	# Keep instructions static; current heat stays on the moving dial and AX name.
	tooltip_text = "Turn knob · ↑↓ heat · Home off" if english else "转动旋钮 · ↑↓ 调火 · Home 关火"

func _gui_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled:
			finish_turn()
			accept_event()
			return
		if not event.pressed and turning and _has_point(event.position):
			_turn_to(event.position)
		turning = event.pressed
		if turning:
			grab_focus()
			_turn_to(event.position)
		accept_event()
	elif event is InputEventMouseMotion and turning:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_turn_to(event.position)
			accept_event()
		else:
			finish_turn()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP, KEY_RIGHT: _select(level_index + 1)
			KEY_DOWN, KEY_LEFT: _select(level_index - 1)
			KEY_HOME: _select(0)
			KEY_END: _select(3)
			_: return
		accept_event()

func finish_turn() -> bool:
	var was_turning := turning
	turning = false
	return was_turning

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: finish_turn()

func _turn_to(point: Vector2) -> void:
	var offset := point - CENTER
	if offset.length() < 10.0:
		return
	var angle := clampf(atan2(offset.x, -offset.y), DETENTS[0], DETENTS[-1])
	_select(roundi(inverse_lerp(DETENTS[0], DETENTS[-1], angle) * 3.0))

func _select(index: int) -> void:
	index = clampi(index, 0, LEVELS.size() - 1)
	if index != level_index:
		heat_selected.emit(LEVELS[index])

func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) and point.distance_squared_to(CENTER) <= 42.0 * 42.0

func _draw() -> void:
	var ink := Color("ead8b3") if enabled else Color("9e9480")
	if has_focus() or get_rect().has_point(get_parent().get_local_mouse_position()):
		draw_arc(CENTER, 31, -PI, 0.0, 24, Color("edddc1"), 2.0, true)
	for i in DETENTS.size():
		var tick := Vector2.UP.rotated(DETENTS[i])
		draw_line(CENTER + tick * 33, CENTER + tick * 39, ink, 2.0, true)
	draw_circle(CENTER + Vector2(0, 1), FACE_RADIUS, Color("9e462e"), true, -1.0, true)
	draw_circle(CENTER - Vector2(0, 1), FACE_RADIUS - 1.3, Color("bd5838") if enabled else Color("a1644d"), true, -1.0, true)
	draw_arc(CENTER, FACE_RADIUS - 3.0, 3.45, 5.6, 21, Color("de885d"), 2.5, true)
	var ridge := Vector2.UP.rotated(DETENTS[level_index])
	draw_line(CENTER + ridge * 14, CENTER + ridge * 22, ink, 2.8, true)

extends Control
## A single paper tab. Capture the portion on press so that a late release
## can never turn "put back" into "clear everything".
const HOLD_SECONDS := .65
const CANCELLED := -1
const COUNTER := 0
var kitchen
var tab: Button
var target := CANCELLED
var held_seconds := 0.0

func setup(game, button: Button) -> void:
	kitchen = game
	tab = button
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tab.button_down.connect(_begin)
	tab.pressed.connect(_commit)
	tab.focus_exited.connect(cancel)
	tab.mouse_exited.connect(cancel)
	visibility_changed.connect(cancel)
	kitchen.world.held_changed.connect(func(_title: String): refresh_caption())
	refresh_caption()

func _subject() -> int:
	var world = kitchen.world
	if not is_visible_in_tree() or not world.controls_enabled or world._pending_drop or world._squeezing:
		return CANCELLED
	var food: RigidBody2D = world._held
	if not is_instance_valid(food): return COUNTER
	if food.get_meta("egg_opening", false): return CANCELLED
	return food.get_instance_id()

func refresh_caption() -> void:
	var food: RigidBody2D = kitchen.world._held
	var title := "松开清空" if held_seconds >= HOLD_SECONDS else "按住清空台面"
	if is_instance_valid(food):
		title = "放回去" if kitchen._can_put_away(food) else "丢弃这一份"
	tab.text = kitchen._word(title)
	tab.accessibility_name = tab.text

func _begin() -> void:
	cancel()
	target = _subject()

func cancel() -> bool:
	if target == CANCELLED: return false
	target = CANCELLED
	held_seconds = 0.0
	refresh_caption()
	queue_redraw()
	return true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: cancel()

func _process(delta: float) -> void:
	var world = kitchen.world
	tab.disabled = world._pending_drop or (is_instance_valid(world._held) and world._held.get_meta("egg_opening", false))
	if target == CANCELLED: return
	if not tab.button_pressed or target != _subject():
		cancel()
		return
	if target != COUNTER or held_seconds >= HOLD_SECONDS: return
	# A single stalled frame should not arm a destructive action.
	held_seconds = minf(HOLD_SECONDS, held_seconds + minf(delta, .08))
	if held_seconds >= HOLD_SECONDS:
		refresh_caption()
		kitchen.world.audio.play_effect("tap", .5)
	queue_redraw()

func _draw() -> void:
	if held_seconds <= 0.0: return
	var start := Vector2(16, size.y - 5)
	var line := Vector2(size.x - 32, 0)
	draw_line(start, start + line, Color("88644548"), 3.0, true)
	draw_line(start, start + line * (held_seconds / HOLD_SECONDS), Color("9b572e"), 3.0, true)

func _commit() -> void:
	var subject := target
	var ready_to_clear := held_seconds >= HOLD_SECONDS
	if not cancel() or subject != _subject(): return
	if subject != COUNTER:
		_finish_portion()
	elif ready_to_clear:
		kitchen._interact("trash")
	else:
		kitchen._notify("等线走满再松手，锅里和盘里的菜也会一起清掉。")
		kitchen.toast_time = 2.0

func try_drop(viewport_point: Vector2) -> bool:
	var point := tab.get_global_transform_with_canvas().affine_inverse() * viewport_point
	if not Rect2(Vector2.ZERO, tab.size).has_point(point) or _subject() <= COUNTER: return false
	return _finish_portion()

func _finish_portion() -> bool:
	var world = kitchen.world
	if kitchen._can_put_away(world._held):
		if not kitchen._return_to_storage(world._held, true): return false
		world.audio.play_effect("paper", .55)
	elif world.discard_held():
		kitchen._notify("已丢弃这一份。")
	else:
		return false
	kitchen.toast_time = 1.5
	return true

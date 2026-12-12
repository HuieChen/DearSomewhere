extends Node2D
## One reusable cloth; travel while in contact transfers finite residue into the cloth.
var world: Node2D
var active := false
var grab_offset := Vector2.ZERO
var wetness := 0.0
var absorbed_kg := 0.0
var _last_sound := -10.0
var trailing_fold := 0.0
const HOME := Vector2(455, 742)
const CAPACITY_KG := 0.01

func resting_position() -> Vector2:
	return Vector2(566, 693) if world.backdrop_context.get("food_truck", false) else HOME

func _ready() -> void:
	position = resting_position()
	_sync_counter_depth()

func _draw() -> void:
	paint(self)

func paint(target: Node2D) -> void:
	target.draw_set_transform(Vector2.ZERO, trailing_fold * .06, Vector2(1.0 - absf(trailing_fold) * .08, 1.0))
	var paper := Color("efdfbf").darkened(wetness * 0.14)
	var shape := PackedVector2Array([Vector2(-48,-19),Vector2(40,-22),Vector2(48,19),Vector2(-42,24)])
	target.draw_colored_polygon(shape, paper)
	for x in [-24, 4, 28]: target.draw_line(Vector2(x,-18),Vector2(x+5,19),Color("bb705f"),5,true)
	target.draw_line(Vector2(-40,16),Vector2(42,13),Color("c6b493"),2,true)
	if absorbed_kg > 0.000001:
		for i in range(4): target.draw_circle(Vector2(-18+i*12, sin(i*2.0)*8), 5, Color("735038",clampf(absorbed_kg*300,0.12,0.6)))
	target.draw_set_transform(Vector2.ZERO)

func _process(delta: float) -> void:
	if not is_zero_approx(trailing_fold):
		trailing_fold = move_toward(trailing_fold, 0.0, delta * 4.0)
		queue_redraw()
	if not world.controls_enabled: return
	if world.pan.faucet_on and world.pan.faucet_art.can_rinse(position, Vector2(48, 22)):
		wetness = minf(1.0, wetness + delta * 1.4)
		var removed := minf(absorbed_kg, delta * 0.004)
		absorbed_kg -= removed
		world.pan.residue.waste_kg += removed
		queue_redraw()

func wipe_segment(from: Vector2, to: Vector2) -> float:
	if world.cooking or world.pan.active or world.pan.falling or not world.pan.is_empty_for_cleaning(): return 0.0
	# Clip the motion by sampling actual contact. Merely holding still cannot clean.
	var distance := from.distance_to(to)
	if distance < 0.5: return 0.0
	var steps := maxi(1, ceili(distance / 5.0))
	var contact := 0.0
	for i in steps:
		var local: Vector2 = world.pan.local_point(from.lerp(to, (i + 0.5) / steps))
		if ((local - Vector2(810,576)) / Vector2(107,29)).length() <= 1.0: contact += distance / steps
	var wanted := contact * (0.000007 if wetness > 0.25 else 0.0000015)
	var moved: float = world.pan.residue.wipe(minf(wanted, maxf(0.0, CAPACITY_KG - absorbed_kg)))
	absorbed_kg += moved
	if moved > 0.0:
		wetness = maxf(0.0, wetness - contact * 0.00025)
		if world._time - _last_sound > 0.18:
			world.audio.play_effect("wipe")
			_last_sound = world._time
		world.focus_changed.emit("擦净锅底", "还剩 %.1f g 残留 · 抹布脏了可在水龙头下冲洗" % (world.pan.residue.total_kg()*1000))
		queue_redraw()
	return moved

# The narrow strip behind the sink is usable even with a pan in the basin.
# Parked tools stay below the vessel. Only a held tool passes over its rim.
func _sync_counter_depth() -> void:
	var at_sink: bool = world.backdrop_context.get("food_truck",false) and world.pan.faucet_art.BASIN_RECT.grow(45).has_point(position)
	z_index = 3 if at_sink and not active else 42

func _behind_pan(point: Vector2) -> bool:
	return z_index == 3 and preload("res://modules/restaurant/world/pan_geometry.gd").painted_at(world.pan.local_point(point))

func _input(event: InputEvent) -> void:
	if not world.controls_enabled: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		if not event.pressed and active:
			_drag_to(point)
			release_tool(world.backdrop_script != null)
			get_viewport().set_input_as_handled()
		elif event.pressed and Rect2(position-Vector2(50,26), Vector2(100,52)).has_point(point) and not is_instance_valid(world._held) and not world._knife_held and not world.has_active_utensil() and not world.pan.active and not _behind_pan(point):
			active = true
			_sync_counter_depth()
			grab_offset = position - point
			if world.audio.truck_mix: world.audio.play_effect("wipe", .23)
			world.held_changed.emit("抹布")
			world.focus_changed.emit("抹布", "先关火、装盘；在水龙头下打湿，再按住拖过空锅的残留")
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and active:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			release_tool()
			return
		_drag_to(world.get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()

func _drag_to(point: Vector2) -> void:
	var next := (point + grab_offset).clamp(Vector2(50,530),Vector2(1550,765))
	if world.backdrop_context.get("food_truck",false):
		trailing_fold = clampf(trailing_fold - (next.x - position.x) / 64.0, -1.0, 1.0)
		queue_redraw()
	wipe_segment(position, next)
	# Countertop oil and sauce use the same finite cloth capacity as pan dirt.
	var capacity := maxf(0.0, CAPACITY_KG - absorbed_kg)
	var absorbed: Dictionary = world.absorb_spill_segment(position, next, capacity * 1000.0, 0.06, capacity)
	absorbed_kg += float(absorbed.kg)
	if float(absorbed.ml) > 0.001:
		if world._time - _last_sound > 0.18:
			world.audio.play_effect("wipe", 0.5)
			_last_sound = world._time
		queue_redraw()
	position = next

func release_tool(leave_on_counter := false) -> void:
	if not active: return
	active = false
	if not leave_on_counter: position = resting_position()
	_sync_counter_depth()
	if _behind_pan(position): position = resting_position()
	world.held_changed.emit("")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: release_tool()

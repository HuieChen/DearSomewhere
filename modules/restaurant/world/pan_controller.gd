extends Node2D
const Tuning=preload("res://modules/restaurant/domain/physical_tuning.gd")

const SINK_X: = 211.0
const HOME: = Vector2(-25, 110)
const ART_SCALE := preload("res://modules/restaurant/world/pan_geometry.gd").ART_SCALE
const PIVOT: = Vector2(809, 599)
# A tap starts a gentle stream. Dragging the handle can still use its full range.
const FAUCET_TAP_OPENING := 0.42
var world: Node2D
var active: = false
var offset: = Vector2.ZERO
var water_ml: = 0.0
var water_heat: = 22.0
var overflow_water_ml: = 0.0
var faucet_amount: = 0.0
var faucet_on: bool:
	get: return faucet_amount > 0.005
	set(value): faucet_amount = 1.0 if value else 0.0
var faucet_dragging: = false
var _faucet_drag_start := Vector2.ZERO
var _faucet_drag_start_amount: = 0.0
var _faucet_drag_moved := false
var _grab_point: = Vector2.ZERO
var _pointer: = Vector2.ZERO
var angle: = 0.0
var falling: = false
var _fall_speed: = 0.0
var _tipping: = false
var _carried: Array = []
var _last_transport: = 0
var pan_back: Node2D
var pan_front: Node2D
var pan_surface: Node2D
var faucet_art: Node2D
var rigid: RigidBody2D
var grip = preload("res://modules/restaurant/world/physical_grip.gd").new()
var _toss_sound_left := 0.0
var runoff: Node2D
var lid: Node2D:
	get: return world.lid
var overflowing := false
var slosh := 0.0
var slosh_velocity := 0.0
var _last_velocity := Vector2.ZERO
var water_input_ml := 0.0
var rim_water_ml := 0.0
var rim_tint := Color("afc5bc",0.16)
var draining := false
var outflow_ml_s := 0.0
var _paused_velocity := Vector2.ZERO
var _paused_spin := 0.0
var _resting_on_support := false
var recovering := false
var _return_lifted := false
var placing := false
var _placing_time := 0.0
var _hand_start := Vector2.ZERO
var _hand_moved := false
var _follow_center := Vector2.ZERO
var _carry_speed := 0.0
var _lift_speed := 0.0
var _loaded := false
var _light_carry := 0.0
const LOADED_ACCEL := 3100.0
var medium = preload("res://modules/restaurant/domain/broth_appearance.gd").new()
var tap_aeration := 0.0
var tap_surface_point := Vector2(810, 590)

func home_offset() -> Vector2:
	# The drawn vessel has a deep front. Its bottom rests on the authored
	# burner grate, rather than sinking through it and hiding the gas ring.
	return Vector2(376,39) if world.backdrop_context.get("food_truck",false) else HOME

func support_height(at_x: float) -> float:
	if world.backdrop_context.get("food_truck",false):
		if at_x>=faucet_art.BASIN_RECT.position.x and at_x<=faucet_art.BASIN_RECT.end.x:return sink_offset().y
		if absf(at_x-(PIVOT.x+home_offset().x))<148.0:return home_offset().y
	return HOME.y

func sink_offset() -> Vector2:
	# The authored truck tap is lower than the old zoomed worktop. Let the pan
	# sit inside its basin, below the spout, rather than on an invisible counter.
	return Vector2(faucet_art.BASIN_RECT.get_center().x-PIVOT.x,faucet_art.BASIN_RECT.end.y-12.5-PIVOT.y) if world.backdrop_context.get("food_truck",false) else Vector2(SINK_X-PIVOT.x,HOME.y)

func recover_to_stove() -> void:
	if not world.controls_enabled: return
	_resting_on_support = false
	placing = false
	active = false
	recovering = true
	_return_lifted = false
	_tipping = false
	grip.begin(rigid, rigid.global_position)
	grip.target_angle = 0.0
	grip.target = world.to_global(PIVOT + home_offset() - Vector2(0, 60))
	world.focus_changed.emit("平底锅", "扶正，放回灶上。")
var residue = preload("res://modules/restaurant/world/pan_residue.gd").new()

func is_empty_for_cleaning() -> bool:
	for body in world._foods.get_children():
		if not body.is_queued_for_deletion() and not body.get_meta("plated", false) and (body.get_meta("enrolled", false) or body.get_meta("pending", false)) and contains_food(body): return false
	return true

func _ready() -> void :
	z_index = 3
	pan_back = preload("res://modules/restaurant/world/pan_art.gd").new()
	pan_back.controller = self
	pan_back.z_index = 4
	world.add_child(pan_back)
	pan_front = preload("res://modules/restaurant/world/kitchen_foreground.gd").new()
	pan_front.controller = self
	pan_front.z_index = 9
	world.add_child(pan_front)
	pan_surface = preload("res://modules/restaurant/world/pan_surface.gd").new()
	pan_surface.controller = self
	pan_surface.z_index = 7
	world.add_child(pan_surface)
	faucet_art = preload("res://modules/restaurant/world/sink_faucet.gd").new()
	faucet_art.controller = self
	faucet_art.z_index = 11
	world.add_child(faucet_art)
	_build_rigid_pan()
	runoff = preload("res://modules/restaurant/world/water_runoff.gd").new()
	runoff.world = world
	runoff.z_index = 10
	world.add_child(runoff)

func _build_rigid_pan() -> void:
	rigid = RigidBody2D.new()
	rigid.name = "PhysicalPan"
	rigid.mass = Tuning.number("pan","tare_kg")
	rigid.center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	rigid.center_of_mass = Vector2(0,-18)
	rigid.inertia = rigid.mass * Tuning.number("pan","inertia_per_kg")
	rigid.collision_layer = 1 | 64
	rigid.collision_mask = 16 | 128 | 256 | 512
	rigid.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	rigid.contact_monitor = true
	rigid.max_contacts_reported = 12
	rigid.linear_damp = 1.2
	rigid.angular_damp = 3.5
	rigid.physics_material_override = PhysicsMaterial.new()
	rigid.physics_material_override.friction = 0.65
	rigid.physics_material_override.bounce = 0.025
	world.add_child(rigid)
	var segments := [
		[Vector2(695,566), Vector2(732,599)],
		[Vector2(732,599), Vector2(884,599)],
		[Vector2(884,599), Vector2(925,566)],
	]
	if world.backdrop_context.get("food_truck", false):
		# Continue the two bevels up to the painted opening. The old floor
		# ended 28 units below it, so a spatula could push a slice through
		# the open side. Keep the entire top open for pouring and scooping.
		const Mouth = preload("res://modules/restaurant/world/pan_geometry.gd")
		var rim_y := Mouth.CENTER.y - Mouth.RADIUS.y
		segments.append([Vector2(695,566), Vector2(691,rim_y)])
		segments.append([Vector2(925,566), Vector2(929,rim_y)])
	for segment in segments:
		var a: Vector2 = (segment[0] - PIVOT) * ART_SCALE
		var b: Vector2 = (segment[1] - PIVOT) * ART_SCALE
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(a.distance_to(b) + 4, 7)
		shape.position = (a + b) * 0.5
		shape.rotation = (b-a).angle()
		rigid.add_child(shape)
	for side in [-1.0,1.0]:
		var seat := CollisionShape2D.new()
		seat.shape = RectangleShape2D.new()
		seat.shape.size = Vector2(18,4)
		seat.position = Vector2(side*151, -15.4)
		rigid.add_child(seat)
	# A dedicated counter support avoids the food's perspective-plane collision.
	var support := StaticBody2D.new()
	support.set_meta("pan_support",true)
	support.collision_layer = 128
	support.collision_mask = 64 | 256
	var top := PIVOT.y + HOME.y + 3.5
	if world.backdrop_context.get("food_truck", false):
		# Leave the painted basin open. The pan and lid can rest on its floor.
		var basin: Rect2 = faucet_art.BASIN_RECT
		_add_counter_surface(support, 10, basin.position.x, top)
		_add_counter_surface(support, basin.position.x, basin.end.x, basin.end.y - 9)
		_add_counter_surface(support, basin.end.x, 1590, top)
		var grate := PIVOT + home_offset()
		_add_counter_surface(support, grate.x - 88, grate.x + 88, grate.y + 3.5)
	else:
		_add_counter_surface(support, 10, 1590, top)
	world.add_child(support)
	for wall in world._pan_walls:
		wall.collision_layer = 0
		wall.collision_mask = 0
	rigid.freeze = not world.controls_enabled

func _add_counter_surface(support: StaticBody2D, left: float, right: float, top: float) -> void:
	var surface := CollisionShape2D.new()
	surface.shape = RectangleShape2D.new()
	surface.shape.size = Vector2(right - left, 14)
	surface.position = Vector2((left + right) * .5, top + 7)
	support.add_child(surface)

func on_stove() -> bool:
	return absf(offset.x - home_offset().x) < 45 and absf(offset.y - home_offset().y) < 8 and absf(angle) < 0.16 and not active and not falling and not placing

func tap_impact() -> Vector2:
	var spout: Vector2 = faucet_art.outlet()
	const geometry = preload("res://modules/restaurant/world/pan_geometry.gd")
	var pose := transform_pan()
	var center := pose * geometry.CENTER
	var axis_x := pose.x * geometry.RADIUS.x
	var axis_y := pose.y * geometry.RADIUS.y
	var span_squared := axis_x.x * axis_x.x + axis_y.x * axis_y.x
	var dx := spout.x - center.x
	if absf(angle) > .65 or dx * dx >= span_squared: return Vector2.INF
	var height := center.y + dx * (axis_x.x * axis_x.y + axis_y.x * axis_y.y) / span_squared
	if height < spout.y + 2 or height > faucet_art.sink_surface_y() + 9: return Vector2.INF
	if is_instance_valid(lid) and lid.covered:
		return Vector2(spout.x, maxf(spout.y + 1, height - 7))
	var surface := pose * geometry.water_center(world.pan_fill_ratio())
	var drop_y := height + surface.y - center.y
	if world.backdrop_context.get("food_truck", false):
		# Where a vertical stream grazes the sloping side, the available depth
		# shrinks with the actual projected opening, including a tilted pan.
		var depth := absf(axis_x.cross(axis_y)) * sqrt(maxf(0.0, span_squared - dx * dx)) / span_squared
		drop_y = minf(drop_y, height + depth * .76)
	return Vector2(spout.x, maxf(spout.y + 1, drop_y))

func under_tap() -> bool:
	return (not is_instance_valid(lid) or not lid.covered) and tap_impact().is_finite()

func above_sink() -> bool:
	var destination := sink_offset()
	return absf(offset.x-destination.x)<70 and absf(offset.y-destination.y)<45

func _process(_delta: float) -> void:
	pan_back.queue_redraw()
	pan_front.queue_redraw()
	pan_surface.queue_redraw()
	faucet_art.queue_redraw()

func _input(event: InputEvent) -> void :
	if event is InputEventKey and world.key_is(event,KEY_ESCAPE) and world.backdrop_context.get("host_handles_escape",false):return
	if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed and world.key_is(event,KEY_R) and world.controls_enabled and not world._knife_held and not is_instance_valid(world._held) and not world.has_active_utensil():
		recover_to_stove()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and faucet_dragging:
		_turn_faucet(event.position)
		var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		if not _faucet_drag_moved and faucet_art.hits_handle(point):
			faucet_amount = 0.0 if _faucet_drag_start_amount > 0.005 else FAUCET_TAP_OPENING
		faucet_dragging = false
		world.audio.play_effect("tap")
		# While filling, let the live turn-off cue stay visible.
		if not (world.backdrop_context.get("food_truck", false) and faucet_on and under_tap()):
			world.interaction.emit("notice", "水龙头已转开，把锅放在水流下接水。" if faucet_on else "水龙头已回转关闭。")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and faucet_dragging:
		_turn_faucet(event.position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and active:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_tipping = event.pressed
			get_viewport().set_input_as_handled()
			return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			set_angle(angle + deg_to_rad(15) * (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		if not event.pressed and active:
			move_pointer(p)
			release_pan()
			get_viewport().set_input_as_handled()
		elif event.pressed and world.controls_enabled and not is_instance_valid(world._held) and not world._knife_held and not world.has_active_utensil():
			if faucet_art.hits_handle(p):
				faucet_dragging = true
				_faucet_drag_start = p
				_faucet_drag_start_amount = faucet_amount
				_faucet_drag_moved = false
				get_viewport().set_input_as_handled()
			elif under_tap() and (Geometry2D.is_point_in_polygon(p, faucet_art.water_shape(1.0)) if world.backdrop_context.get("food_truck",false) else Rect2(80, 748, 270, 32).has_point(p)):
				draining = not draining
				world.interaction.emit("notice", "正在缓缓倒水；再点一下停止。" if draining else "停止倒水。")
				get_viewport().set_input_as_handled()
			elif can_grab(p):
				grab(p)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and active:
		move_pointer(world.get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and active and event.pressed:
		if world.key_is(event,KEY_ESCAPE):
			suspend()
			get_viewport().set_input_as_handled()
		elif world.key_is(event,KEY_Q):
			release_pan(false)
			get_viewport().set_input_as_handled()
		elif world.key_is(event,KEY_A) or world.key_is(event,KEY_D):
			set_angle(angle + deg_to_rad(15) * (1 if world.key_is(event,KEY_D) else -1))
			get_viewport().set_input_as_handled()

func _turn_faucet(viewport_point: Vector2) -> void:
	var local: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * viewport_point
	_faucet_drag_moved = _faucet_drag_moved or local.distance_to(_faucet_drag_start) > 7.0
	if _faucet_drag_moved:
		faucet_amount = clampf(_faucet_drag_start_amount + (local.y - _faucet_drag_start.y) / 62.0, 0.0, 1.0)

func transform_pan() -> Transform2D:
	var basis: = Transform2D(angle, ART_SCALE, 0, Vector2.ZERO)
	basis.origin = PIVOT + offset - basis * PIVOT
	return basis

func point(base_point: Vector2) -> Vector2:
	return transform_pan() * base_point

func local_point(p: Vector2) -> Vector2:
	return transform_pan().affine_inverse() * p

func contains(p: Vector2) -> bool:
	var point := local_point(p)
	const Interior := Rect2(696, 546, 231, 102)
	if Interior.has_point(point): return true
	# A second ingredient can rest on a slice inside the curved back lip,
	# above the rectangular floor sensor. Keep the outside corners clear.
	if point.y >= Interior.position.y or not world.backdrop_context.get("food_truck",false): return false
	const Mouth = preload("res://modules/restaurant/world/pan_geometry.gd")
	return ((point - Mouth.CENTER) / Mouth.RADIUS).length_squared() <= 1.0

# A point (cursor, tap) has no thickness. An ingredient can straddle the
# back rim and rest on a registered piece even when its centre is above it.
func contains_food(body: Node2D) -> bool:
	if contains(body.position): return true
	return world.backdrop_context.get("food_truck",false) and body is RigidBody2D and world._on_top_of_pan_food(body)

func can_grab(p: Vector2) -> bool:
	# Loose utensils are painted in front of the pan. Give their actual opaque
	# pixels priority, including when a released spatula rests on the handle.
	for tool in world.utensils:
		if tool.can_pick(p): return false
	var local: = local_point(p)
	if world.backdrop_context.get("food_truck",false) and not preload("res://modules/restaurant/world/pan_geometry.gd").painted_at(local):
		return false
	# The handle artwork is behind loose food. Its generous grab rectangle must
	# not intercept an opaque food pixel that the player can visibly pick up.
	if Rect2(925, 561, 173, 35).has_point(local): return world._food_at(p) == null
	# Stirring or picking up food along the rim must leave the truck pan on its support.
	if world.backdrop_context.get("food_truck",false):return false
	var geometry := preload("res://modules/restaurant/world/pan_geometry.gd")
	var rim: = (local - geometry.CENTER) / geometry.RADIUS
	return rim.length() > 0.86 and rim.length() < 1.12 and world._food_at(p) == null

func grab(p: Vector2) -> void:
	_resting_on_support = false
	if world.backdrop_context.get("food_truck",false):world.audio.play_effect("pan",.52)
	recovering = false
	placing = false
	active = true
	falling = false
	_tipping = false
	_pointer = p
	_hand_start = p
	_hand_moved = false
	_follow_center = rigid.position
	_carry_speed = rigid.linear_velocity.x
	_lift_speed = rigid.linear_velocity.y
	# The extra braking for loose pieces matters on the return journey too.
	# Plain water adds weight progressively, without a sudden lag at 5 ml.
	var truck: bool = world.backdrop_context.get("food_truck", false)
	var has_food := truck and not is_empty_for_cleaning()
	_loaded = has_food or (truck and water_ml > 5.0)
	_light_carry = 0.0 if has_food else 1.0 - smoothstep(0.0, 750.0, water_ml)
	_grab_point = local_point(p)
	grip.begin(rigid, world.to_global(p))
	world.held_changed.emit("平底锅")
	world.focus_changed.emit("平底锅", "提锅、轻颠 · 右键慢慢倾倒 · R 扶正回灶")

func move_pointer(p: Vector2) -> void:
	_pointer = p
	var truck: bool = world.backdrop_context.get("food_truck", false)
	if truck and not _hand_moved:
		if p.distance_to(_hand_start) <= 7.0 and not _tipping and absf(grip.target_angle - angle) < .02: return
		_hand_moved = true
	# The far end of the actual truck handle extends beyond the old x=1480 cap.
	var bounded := p.clamp(Vector2(80,180), Vector2(1590 if truck else 1480,755))
	# Bound the vessel centre as well as the cursor, including handle grabs.
	var arm: Vector2 = grip.local_anchor.rotated(grip.target_angle)
	var requested := bounded - arm
	var bottom := 730.0
	if world.backdrop_context.get("food_truck", false):
		var basin: Rect2 = faucet_art.BASIN_RECT
		if requested.x >= basin.position.x and requested.x <= basin.end.x:
			bottom = basin.end.y
	var center := requested.clamp(Vector2(175,205), Vector2(1280,bottom))
	grip.target = world.to_global(center + arm)

func move_to(destination: Variant) -> void:
	# Explicit placement API for initialisation/fixtures, never pointer motion.
	if _resting_on_support:
		_resting_on_support = false
		rigid.freeze = false
	var desired: Vector2 = destination if destination is Vector2 else Vector2(float(destination), 0)
	offset = desired.clamp(Vector2(-650,-520),Vector2(610,maxf(150,sink_offset().y)))
	rigid.position = PIVOT + offset
	rigid.linear_velocity=Vector2.ZERO
	rigid.angular_velocity=0.0
	rigid.rotation = angle
	rigid.reset_physics_interpolation()
	_sync_pose()

func _sync_pose() -> void:
	var pose := transform_pan()
	if pan_back.transform.is_equal_approx(pose): return
	pan_back.transform = pose
	pan_front.transform = pose
	pan_surface.transform = pose
	world._pan_area.transform = Transform2D(angle, ART_SCALE, 0, point(PIVOT))
	for wall in world._pan_walls: wall.transform = pose # inactive compatibility geometry
	world._stations["cook"] = pose * Rect2(677,535,265,125)
	world._update_landed_seasoning()

func set_angle(value: float) -> void:
	grip.target_angle = clampf(value, deg_to_rad(-125), deg_to_rad(125))

func release_pan(assist_placement := true) -> void:
	if not active: return
	active = false
	_tipping = false
	var arm: Vector2 = grip.local_anchor.rotated(grip.target_angle)
	var intended: Vector2 = world.to_local(grip.target) - arm
	# Retain a fast horizontal placement that reached the counter before the
	# heavy body did. A lifted/flicked/tilted release remains a free-body toss.
	var destination_y := PIVOT.y+support_height(intended.x)
	var across_surface := absf(intended.y-rigid.position.y)<30.0 and absf(intended.y-destination_y)<145.0
	placing = assist_placement and (absf(intended.y-destination_y)<45.0 or across_surface) and absf(grip.target_angle) < 0.20 and intended.distance_to(rigid.position) > 45.0
	if assist_placement and world.backdrop_context.get("food_truck", false) and absf(grip.target_angle) < .20 and _hand_moved:
		var sink := PIVOT + sink_offset()
		var stove := PIVOT + home_offset()
		var near_sink := absf(intended.x - sink.x) < 90.0 and absf(intended.y - sink.y) < 155.0
		var near_grate := absf(intended.x - stove.x) < 96.0 and absf(intended.y - stove.y) < 96.0
		if near_grate or near_sink:
			var seat := stove if near_grate else sink
			grip.target_angle = 0.0
			grip.target = world.to_global(seat + grip.local_anchor)
			placing = rigid.position.distance_to(seat) > 5.0 or rigid.linear_velocity.length() > 35.0
	_placing_time = 0.0
	if not placing:
		grip.release()
		if world.backdrop_context.get("food_truck",false):
			# Keep a deliberate toss, without carrying a fast hand flick off the worktop.
			rigid.linear_velocity=rigid.linear_velocity.limit_length(440.0)
			rigid.angular_velocity=clampf(rigid.angular_velocity,-2.0,2.0)
	falling = rigid.linear_velocity.length() > 8 or offset.y < support_height(rigid.position.x) - 8
	world.held_changed.emit("")

func _follow_hand(delta: float) -> void:
	if not world.backdrop_context.get("food_truck", false) or absf(grip.target_angle) > .20:
		_follow_center = rigid.position
		_carry_speed = rigid.linear_velocity.x
		grip.apply(rigid, delta)
		return
	# Carry the vessel by the point that was grabbed. Lift clear of a raised
	# grate / sink edge before crossing, then lower it onto real support.
	var arm: Vector2 = grip.local_anchor.rotated(grip.target_angle)
	var requested: Vector2 = grip.target
	var aim := world.to_local(requested) - arm
	var basin: Rect2 = faucet_art.BASIN_RECT
	var grate := PIVOT + home_offset()
	var in_sink := rigid.position.x > basin.position.x and rigid.position.x < basin.end.x
	var leaving_sink := in_sink and (aim.x < basin.position.x or aim.x > basin.end.x)
	var crossing_grate := absf(rigid.position.x - grate.x) > 85.0 and absf(aim.x - grate.x) < 150.0
	var moving_out := absf(rigid.position.x - grate.x) < 123.0 and absf(aim.x - grate.x) > 190.0
	if leaving_sink or crossing_grate or moving_out:
		var height := grate.y - 42.0 if crossing_grate or moving_out else PIVOT.y + HOME.y - 44.0
		aim.y = minf(aim.y, height)
		if leaving_sink and _loaded and _light_carry == 0.0:
			# The feet are 160 units from the centre. Move within the free
			# width of the basin as the wrist rises. The higher, distant grate
			# need not delay horizontal travel after clearing the counter.
			if rigid.position.y > PIVOT.y + HOME.y - 8.0:
				aim.x = clampf(aim.x, basin.position.x + 166.0, basin.end.x - 166.0)
		elif rigid.position.y > height + 26.0:
			aim.x = rigid.position.x
	elif aim.x >= basin.position.x and aim.x <= basin.end.x and absf(rigid.position.x - aim.x) > 65.0:
		aim.y = minf(aim.y, PIVOT.y + HOME.y - 42.0)
	# Follow normal hand motion directly. Spread a large jump across physics
	# ticks so a sparse stream of mouse events cannot hit the load like a bat.
	# Accelerate and brake the horizontal carry, allowing the actual floor
	# contacts to move the load. An intentional tilt still uses the free grip.
	var dx := aim.x - _follow_center.x
	# A level, lightly filled pan can track a sweep across the full counter.
	# Keep the same contact solver and the slower limits when food can roll.
	var accel := lerpf(LOADED_ACCEL, 8300.0, _light_carry)
	var top_speed := lerpf(1240.0, 1680.0, _light_carry)
	var brake := minf(top_speed, sqrt(1.85 * accel * absf(dx)))
	_carry_speed = move_toward(_carry_speed, signf(dx) * brake, accel * delta)
	_follow_center.x += _carry_speed * delta
	if _loaded and (_light_carry == 0.0 or placing or moving_out or leaving_sink or crossing_grate):
		# Limit both lift and braking for food even before the hand leaves the grate.
		var dy := aim.y - _follow_center.y
		var lift := lerpf(780.0, 4200.0, _light_carry)
		var wanted := signf(dy) * minf(lerpf(270.0, 750.0, _light_carry), sqrt(1.77 * lift * absf(dy)))
		_lift_speed = move_toward(_lift_speed, wanted, lift * delta)
		_follow_center.y += _lift_speed * delta
	else:
		_lift_speed = rigid.linear_velocity.y
		_follow_center.y = move_toward(_follow_center.y, aim.y, (340.0 if placing else 840.0) * delta)
	grip.target = world.to_global(_follow_center + arm)
	grip.apply(rigid, delta)
	grip.target = requested
	if absf(rigid.rotation) < .12 and rigid.linear_velocity.y > 0:
		# At the last step, limit descent against the nearest end of the bottom
		# edge. The physics solver handles contact, rotation and resting friction.
		var floor_y := PIVOT.y + support_height(rigid.position.x)
		var corners := absf(sin(rigid.rotation)) * 101.0
		var clearance := maxf(0.0, floor_y - rigid.position.y - corners)
		if clearance < 16.0 and delta > 0.0:
			var allowed := maxf(0.0, clearance * .48 / delta)
			rigid.linear_velocity.y = minf(rigid.linear_velocity.y, allowed)

func _physics_process(delta: float) -> void:
	if not world.simulation_running:
		if not rigid.freeze:
			_paused_velocity = rigid.linear_velocity
			_paused_spin = rigid.angular_velocity
			rigid.freeze = true
		return
	if _resting_on_support and world.flood_art.surface_y(rigid.position.x)<rigid.position.y+25.0:
		_resting_on_support = false
		rigid.freeze = false
	if rigid.freeze and not _resting_on_support:
		rigid.freeze = false
		rigid.linear_velocity = _paused_velocity
		rigid.angular_velocity = _paused_spin
	var total_mass := Tuning.number("pan","tare_kg") + (water_ml + rim_water_ml) / 1000.0
	if not is_equal_approx(rigid.mass,total_mass): rigid.mass = total_mass
	var moment := rigid.mass * Tuning.number("pan","inertia_per_kg")
	if not is_equal_approx(rigid.inertia,moment): rigid.inertia = moment
	if not active and not recovering and (rigid.position.x < 100 or rigid.position.x > 1470 or rigid.position.y > 920 or rigid.position.y < 50): recover_to_stove()
	if recovering:
		var upright := absf(angle_difference(rigid.rotation, 0.0)) < 0.18
		var home := PIVOT+home_offset()
		var clearance_y := home.y-80.0
		var waypoint := home
		if not _return_lifted:
			# Lift vertically out of the authored basin before crossing its rim.
			# A diagonal pull from a low sink drove the pan into the counter edge.
			waypoint = Vector2(rigid.position.x,clearance_y)
			if upright and rigid.position.y<clearance_y+8.0 and absf(rigid.linear_velocity.y)<35.0: _return_lifted = true
		elif absf(rigid.position.x-home.x)>20.0:
			waypoint.y = clearance_y
		grip.target = world.to_global(waypoint)
		grip.apply(rigid, delta)
		if upright and rigid.position.distance_to(PIVOT + home_offset()) < 5 and rigid.linear_velocity.length() < 12:
			recovering = false
			grip.release()
	if placing:
		_placing_time += delta
		_follow_hand(delta)
		var anchor: Vector2 = rigid.to_global(grip.local_anchor)
		if (anchor.distance_to(grip.target) < 7.0 and rigid.linear_velocity.length() < 12.0 and absf(rigid.angular_velocity) < .12) or _placing_time > (3.15 if _loaded else 2.2):
			placing = false
			grip.release()
	if active:
		if _tipping: set_angle(move_toward(grip.target_angle, deg_to_rad(110), delta * 0.85))
		_follow_hand(delta)
	offset = rigid.position - PIVOT
	angle = rigid.rotation
	var was_falling := falling
	falling = not active and (rigid.linear_velocity.length() > 12.0 or offset.y < support_height(rigid.position.x) - 8.0)
	# A level skillet bears on the grate or counter. Once its landing has
	# finished it can resist a passing hand, but still supports all its contents.
	if world.backdrop_context.get("food_truck",false) and not (_resting_on_support or active or placing or recovering or falling):
		if absf(angle)<.09 and absf(rigid.angular_velocity)<.12 and world.flood_art.surface_y(rigid.position.x)>=rigid.position.y+25.0:
			for other in rigid.get_colliding_bodies():
				if other.has_meta("pan_support"):
					_resting_on_support = true
					rigid.linear_velocity = Vector2.ZERO
					rigid.angular_velocity = 0.0
					rigid.freeze = true
					break
	if was_falling and not falling: world.audio.play_effect("pan", clampf(_last_velocity.length()/180.0,0.2,1.0))
	var acceleration := (rigid.linear_velocity - _last_velocity) / maxf(delta, 0.001)
	_last_velocity = rigid.linear_velocity
	var target_slosh := clampf(-acceleration.x / 980.0, -0.6, 0.6)
	slosh_velocity += (target_slosh - slosh) * 45.0 * delta - slosh_velocity * 8.0 * delta
	slosh += slosh_velocity * delta
	_sync_pose()
	advance_water(delta)
	_toss_sound_left = maxf(0.0, _toss_sound_left - delta)
	for food in world._foods.get_children():
		if _loaded and (placing or active) and absf(angle) < .12 and absf(grip.target_angle) < .12:
			_carry_contact(food)
		if not active and absf(angle)<.12 and food.get_meta("enrolled",false):
			_rest_on_curved_side(food)
		# A sound follows a real airborne relative velocity; it never launches food.
		if active and _toss_sound_left <= 0.0 and food.get_meta("enrolled", false) and food.linear_velocity.y - rigid.linear_velocity.y < -70.0 and food.get_contact_count() == 0:
			world.audio.play_effect("toss", clampf(absf(food.linear_velocity.y-rigid.linear_velocity.y)/280.0, 0.2, 0.8))
			_toss_sound_left = 0.4
		if food.get_meta("enrolled",false) and not contains_food(food) and absf(angle)>0.3: food.set_meta("poured",true)

func _carry_contact(food: RigidBody2D) -> void:
	if food.freeze or food == world._held or not food.get_meta("enrolled", false): return
	if not contains_food(food) or world.utensil_holds(food) or food.get("turning") == true: return
	if food.get_contact_count() == 0: return
	# The ingredient's material drag models resistance inside the vessel.
	# Godot applies it against the room, so a light mushroom used to slow
	# down even while at rest relative to the moving stack. Subtract only
	# the support's horizontal motion from that drag; keep relative slip.
	var floor_speed := rigid.linear_velocity.x
	var slip := floor_speed - food.linear_velocity.x
	var drag_correction := food.linear_damp * floor_speed
	# Model static friction before the floor starts sliding away. Pass only
	# the bounded horizontal acceleration through an existing contact. The
	# food remains a free body as soon as it loses support, lifts or tips.
	var drive := clampf(grip.last_force.x / rigid.mass, -LOADED_ACCEL, LOADED_ACCEL)
	var friction := clampf(drive + slip * 28.0, -LOADED_ACCEL * 1.2, LOADED_ACCEL * 1.2)
	food.apply_central_force(Vector2((drag_correction + friction) * food.mass, 0.0))

func _rest_on_curved_side(food: RigidBody2D) -> void:
	if food.freeze or food==world._held or food.get_meta("plated",false) or food.get_meta("container_location","") in ["spoon","spatula"] or food.get("turning") == true: return
	var local := local_point(food.position)
	var x := local.x-809.0
	var distance := absf(x)
	# A wet stir can wedge a small slice between the blade and a neighbour.
	# Dissipate the fast part of that impulse in the liquid, leaving the
	# stroke, gravity, dry flips, scooping and deliberate pan motion alone.
	if water_ml >= 80.0 and not transporting() and world.backdrop_context.get("food_truck",false) \
			and world.utensils.any(func(tool):return tool.active and tool.kind != "spoon") \
			and contains(food.position) and not world.utensil_holds(food):
		var relative := food.linear_velocity - rigid.linear_velocity
		relative.y = minf(relative.y,0.0)
		var surge := relative - relative.limit_length(120.0)
		food.apply_central_force(-surge * food.mass * 32.0)
	# The bowl bottom is flat to x=732/884. On its rising side gravity
	# rolls a resting slice back down and friction brakes an outward slide.
	if distance <= 77 or distance > 119 or local.y > 606: return
	var outward := Vector2.RIGHT.rotated(angle) * signf(x)
	var speed := (food.linear_velocity - rigid.linear_velocity).dot(outward)
	if local.y < 553:
		# Only damp the outward part of real side contact. A deliberately
		# lifted piece keeps all its vertical velocity and can clear the rim.
		if world.backdrop_context.get("food_truck", false) and speed > 0.0 and food.contact_monitor and food.get_colliding_bodies().has(rigid):
			food.apply_central_force(-outward * food.mass * minf(speed * 26.0, 2600.0))
		return
	var incline := smoothstep(77.0,111.0,distance)
	var down_slope := 650.0*incline + maxf(0.0,speed)*12.0*incline
	food.apply_central_force(-outward*food.mass*down_slope)

func advance_water(dt: float) -> void:
	outflow_ml_s = 0.0
	tap_aeration *= exp(-dt * 2.4)
	if faucet_on and under_tap():
		if is_empty_for_cleaning(): residue.waste_kg += residue.wipe(dt * 0.00018 * faucet_amount)
		var incoming := dt * Tuning.number("liquid","tap_ml_s") * faucet_amount
		water_input_ml += incoming
		water_heat = (water_heat * water_ml + 22.0 * incoming) / maxf(water_ml + incoming,0.000001)
		water_ml += incoming
		tap_surface_point = local_point(tap_impact())
		tap_aeration = move_toward(tap_aeration, faucet_amount, dt * 5.0)
	elif faucet_on:
		var incoming := dt * Tuning.number("liquid","tap_ml_s") * faucet_amount
		water_input_ml += incoming
		world.receive_faucet_runoff(incoming)
	var over_capacity: float = maxf(0.0, world.pan_contents_ml() - world.PAN_CAPACITY_ML)
	var displaced := minf(water_ml,over_capacity)
	var flow_tint: Color = medium.appearance(water_ml)
	if displaced>0.0: rim_tint = (rim_tint*rim_water_ml+flow_tint*displaced)/(rim_water_ml+displaced)
	medium.take_fraction(displaced / maxf(water_ml, 0.000001))
	water_ml -= displaced
	rim_water_ml += displaced
	# Tilt reduces the volume below the low rim continuously, not at one angle.
	var tilt := sin(clampf(absf(wrapf(angle, -PI, PI)) - 0.015, 0.0, PI * 0.5))
	var solid_ml: float = maxf(0.0, world.pan_contents_ml() - water_ml)
	var capacity: float = maxf(0.0, world.PAN_CAPACITY_ML * pow(maxf(0.0,1.0-tilt),1.35) - solid_ml)
	capacity *= 1.0 - minf(0.18, absf(slosh) * 0.12)
	var excess := maxf(0.0, water_ml - capacity)
	var flow := minf(water_ml, excess * (1.0 - exp(-dt * Tuning.number("liquid","rim_drain_rate"))))
	if draining:
		if above_sink(): flow = minf(water_ml, flow + 280.0 * dt)
		else: draining = false
	medium.take_fraction(flow / maxf(water_ml, 0.000001))
	water_ml -= flow
	var rim_out := rim_water_ml * (1.0-exp(-dt*Tuning.number("liquid","rim_drain_rate")))
	rim_water_ml -= rim_out
	if flow+rim_out>0.0: flow_tint = (flow_tint*flow+rim_tint*rim_out)/(flow+rim_out)
	flow += rim_out
	if flow > 0.0:
		outflow_ml_s = flow / dt
		overflow_water_ml += flow
		var side := -1.0 if angle < -0.02 else 1.0
		var rim: Vector2 = faucet_art.overflow_path(side)[1]
		runoff.emit_water(flow, rim, rigid.linear_velocity * 0.35 + Vector2(side * 22, 0),flow_tint)
	overflowing = outflow_ml_s > 0.01
	if water_ml < 0.001: draining = false

func _land() -> void:
	falling = false

func is_carrying(body: Node) -> bool:
	return (active or falling or placing) and is_instance_valid(body) and contains_food(body) and body.get_meta("enrolled",false)

func transporting() -> bool:
	return active or falling or placing

func suspend(cancel_placement := true) -> void:
	release_pan(false)
	# A released pan can finish its assisted placement once the pause ends.
	# Keep the return-to-stove controller intact even on explicit cancellation.
	if cancel_placement and placing:
		placing = false
		if not recovering: grip.release()
	faucet_dragging = false
	# Pause preserves water and velocities; no instantaneous landing/emptying.

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_instance_valid(world):
		suspend(false)
		faucet_on = false

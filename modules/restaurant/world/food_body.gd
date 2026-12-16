extends RigidBody2D

const Response = preload("res://modules/restaurant/domain/material_response.gd")
const Ingredient = preload("res://modules/restaurant/domain/ingredient_behavior.gd")
const Spring = preload("res://modules/restaurant/third_party/spring_damper/spring_damper.gd")
var board_velocity := Vector2.ZERO
var board_spin := 0.0
var board_height := 0.0
var board_vertical_speed := 0.0
var board_settling := false
var board_bounds := Rect2()
var response: Dictionary = {}
var compression := 0.0
var feedback_angle := 0.0
var impact_speed := 0.0
var _compression = Spring.new(0.0, 0.0, 23.0, 0.85)
var _slosh = Spring.new(0.0, 0.0, 12.0, 0.5)
var _previous_velocity := Vector2.ZERO
var _previous_position := Vector2.ZERO
var _sampled := false
var _impact_cooldown := 0.0
var _supports: Array[RID] = []
var _contacts: Array[RID] = []
var _base_art_scale := Vector2.ZERO
var _response_elapsed := 0.0
var turning := false
# The pan view has a second axis of rotation perpendicular to its surface.
# Keep it separate from the side collider, especially for stacked slices.
var pan_yaw := 0.0
var _takeoff_yaw := 0.0
var _twist := 0.0
var _flight := 0.0
var _flight_time := 0.0
var _turned := false
var _launch_pose := Transform2D.IDENTITY
var _roll_scale := 1.0
var _apex := 0.0
var _edge_ratio := 0.0
# The side-view solver cannot separate food in different rows of the pan.
# In that case only, use the free height axis of this same body for the toss.
var _lane_launch := 0.0

func _turn_thickness() -> float:
	# The material profile describes the cut, not the diameter of the
	# intact ingredient. A round potato rolls without becoming a thin disc.
	var key := str(get_meta("id", ""))
	var profile := Ingredient.for_id(key)
	var depth := float(profile.get("depth", .15))
	if get_meta("cut", false):
		var fraction := clampf(float(get_meta("source_fraction", .5)), .0, 1.0)
		return clampf(depth * (1.25 + sqrt(fraction)), .12, .52)
	if response.get("rolling",false) or key in ["carrot", "onion", "potato", "tomato", "zucchini"]:
		return .92
	if key == "mushroom": return .74
	return clampf(depth * 3.5, .16, .84)

func pan_rest_pose() -> Transform2D:
	# The cook can open the plate while a toss is in flight. Returning the
	# portion to the stove should not replay the drop from mid-air.
	return _launch_pose if turning else transform

func height_above_pan() -> float:
	if not turning: return 0.0
	if _lane_launch>0.0: return lane_height()
	return maxf(0.0, _launch_pose.origin.y-position.y)

func lane_height() -> float:
	if not turning or _lane_launch<=0.0: return 0.0
	return _lane_launch*_flight*maxf(0.0,1.0-_flight/_flight_time)

func holds_shape_for_turn() -> bool:
	if has_meta("liquid_state"): return false
	var state: Dictionary = get_meta("thermal", {})
	if state.is_empty(): return true
	# Match the loss of the solid face used by FoodFragment. At this
	# point a sweep still stirs the pulp, but there is no slice to toss.
	return preload("res://modules/restaurant/assets/ingredient_finish.gd").breakdown(state) < .90

func turn_over(world, speed: float, separate_lane := false) -> void:
	if turning or freeze or not world.pan.contains_food(self): return
	if not holds_shape_for_turn(): return
	_edge_ratio = _turn_thickness() if world.get_meta("closeup_live", false) else sqrt(.06)
	# Launch the actual piece. Its weight and damping affect the arc.
	var rise := clampf(248.0+speed*.16-mass*38.0,220.0,320.0)
	var cross_speed := clampf((world.pan.point(Vector2(810,580)).x-position.x)*.35,-32,32)
	var launch := Vector2(cross_speed,-rise)
	turning = true
	_takeoff_yaw = pan_yaw
	_twist = signf(cross_speed+.001)*clampf(.38-mass*.65,.16,.36)
	_turned = false
	_flight = 0.0
	_launch_pose = transform
	_apex = 0.0
	_flight_time = clampf(2.0*rise/(980.0+rise*linear_damp*.55),.31,.58)
	_lane_launch = rise if separate_lane else 0.0
	if separate_lane:
		# Same take-off speed, effective gravity and flight time. Never shove
		# the slice above us in the cross-section when it is across the pan.
		return
	sleeping = false
	apply_central_impulse((launch-linear_velocity)*mass)
	apply_torque_impulse(mass*410.0*signf(cross_speed+0.001))

func _roll(world, dt: float) -> float:
	if not turning: return 1.0
	_flight += dt
	_apex = maxf(_apex,height_above_pan())
	var progress := minf(_flight / _flight_time,1.0)
	if world._held == self or get_meta("plated",false) or get_meta("on_board",false):
		turning = false
		return 1.0
	# A blocked lift never rotates the food. The wrist turns through
	# the arc and the slice keeps that angle where it lands.
	if _apex>=5.0:
		pan_yaw = _takeoff_yaw + _twist*smoothstep(.08,.94,progress)
	if not _turned and progress >= .5:
		if _apex < 5.0:
			# A stack or a lid can block the actual toss.
			turning = false
			return 1.0
		_turned = true
		# The sweep already counted the full path on the way in.
		world.reactions.stir(self,0.0,true,true)
	if progress >= 1.0 or (_lane_launch==0.0 and _turned and linear_velocity.y >= -1 and get_colliding_bodies().has(world.pan.rigid)):
		turning = false
		if _lane_launch>0.0: impact(_lane_launch)
		return 1.0
	# Orthographic view of a rolling slice. Preserve the original thickness
	# and the collision shape even at the instant the other side is revealed.
	var edge_on := sin(PI*progress) * smoothstep(.0,5.0,_apex)
	return sqrt(1.0-(1.0-_edge_ratio*_edge_ratio)*edge_on*edge_on)

func settle_for_plate() -> void:
	# The plating view pauses physics, so the last roll pose can otherwise
	# become the permanent aspect ratio of the portion and its photograph.
	if not turning and _roll_scale == 1.0: return
	turning = false
	_roll_scale = 1.0
	var art := get_node_or_null("FoodArt") as Node2D
	if art and _base_art_scale != Vector2.ZERO:
		_apply_food_scale(art, get_meta("definition", {}))

func _apply_food_scale(art: Node2D, definition: Dictionary) -> void:
	var deform := Vector2.ONE
	if has_meta("thermal"): deform = preload("res://modules/restaurant/domain/food_thermal.gd").shape(get_meta("thermal"),definition)
	art.scale = _base_art_scale * deform * Vector2(1.0, _roll_scale)

func set_pickup_scale(value: Vector2) -> void:
	_base_art_scale = value
	_compression.pos = 0.0
	_compression.vel = 0.0
	compression = 0.0
	get_node("FoodArt").scale = value

func _ready() -> void:
	# Construction used auto-generated child names, while phase transitions
	# looked for CollisionShape2D. Name the actual collider before any cooking.
	for child in get_children():
		if child is CollisionShape2D:
			child.name = "CollisionShape2D"
			break
	refresh_response()

func refresh_response() -> void:
	response = Response.effective(self)
	if get_meta("dispensed", false): return # the finite liquid state owns these bodies
	if physics_material_override == null or not physics_material_override.resource_local_to_scene:
		physics_material_override = PhysicsMaterial.new()
		physics_material_override.resource_local_to_scene = true
	# Reassigning unchanged contact properties repeatedly wakes settled bodies.
	if not is_equal_approx(physics_material_override.friction,response.friction): physics_material_override.friction = response.friction
	if not is_equal_approx(physics_material_override.bounce,response.bounce): physics_material_override.bounce = response.bounce
	if not is_equal_approx(linear_damp,response.linear_damp): linear_damp = response.linear_damp
	if not is_equal_approx(angular_damp,response.angular_damp): angular_damp = response.angular_damp
	if get_meta("is_container", false):
		var contents_mass := Response.container_mass(get_meta("definition", {}), float(get_meta("remaining_ml", 0.0)))
		if not is_equal_approx(mass,contents_mass): mass = contents_mass
	_compression.freq = response.spring_frequency
	_compression.damp = response.spring_damping

func reset_motion_sample() -> void:
	_supports.clear()
	_sampled = false
	_previous_velocity = Vector2.ZERO
	_slosh.pos = 0.0
	_slosh.vel = 0.0
	feedback_angle = 0.0

func impact(speed: float, on_wood := false) -> void:
	# The board plane owns this landing. A solver contact deferred from
	# the frame before release must not play a second, unrelated impact.
	if board_settling and not on_wood: return
	if _impact_cooldown > 0.0 or speed < 18.0: return
	_impact_cooldown = 0.12
	impact_speed = speed
	# Contact response changes the pigment, while the drawn shape stays registered.
	var world = get_parent().get_parent() if get_parent() else null
	if not is_instance_valid(world) or world.get("_held") != self:
		_compression.vel += minf(speed / 160.0, 1.5) * float(response.get("compliance", 0.0)) * 22.0
	# A close view suppresses counter input, but physics and contact are live.
	if is_instance_valid(world) and world.get("audio") != null and (world.controls_enabled or world.get_meta("closeup_live",false) and world.simulation_running) \
			and world.get("_held") != self and not get_meta("batch_carried",false):
		world.audio.play_food_drop(self, on_wood)
		world.material_play.food_contact(self)

func begin_board_settle(bounds: Rect2, velocity: Vector2, spin: float, height := 5.0) -> void:
	freeze = true
	refresh_response()
	board_bounds = bounds
	board_velocity = velocity.limit_length(60.0)
	board_spin = clampf(spin, -3.0, 3.0)
	if bool(response.get("rolling",false)):
		board_spin = clampf(board_velocity.x / 27.0 + board_spin * 0.15, -2.2, 2.2)
	board_height = height
	board_vertical_speed = 0.0
	board_settling = true
	set_meta("on_board", true)

func stop_board_settle() -> void:
	board_settling = false
	board_height = 0.0
	var art := get_node_or_null("FoodArt") as Node2D
	if art: art.position = Vector2.ZERO

func advance_feedback(dt: float, velocity: Vector2, pressure: float) -> void:
	# Analytic MIT spring; simulation is on the fixed physics tick.
	_response_elapsed += dt
	if _response_elapsed >= 0.1:
		refresh_response()
		_response_elapsed = 0.0
	_impact_cooldown = maxf(0.0, _impact_cooldown - dt)
	var definition: Dictionary = get_meta("definition", {})
	var is_bottle := bool(get_meta("is_container", false))
	var target := 0.0
	if is_bottle and definition.get("dispense_mode", "") == "squeeze":
		var fill := clampf(float(get_meta("remaining_ml", 0.0)) / maxf(1.0, float(definition.get("container_ml", 240.0))), 0.0, 1.0)
		target = pressure * float(response.compliance) * lerpf(1.0, 0.65, fill)
	compression = clampf(float(_compression.update_spring_damper(target, dt)), 0.0, 0.26)
	if is_bottle:
		var viscosity := float(definition.get("viscosity", 0.3))
		_slosh.damp = lerpf(0.28, 1.25, viscosity)
		_slosh.freq = lerpf(13.0, 8.0, viscosity)
		var contents := maxf(0.0, mass - float(response.get("tare_kg", 0.05)))
		var acceleration := (velocity - _previous_velocity) / maxf(dt, 0.001)
		var slosh_target := clampf(-acceleration.x * 0.000022, -0.13, 0.13) * (contents / maxf(mass, 0.001))
		feedback_angle = clampf(float(_slosh.update_spring_damper(slosh_target, dt)), -0.13, 0.13)
	_previous_velocity = velocity
	var art := get_node_or_null("FoodArt") as Node2D
	if art:
		if "dangling" in art and definition.get("id", "") == "noodles":
			var world = get_parent().get_parent()
			var held: bool = is_instance_valid(world) and (world.get("_held") == self or (world.has_method("utensil_holds") and world.utensil_holds(self)))
			art.dangling = move_toward(art.dangling, 1.0 if held else 0.0, dt * 4.5)
			art.motion_time += dt
			art.queue_redraw()
		if _base_art_scale == Vector2.ZERO: _base_art_scale = art.scale
		if is_bottle:
			if not is_equal_approx(float(art.get("compression")), compression):
				art.set("compression", compression)
		else:
			_apply_food_scale(art, definition)

func _physics_process(delta: float) -> void:
	var world = get_parent().get_parent() if get_parent() else null
	if not is_instance_valid(world) or not world.get("simulation_running"):
		_sampled = false
		return
	var dt := minf(delta, 1.0 / 30.0)
	var held: bool = world.get("_held") == self
	var velocity := linear_velocity
	if held:
		velocity = ((global_position - _previous_position) / dt).limit_length(900.0) if _sampled else Vector2.ZERO
	_previous_position = global_position
	_sampled = true
	_roll_scale = _roll(world,dt)
	advance_feedback(dt, velocity, float(world.squeeze_pressure) if held and world._squeezing else 0.0)
	if not board_settling: return
	if not get_meta("on_board", false):
		stop_board_settle()
		return
	board_vertical_speed += 260.0 * dt # identical gravity for every mass
	board_height -= board_vertical_speed * dt
	if board_height <= 0.0:
		board_height = 0.0
		if board_vertical_speed > 20.0:
			impact(board_vertical_speed, true)
			board_vertical_speed = -board_vertical_speed * float(response.bounce)
		else: board_vertical_speed = 0.0
	position += board_velocity * dt
	var clamped := position.clamp(board_bounds.position, board_bounds.end)
	if clamped.x != position.x: board_velocity.x = 0.0
	if clamped.y != position.y: board_velocity.y = 0.0
	position = clamped
	rotation += board_spin * dt
	var grounded := board_height <= 0.0 and board_vertical_speed >= 0.0
	var rolling := bool(response.get("rolling",false))
	board_velocity = board_velocity.move_toward(Vector2.ZERO, (float(response.friction) * (48.0 if rolling else 180.0) if grounded else 2.0) * dt)
	if grounded and rolling:
		board_spin = board_velocity.x / 27.0
	else:
		board_spin = move_toward(board_spin, 0.0, (float(response.angular_damp) if grounded else 0.25) * dt)
	var art := get_node_or_null("FoodArt") as Node2D
	if art: art.position = Vector2(0, -board_height)
	if grounded and board_velocity.length() < 0.1 and absf(board_spin) < 0.01: stop_board_settle()

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var speed := 0.0
	# Gravity can leave a stationary root reporting 18.8 px/s against
	# the skillet each step. Only a newly touched surface can be struck.
	# Two contact points on one surface still make a single landing.
	_contacts.clear()
	for i in state.get_contact_count():
		var other := state.get_contact_collider(i)
		if not _contacts.has(other): _contacts.append(other)
		if _supports.has(other): continue
		var relative := state.get_contact_local_velocity_at_position(i) - state.get_contact_collider_velocity_at_position(i)
		speed = maxf(speed, absf(relative.dot(state.get_contact_local_normal(i))))
	var previous := _supports
	_supports = _contacts
	_contacts = previous
	if speed > 18.0: impact.call_deferred(speed)
	state.linear_velocity = state.linear_velocity.limit_length(1100.0)
	state.angular_velocity = clampf(state.angular_velocity, -8.0, 8.0)

extends RefCounted
## The painted pan is viewed from above its rim. One solid can slide over
## the blade in that depth plane. The pan, plate and other foods stay solid.
const EDGE := Vector2(-15, 9)
const MIN_LIFT := 12.0
const FLICK_TRAVEL := 28.0
const FLICK_WINDOW := .145
var food: RigidBody2D
var carrying := false
var _under := false
var _deepest := 0.0
var _hand_start := Vector2.ZERO
var _hold_offset := Vector2.ZERO
var _rise_time := 0.0
var _last_hand := Vector2.ZERO
var _still_time := 0.0
var _passing: Array[RigidBody2D] = []

func supports(body: RigidBody2D) -> bool:
	return carrying and is_instance_valid(food) and food == body

func beneath(body: RigidBody2D) -> bool:
	return _under and is_instance_valid(food) and body == food

func release(tool, unload := false) -> void:
	if is_instance_valid(food):
		if carrying:
			var w = tool.world
			food.set_meta("container_location", "pan" if w.pan.contains(food.position) else "worktop")
			if unload and not w.pan.contains(food.position) and absf(food.position.x-w.plate.center.x)<122:
				# A plate receives the falling piece on contact, not on mouse-up.
				food.set_meta("blade_drop", w._time + .85)
	food = null
	_under = false
	carrying = false
	_rise_time = 0.0

func clear(tool) -> void:
	release(tool)
	for body in _passing:
		if is_instance_valid(body): tool.rigid.remove_collision_exception_with(body)
	_passing.clear()

func _restore_contacts(tool) -> void:
	for index in range(_passing.size()-1, -1, -1):
		var body := _passing[index]
		if is_instance_valid(body):
			if body == food or body.get("turning") == true: continue
			# Re-enable the collider only once the two shapes have cleared.
			var collider := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
			var overlap := false
			if collider and not body.is_queued_for_deletion():
				for shape in tool.rigid.get_children():
					if shape is CollisionShape2D and shape.shape.collide(shape.global_transform,collider.shape,collider.global_transform):
						overlap = true
						break
			if overlap: continue
			tool.rigid.remove_collision_exception_with(body)
		_passing.remove_at(index)

func _eligible(w, body: RigidBody2D) -> bool:
	if body.is_queued_for_deletion() or body.freeze or body == w._held: return false
	if body.get_meta("is_container",false) or body.get_meta("plated",false) or body.get_meta("overflow",false): return false
	if body.has_meta("liquid_state") or body.get_meta("dispensed",false) or not body.has_method("turn_over") or body.turning: return false
	var state: Dictionary = body.get_meta("thermal",{})
	if str(body.get_meta("id","")) == "egg" and not state.get("egg_opened",false): return false
	return float(state.get("liquid_kg",0.0)) < body.mass*.65

func _slide_under(tool, head: Vector2, aim: Vector2) -> void:
	var w = tool.world
	if w.pan.water_ml >= 80.0 or not w.pan.contains(aim): return
	var best := INF
	for body in w._foods.get_children():
		if not body is RigidBody2D or not _eligible(w,body) or not body.get_meta("enrolled",false): continue
		if not w.pan.contains(body.position): continue
		var offset: Vector2 = head - body.position
		var target: Vector2 = aim - body.position
		# Only the working face can slide under a piece, never the long shaft.
		if absf(offset.x)>55.0 or offset.y < -52.0 or offset.y > 35.0: continue
		if absf(target.x)>49.0 or target.y < -6.0 or target.y > 48.0: continue
		var score := offset.length_squared()+target.length_squared()
		if score < best:
			best = score
			food = body
	if is_instance_valid(food) and not _passing.has(food):
		tool.rigid.add_collision_exception_with(food)
		_passing.append(food)

func step(tool, dt: float) -> void:
	var w = tool.world
	if not tool.active or not w.controls_enabled or w.lid.covered or w.pan.active:
		_restore_contacts(tool)
		release(tool)
		return
	var head: Vector2 = w.to_local(tool.rigid.to_global(EDGE))
	var hand: Vector2 = w.to_local(tool.grip.target)
	var hand_delta := hand - _last_hand
	_last_hand = hand
	var aim: Vector2 = hand + (EDGE-tool.grip.local_anchor).rotated(tool.grip.target_angle)
	# The wet spatula cannot scoop solids. Once the actual edge AND the
	# requested edge clear the rear rim, its return stroke passes above the
	# ingredients. A flat collision here used to rake tall slices out of the pan.
	if not carrying and w.backdrop_context.get("food_truck",false) and w.pan.water_ml>=80.0:
		const Mouth = preload("res://modules/restaurant/world/pan_geometry.gd")
		var lip := Mouth.CENTER.y - Mouth.RADIUS.y
		var local: Vector2 = w.pan.local_point(head)
		if local.y < lip and w.pan.local_point(aim).y < lip and absf(local.x-Mouth.CENTER.x) < Mouth.RADIUS.x + 55:
			for body in w._foods.get_children():
				if body.get_meta("enrolled",false) and _eligible(w,body) and not _passing.has(body):
					tool.rigid.add_collision_exception_with(body)
					_passing.append(body)
			return
	_restore_contacts(tool)
	if not is_instance_valid(food):
		release(tool)
		_slide_under(tool,head,aim)
	if not is_instance_valid(food): return
	if not _eligible(w,food) or (not carrying and tool.cup_mouth().has_point(hand)):
		release(tool)
		return
	var offset := head - food.position
	if carrying:
		if absf(angle_difference(tool.rotation,tool.cooking_angle())) > .78 or offset.length()>65.0:
			release(tool,true)
			return
		# A slow lift balances the same live rigid body on the blade. A sharp
		# sideways pull outruns the finite force or a wrist tilt drops it.
		var error := head + _hold_offset - food.position
		var follow: Vector2 = tool.rigid.linear_velocity.limit_length(780.0)
		var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * food.gravity_scale
		var force := (error*900.0+(follow-food.linear_velocity)*45.0+Vector2.UP*gravity).limit_length(8100.0)
		food.apply_central_force(force*food.mass)
		return
	if absf(offset.x)>58 or offset.y < -54 or offset.y > 43 or not w.pan.contains(food.position):
		release(tool)
		return
	if not _under:
		if offset.y < -5.0 or absf(offset.x)>46.0: return
		_under = true
		_deepest = head.y
		_hand_start = hand
		_hold_offset = Vector2(clampf(-offset.x,-23,23),clampf(-offset.y,-21,-8))
	if head.y > _deepest: _deepest = head.y
	_still_time = _still_time+dt if absf(hand_delta.y)<.05 else 0.0
	if hand.y >= _hand_start.y or absf(hand.x-_hand_start.x)>68.0 or (_still_time>.10 and _hand_start.y-hand.y<MIN_LIFT):
		_hand_start = hand
		_rise_time = 0.0
	var lift := _deepest - head.y
	var stroke := _hand_start - hand
	if stroke.y > 3.0: _rise_time += dt
	if lift < MIN_LIFT or stroke.y < MIN_LIFT or stroke.y < absf(stroke.x)*.55: return
	if stroke.y >= FLICK_TRAVEL and _rise_time <= FLICK_WINDOW:
		food.set_meta("stir_until", w._time + .8)
		food.turn_over(w,clampf(stroke.y/maxf(_rise_time,dt),130,550))
		tool.stir_feedback = 1.0
		w.audio.play_effect("toss",.42)
		release(tool)
	elif _rise_time > FLICK_WINDOW:
		w.leave_pan_residue(food)
		carrying = true
		food.set_meta("container_location","spatula")
		food.sleeping = false

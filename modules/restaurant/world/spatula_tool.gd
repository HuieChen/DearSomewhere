extends Node2D
const Tuning=preload("res://modules/restaurant/domain/physical_tuning.gd")

const SauceState = preload("res://modules/restaurant/domain/sauce_state.gd")
const HOME: = Vector2(600, 493)
const PAN: = Rect2(704, 550, 222, 100)
var world: Node2D
var active: = false
var click_carry := false
var releasing := false
var _release_elapsed := 0.0
var docked := true
var storing := false
var _store_elapsed := 0.0
var _store_clearance := 12.0
var _store_origin := Vector2.ZERO
var _store_angle := 0.0
const CUP_MOUTH := Rect2(543, 480, 105, 151)
var kind: = "black"
var title: = "锅铲"
var home: = Vector2(458, 615)
var home_angle := 0.0
var _offset: = Vector2.ZERO
var _last_head: = Vector2.ZERO
var _contacts: Dictionary = {}
var _blade_face: CollisionShape2D
var _face_contacts: Dictionary = {}
var blade = preload("res://modules/restaurant/world/blade_lift.gd").new()
var _clock := 0.0
var _bowl_body: RigidBody2D
var _bowl_shapes: Array[CollisionShape2D] = []
var _rim_visual: Node2D
var rigid: RigidBody2D
var grip = preload("res://modules/restaurant/world/physical_grip.gd").new()
var _bowl_captured: Dictionary = {}
var _spoon_velocity: = Vector2.ZERO
var _residue: = {"volume_ml": 0.0, "composition_ml": {}, "mixedness": 0.0, "layered": false, "colour_model": "weighted_srgb_visual_approximation"}
const TruckArt = preload("res://modules/restaurant/assets/truck_art.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const FACE_PATH := TruckArt.DIRECTORY + "spatula.webp"
const TURNER_SHOULDER := .338
const TURNER_NECK_BLEND := .075
const TURNER_NECK_START := TURNER_SHOULDER-TURNER_NECK_BLEND
const TURNER_NECK_END := TURNER_SHOULDER+TURNER_NECK_BLEND
const NECK_ANGLE := .72
# Roll about the shaft and pitch along it are separate wrist motions.
const STIR_ROLL := -.92
const STIR_PITCH := .24
const SCOOP_ROLL := -.29
const SCOOP_PITCH := -.26
const LIFT_ROLL := -.14
const LIFT_PITCH := -.43
const COUNTER_ELEVATION := .65
static var _metal_pick: Image
var _pick_image: Image
var stir_feedback := 0.0
var _metal_pitch := STIR_PITCH
var _metal_roll := STIR_ROLL
func cup_mouth()->Rect2:
	return Rect2(57,546,126,158) if world.backdrop_context.get("food_truck",false) else CUP_MOUTH

func cooking_angle() -> float:
	return -0.24 if kind == "spoon" else -0.52

func art_rect() -> Rect2:
	if kind=="black":
		var art:=preload("res://modules/restaurant/assets/truck_art.gd").texture("spatula")
		var extent:=art.get_size()*(53.0/art.get_height())
		return Rect2(Vector2(-48,-26.5),extent)
	return Rect2(-42,-20,134,40)

func can_pick(point: Vector2) -> bool:
	if storing: return false
	var local := to_local(world.to_global(point))
	var artwork := art_rect()
	var exposed := Rect2(-44,-22,69,44) if docked else artwork
	if not exposed.has_point(local) or not artwork.has_point(local): return false
	if _pick_image == null:
		if kind == "black" and world.backdrop_context.get("food_truck", false):
			_pick_image = _metal_pick_pixels()
		else:
			_pick_image = preload("res://modules/restaurant/assets/sprite_library.gd").gear({"black": 3, "wooden": 4, "spoon": 5}[kind]).get_image()
			if _pick_image.is_compressed(): _pick_image.decompress()
	# Small slots in the spatula head are not separate interaction targets.
	# A four-pixel tolerance bridges them without selecting the hidden handle
	# or the empty rectangular corners of the artwork.
	for offset in [Vector2.ZERO, Vector2(4,0), Vector2(-4,0), Vector2(0,4), Vector2(0,-4)]:
		var sample: Vector2 = local + offset
		if not exposed.has_point(sample) or not artwork.has_point(sample): continue
		var uv := (sample - artwork.position) / artwork.size
		if _pick_image.get_pixel(clampi(int(uv.x * _pick_image.get_width()), 0, _pick_image.get_width()-1), clampi(int(uv.y * _pick_image.get_height()), 0, _pick_image.get_height()-1)).a > 0.12: return true
	return false

func _ready() -> void :
	position = home
	rotation = home_angle
	z_index = 1 if world.backdrop_script != null else 42
	rigid = RigidBody2D.new()
	rigid.mass = Tuning.number("spoon" if kind == "spoon" else "spatula","mass_kg")
	grip.max_force = minf(grip.max_force,rigid.mass*Tuning.number("grab","utensil_acceleration_limit"))
	rigid.center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	rigid.center_of_mass = Vector2(-25,2) if kind == "spoon" else Vector2(-15,9)
	rigid.inertia = rigid.mass * (520.0 if kind == "spoon" else 285.0)
	rigid.name = "Physical_" + kind
	rigid.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	rigid.contact_monitor = true
	rigid.max_contacts_reported = 12
	rigid.linear_damp = 1.0
	rigid.angular_damp = 2.0
	rigid.physics_material_override = PhysicsMaterial.new()
	rigid.physics_material_override.friction = 0.72
	rigid.physics_material_override.bounce = 0.04
	rigid.collision_layer = 0
	rigid.collision_mask = 0
	rigid.freeze = true
	world.add_child(rigid)
	rigid.position = position
	rigid.rotation = rotation
	if kind == "spoon": _build_spoon_bowl()
	else:
		var face := CollisionShape2D.new()
		face.shape = RectangleShape2D.new()
		face.shape.size = Vector2(58, 7)
		face.position = Vector2(-15, 9)
		rigid.add_child(face)
		_blade_face = face
		rigid.body_shape_entered.connect(_face_entered)
		rigid.body_shape_exited.connect(_face_exited)
	var handle := CollisionShape2D.new()
	handle.shape = RectangleShape2D.new()
	handle.shape.size = Vector2(82, 6)
	handle.position = Vector2(49, 0)
	if kind == "black" and world.backdrop_script != null:
		var art := art_rect()
		# The narrow shaft begins just beyond the slots in the artist's 270 px spatula.
		handle.shape.size = Vector2(art.size.x * .65, art.size.y * .14)
		handle.position = art.position + art.size * Vector2(.665,.50)
	rigid.add_child(handle)
	if world.backdrop_context.get("food_truck",false):
		# Held tools pass above the ones lying on the counter. The blade and
		# spoon bowl keep their normal contacts with food, pan and work surface.
		for other in world.utensils:
			rigid.add_collision_exception_with(other.rigid)
		if kind == "black":
			if _metal_pick == null: Bitmap.prepare_image(FACE_PATH, false)
			RenderingServer.frame_post_draw.connect(_prepare_metal_art, CONNECT_ONE_SHOT)
	queue_redraw()

static func _metal_pick_pixels() -> Image:
	# Top-level alpha is exactly the painted face. Keep a CPU copy for hit tests
	# so the first press never has to read the displayed texture back from the GPU.
	if _metal_pick == null: _metal_pick = Bitmap.take_image(FACE_PATH, false)
	return _metal_pick

func _prepare_metal_art() -> void:
	_pick_image = _metal_pick_pixels()

func _build_spoon_bowl() -> void :


	_bowl_body = rigid
	_bowl_body.name = "SpoonBowlPhysics"
	_bowl_body.collision_layer = 0
	_bowl_body.collision_mask = 16 | 32
	for points in [[Vector2(-45, -12), Vector2(-39, 11)], [Vector2(-39, 11), Vector2(-12, 11)], [Vector2(-12, 11), Vector2(-5, -12)]]:
		var shape: = CollisionShape2D.new()
		var segment := RectangleShape2D.new()
		segment.size = Vector2(points[0].distance_to(points[1])+2,3)
		shape.position = (points[0]+points[1])*0.5
		shape.rotation = (points[1]-points[0]).angle()
		shape.shape = segment
		shape.disabled = true
		_bowl_body.add_child(shape)
		_bowl_shapes.append(shape)
	_rim_visual = preload("res://modules/restaurant/world/spoon_rim.gd").new()
	_rim_visual.name = "SpoonFrontRim"
	_rim_visual.tool = self
	_rim_visual.visible = false
	add_child(_rim_visual)

func _set_bowl_enabled(value: bool) -> void :
	if is_instance_valid(_bowl_body): _bowl_body.collision_mask = 1 | 16 | 64 | 512 if value else 0
	for shape in _bowl_shapes: shape.set_deferred("disabled", not value)
	if is_instance_valid(_rim_visual): _rim_visual.visible = value

func _draw() -> void :
	paint(self)

static func _turner_basis(heading: float, pitch: float, roll: float) -> Basis:
	# Local X runs along the blade. The handle joins it at a fixed angle.
	return Basis(Vector3.BACK,heading)*Basis(Vector3.UP,-pitch)*Basis(Vector3.RIGHT,roll)

static func _project_turner(axis: Vector3, elevation: float) -> Vector2:
	return Vector2(axis.x,axis.y*sqrt(1.0-elevation*elevation)-axis.z*elevation)

static func turner_projection(heading: float, pitch: float, roll: float, elevation: float, scale_factor: float) -> Transform2D:
	var orientation := _turner_basis(heading,pitch,roll)
	var length_axis := _project_turner(orientation.x,elevation)
	var width_axis := _project_turner(orientation.y,elevation)
	var correction := heading-length_axis.angle()
	return Transform2D(length_axis.rotated(correction)*scale_factor,
		width_axis.rotated(correction)*scale_factor,Vector2.ZERO)

static func _handle_axis(orientation: Basis) -> Vector3:
	return orientation.x*cos(NECK_ANGLE)+orientation.z*sin(NECK_ANGLE)

static func overhead_handle_offset(pitch: float, roll: float) -> float:
	var shaft := _handle_axis(_turner_basis(0.0,pitch,roll))
	return Vector2(shaft.x,shaft.y).angle()

static func turner_handle_pose(face: Transform2D, neck: float, heading: float,
		pitch: float, roll: float, elevation: float, scale_factor: float) -> Transform2D:
	var orientation := _turner_basis(heading,pitch,roll)
	var correction := heading-_project_turner(orientation.x,elevation).angle()
	var shaft := _project_turner(_handle_axis(orientation),elevation).rotated(correction)*scale_factor
	var join := Vector2(neck,0)
	return Transform2D(shaft,face.y,face*join-shaft*neck)

static func metal_point(at: Vector2, neck: float, heading: float,
		pitch: float, roll: float, elevation: float, scale_factor: float) -> Vector2:
	var face := turner_projection(heading,pitch,roll,elevation,scale_factor)
	if at.x <= neck: return face*at
	return turner_handle_pose(face,neck,heading,pitch,roll,elevation,scale_factor)*at

static func neck_center(blade: Transform2D, handle: Transform2D, x: float, neck: float, half_width: float) -> Vector2:
	var start := neck-half_width
	var end := neck+half_width
	if x <= start: return blade*Vector2(x,0)
	if x >= end: return handle*Vector2(x,0)
	# Bend the metal once at the neck. The curve leaves both surfaces
	# along their original tangents and keeps the painted seam closed.
	var t := inverse_lerp(start,end,x)
	var at_neck := blade*Vector2(neck,0)
	var from_blade := (blade*Vector2(start,0)).lerp(at_neck,t)
	var to_handle := at_neck.lerp(handle*Vector2(end,0),t)
	return from_blade.lerp(to_handle,t)

static func paint_metal(target: CanvasItem, face: Texture2D, rect: Rect2, anchor: Vector2,
		heading: float, pitch: float, roll: float, elevation: float, scale_factor: float,
		shadow: Vector2 = Vector2.ZERO, section: Vector2 = Vector2(0,1)) -> void:
	if face == null: return
	target.draw_set_transform(Vector2.ZERO)
	var blade_pose := turner_projection(heading,pitch,roll,elevation,scale_factor)
	blade_pose.origin = anchor
	var neck := rect.position.x+rect.size.x*TURNER_SHOULDER
	var handle_pose := turner_handle_pose(blade_pose,neck,heading,pitch,roll,elevation,scale_factor)
	var orientation := _turner_basis(heading,pitch,roll)
	var shaft := _handle_axis(orientation)
	var correction := heading-_project_turner(orientation.x,elevation).angle()
	var depth := scale_factor*rect.size.y
	var blade_side := _project_turner(-orientation.z,elevation).rotated(correction)*depth*.072
	var handle_side := _project_turner(-shaft.cross(orientation.y),elevation).rotated(correction)*depth*.128
	var light := lerpf(1.02,.89,smoothstep(.22,1.0,absf(roll)))
	# Use the same vertices for the face, neck and grip. Food can cover the
	# tip without cutting the neck out of the visible silhouette.
	var stops := PackedFloat32Array([section.x])
	for column in 5:
		var u := lerpf(TURNER_NECK_START,TURNER_NECK_END,column/4.0)
		if u > section.x+.00001 and u < section.y-.00001: stops.append(u)
	stops.append(section.y)
	var centers := PackedVector2Array()
	var sides := PackedVector2Array()
	var shadow_offsets := PackedVector2Array()
	var cast := Vector2(.18,.12)*scale_factor
	for u in stops:
		var x := rect.position.x+rect.size.x*u
		var t := smoothstep(TURNER_NECK_START,TURNER_NECK_END,u)
		centers.append(neck_center(blade_pose,handle_pose,x,neck,rect.size.x*TURNER_NECK_BLEND))
		sides.append(blade_side.lerp(handle_side,t))
		shadow_offsets.append(shadow+cast*(x-neck)*lerpf(orientation.x.z,shaft.z,t))
	var top := blade_pose.y*rect.position.y
	var bottom := blade_pose.y*rect.end.y
	if shadow != Vector2.ZERO:
		var shade := Color(.13,.09,.06,.23)
		var slope := cast*orientation.y.z
		_draw_turner_ribbon(target,face,stops,centers,shadow_offsets,1.0,top+slope*rect.position.y,bottom+slope*rect.end.y,shade)
	for wall in range(6,0,-1):
		var shade := .73 if wall<=3 else .58
		_draw_turner_ribbon(target,face,stops,centers,sides,wall/6.0,top,bottom,Color(shade,shade*.92,shade*.82))
	_draw_turner_ribbon(target,face,stops,centers,sides,0.0,top,bottom,Color(light,light,light))

static func _draw_turner_ribbon(target: CanvasItem, face: Texture2D, stops: PackedFloat32Array,
		centers: PackedVector2Array, offsets: PackedVector2Array, depth: float,
		top: Vector2, bottom: Vector2, tint: Color) -> void:
	var colors := PackedColorArray([tint])
	for column in stops.size()-1:
		var left := centers[column]+offsets[column]*depth
		var right := centers[column+1]+offsets[column+1]*depth
		if absf((right-left).cross(bottom-top)) < .01: continue
		var points := PackedVector2Array([left+top,right+top,right+bottom,left+bottom])
		var uvs := PackedVector2Array([Vector2(stops[column],0),Vector2(stops[column+1],0),
			Vector2(stops[column+1],1),Vector2(stops[column],1)])
		target.draw_polygon(points,colors,uvs,face)

func paint(target: Node2D) -> void :
	var tex: = preload("res://modules/restaurant/assets/sprite_library.gd").gear({"black": 3, "wooden": 4, "spoon": 5}[kind])
	var bounds:=art_rect()
	if kind=="black" and world.backdrop_context.get("food_truck",false) and (active or releasing):
		# Keep the metal's working face on the collision face. Foreshorten
		# the raised handle without pitching its rigid collider through food.
		var edge: Vector2 = blade.EDGE
		var yaw := _working_yaw()
		var pitch := _metal_pitch
		var projection := turner_projection(yaw,pitch,_metal_roll,COUNTER_ELEVATION,1.0)
		var anchor := edge-projection*edge
		paint_metal(target,TruckArt.texture("spatula"),bounds,anchor,yaw,pitch,_metal_roll,COUNTER_ELEVATION,1.0)
		return
	if tex:target.draw_texture_rect(tex,bounds,false)
	if kind == "spoon" and float(_residue.get("volume_ml", 0.0)) > 0.01:
		target.draw_circle(Vector2(-25, 4), clampf(3.0 + sqrt(float(_residue.volume_ml)) * 1.6, 3.0, 10.0), Color("a75d3d").lerp(Color("d0965a"), float(_residue.get("mixedness", 0.0)) * 0.4))

func _working_yaw() -> float:
	return lerpf(.20,.09,1.0-smoothstep(LIFT_PITCH,STIR_PITCH,_metal_pitch))

func _input(event: InputEvent) -> void :
	if event is InputEventKey and world.key_is(event,KEY_ESCAPE) and world.backdrop_context.get("host_handles_escape",false):return
	if event is InputEventMouseButton and active and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		grip.target_angle = clampf(grip.target_angle + deg_to_rad(10) * (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), -2.45, 2.45)
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and active and click_carry:
			click_carry=false
			get_viewport().set_input_as_handled()
		elif not event.pressed and active:
			var destination: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
			grip.target = world.to_global(destination.clamp(Vector2(80,140), Vector2(1530,785)))
			release_tool(true)
			get_viewport().set_input_as_handled()
		elif event.pressed and world.controls_enabled and not world._knife_held and not world.pan.active and (not world.has_active_utensil() or releasing) and not is_instance_valid(world._held):
			var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
			# Hidden handles overlap inside the cup. Only the exposed end is
			# selectable at rest, otherwise the last tool steals its neighbour.
			if can_pick(point):
				take(point)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and active:
		if not world.controls_enabled or (not click_carry and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT)):
			release_tool()
		else:
			var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
			grip.target = world.to_global(point.clamp(Vector2(80,140),Vector2(1530,785)))
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and active:
		if event.pressed and (world.key_is(event,KEY_Q) or world.key_is(event,KEY_ESCAPE)): release_tool()

		if world.key_is(event,KEY_Q) or world.key_is(event,KEY_E) or world.key_is(event,KEY_G): get_viewport().set_input_as_handled()

func take(point:Vector2, follow_pointer:bool=false) -> void:
	click_carry=follow_pointer
	var resuming := releasing
	if docked and not resuming and world.audio.truck_mix:
		world.audio.play_effect("stir_metal" if kind == "black" else "stir_wood", .23)
	active = true
	releasing = false
	_release_elapsed = 0.0
	docked = false
	z_index = 42


	grip.begin(rigid, world.to_global(point))
	# Keep the pose at the grab point. Picking up must not command a
	# sudden half-turn; the wheel turns the player's wrist explicitly.
	if not resuming:
		grip.target_angle = cooking_angle()
		_metal_pitch = STIR_PITCH
		_metal_roll = STIR_ROLL
	_offset = -grip.local_anchor
	rigid.collision_layer = 1 | 512
	rigid.collision_mask = 1 | 16 | 64 | 512
	_last_head = position
	_contacts.clear()
	world.held_changed.emit(title)
	world.focus_changed.emit(title, "轻移承托食物；滚轮倾勺。用完放回筒口。" if kind == "spoon" else "拖动翻拌，松手放下。用完放回筒口。")
	_set_bowl_enabled(true)
	queue_redraw()

func release_tool(finish_motion := false) -> void :
	if not active and not releasing: return
	blade.release(self, finish_motion and world.controls_enabled)
	active = false
	if finish_motion and world.controls_enabled and cup_mouth().has_point(world.to_local(grip.target)):
		_finish_release(true)
		return
	if finish_motion and world.controls_enabled and rigid.to_global(grip.local_anchor).distance_to(grip.target) > 14.0:
		releasing = true
		_release_elapsed = 0.0
		return
	_finish_release()

func _finish_release(at_cup := false) -> void:
	releasing = false
	grip.release()
	rigid.linear_velocity = rigid.linear_velocity.limit_length(180.0)
	rigid.angular_velocity = clampf(rigid.angular_velocity, -2.0, 2.0)
	# A deliberate release over the opening starts the handoff even if the
	# metal head is lagging at the pan. A cancelled drag must be near the cup.
	if at_cup or (cup_mouth().has_point(world.to_local(grip.target)) and cup_mouth().grow(50).has_point(rigid.position)):
		_begin_storing()
	else:
		rigid.freeze = not world.controls_enabled
		rigid.collision_layer = 1 | 512
		rigid.collision_mask = 1 | 16 | 64 | 512
	for carried in _bowl_captured.values():
		if is_instance_valid(carried): carried.set_meta("container_location", "pan" if world.pan.contains(carried.position) else "worktop")
	_bowl_captured.clear()
	_spoon_velocity = Vector2.ZERO
	_contacts.clear()
	world.held_changed.emit("")
	world.focus_changed.emit(title, "慢慢放回筒里。" if storing else "放在这里了。")
	queue_redraw()

func _begin_storing() -> void:
	storing = true
	_store_elapsed = 0.0
	_store_origin = rigid.position
	var rim_height: float = world.pan.point(Vector2(810, 500)).y
	_store_clearance = clampf(_store_origin.y - rim_height + 18.0, 12.0, 120.0) if world.pan.contains(_store_origin) or world.pan.local_point(_store_origin).distance_to(Vector2(810,550)) < 195 else 12.0
	_store_angle = rigid.rotation
	grip.begin(rigid, rigid.global_position)
	# The cup is a storage socket behind the work surface. Its approach uses
	# the same force controller; no position/rotation jump until fully settled.
	rigid.collision_layer = 0
	rigid.collision_mask = 0
	_set_bowl_enabled(false)

func _advance_storage(dt: float) -> void:
	_store_elapsed += dt
	var progress := clampf(_store_elapsed / 0.65, 0.0, 1.0)
	var eased := smoothstep(0.0, 1.0, progress)
	var approach := _store_origin.lerp(home, eased) - Vector2(0, sin(progress * PI) * _store_clearance)
	grip.target = world.to_global(approach)
	grip.target_angle = lerp_angle(_store_angle, home_angle, eased)
	grip.apply(rigid, dt)
	if progress >= 1.0 and rigid.position.distance_to(home) < 2.0 and absf(angle_difference(rigid.rotation, home_angle)) < 0.025 and rigid.linear_velocity.length() < 10.0:
		dock()
		world.audio.play_effect("stir_metal" if kind == "black" else "stir_wood", 0.24)
		world.focus_changed.emit(title, "放好了。")

func dock() -> void:
	blade.clear(self)
	releasing = false
	storing = false
	grip.release()
	docked = true
	z_index = 1 if world.backdrop_script != null else 42
	rigid.freeze = true
	rigid.linear_velocity = Vector2.ZERO
	rigid.angular_velocity = 0.0
	rigid.collision_layer = 0
	rigid.collision_mask = 0
	_set_bowl_enabled(false)
	position = home
	rotation = home_angle
	rigid.position = home
	rigid.rotation = home_angle

func set_paused(value: bool) -> void:
	if value: release_tool()
	rigid.freeze = value or docked

# A slice can rest against the outer edge of the blade without its centre
# crossing the swept tip. Track the solver's shape pairs, excluding the shaft.
func _face_entered(rid: RID, body: Node, other_shape: int, local_shape: int) -> void:
	if not is_instance_valid(body) or body.get_parent() != world._foods: return
	if rigid.shape_owner_get_owner(rigid.shape_find_owner(local_shape)) != _blade_face: return
	if not _face_contacts.has(rid): _face_contacts[rid] = {}
	_face_contacts[rid][other_shape] = true

func _face_exited(rid: RID, _body: Node, other_shape: int, local_shape: int) -> void:
	if not _face_contacts.has(rid): return
	if rigid.shape_owner_get_owner(rigid.shape_find_owner(local_shape)) != _blade_face: return
	_face_contacts[rid].erase(other_shape)
	if _face_contacts[rid].is_empty(): _face_contacts.erase(rid)

func stir_sweep(from: Vector2, to: Vector2) -> int:
	if world.lid.covered: return 0
	# A released drag still drives the physical head to its committed target.
	# Its real contact must count until that motion settles; idle drift,
	# storage and cancelled drags remain excluded.
	if (not active and not releasing) or storing or not world.controls_enabled or from.distance_to(to) < 0.2:
		return 0
	var count: = 0
	var now := _clock
	for body in world._foods.get_children():
		if not body is RigidBody2D or body.is_queued_for_deletion() or body.freeze:
			continue
		if body == world._held or body.get_meta("is_container", false) or body.get_meta("plated", false):
			continue
		var center: Vector2 = world.to_local(body.global_position)
		# A slice resting on another piece can straddle the back lip.
		# Use the same actual support and outline checks as heat and plating.
		if not world.pan.contains_food(body) and float(body.get_meta("stir_until", 0)) <= world._time: continue
		if body.get_meta("overflow", false) or blade.supports(body) or body.get("turning") == true: continue
		var head_offset: = Vector2(-24 if kind == "spoon" else -14, 0).rotated(rotation)
		var touch: Vector2 = Geometry2D.get_closest_point_to_segment(center, from + head_offset, to + head_offset)
		if touch.distance_to(center) > 35 and not (to.is_equal_approx(position) and _face_contacts.has(body.get_rid())): continue
		var key: int = body.get_instance_id()
		if now - float(_contacts.get(key,-1.0)) < .16: continue
		_contacts[key] = now
		# The painted pan has depth in the screen plane. Contact at the blade's
		# swept face transfers a small bounded impulse, including between ticks.
		if not body.has_meta("liquid_state"):
			var sweep := (to - from).limit_length(18.0)
			var desired := Vector2(sweep.x * 2.4, minf(-4.0, sweep.y * 2.0))
			body.apply_central_impulse(preload("res://modules/restaurant/domain/material_response.gd").utensil_impulse(body, desired, kind == "spoon") * 0.55)
			body.apply_torque_impulse(body.mass * sweep.x * 2.5)
		stir_feedback = 1.0
		body.set_meta("stir_until", world._time + 0.8)
		count += 1
		world.audio.play_food_stir(body, kind, from.distance_to(to))
		_exchange_liquid(body, from.distance_to(to))
		world.reactions.stir(body,from.distance_to(to),false)
	return count

func _exchange_liquid(body: RigidBody2D, speed: float) -> void :
	if body.has_meta("liquid_state"):
		var state: Dictionary = body.get_meta("liquid_state")
		SauceState.agitate(state, clampf(speed / 900.0, 0.01, 0.16))
		body.set_meta("liquid_state", state)
		var art = body.get_node_or_null("SauceBlob")
		if art: art.liquid_state = state;art.queue_redraw()
		return
	var coating: Dictionary = body.get_meta("surface_sauce", {"volume_ml": 0.0, "composition_ml": {}, "mixedness": 0.0, "layered": false})
	if kind == "spoon" and float(_residue.get("volume_ml", 0.0)) > 0.01:
		world.reactions.ensure_state(body)
		var density := float(_residue.get("mass_kg",0.0))/float(_residue.volume_ml)
		var moved := SauceState.transfer(_residue, coating, minf(0.24, float(_residue.volume_ml)))
		var mass_moved := moved*density
		_residue.mass_kg=maxf(0.0,float(_residue.get("mass_kg",0.0))-mass_moved)
		body.mass += mass_moved
		coating.mass_kg=float(coating.get("mass_kg",0.0))+mass_moved
	body.set_meta("surface_sauce",coating)
	for candidate in world._foods.get_children():
		if candidate == body or not candidate is RigidBody2D or candidate.is_queued_for_deletion() or candidate.get_meta("plated",false) or candidate.get_meta("overflow",false): continue
		if candidate.global_position.distance_to(body.global_position) > 42.0: continue
		if candidate.has_meta("liquid_state"): world.reactions.coat(candidate,body,clampf(speed/70.0,0.15,1.2))
		elif candidate.has_meta("thermal"): world.reactions.coat_phase(candidate,body,clampf(speed/70.0,0.15,1.2))
	queue_redraw()

func liquid_inventory() -> Dictionary:
	return _residue.duplicate(true)

func bowl_contains(body: RigidBody2D) -> bool:
	if kind != "spoon" or docked or not is_instance_valid(body): return false
	if _bowl_captured.has(body.get_instance_id()): return true
	var p: = to_local(body.global_position)
	return ((p - Vector2(-25, 1)) / Vector2(31, 20)).length() <= 1.0

func bowl_contents() -> Array:
	var result: Array = []
	if kind != "spoon" or docked: return result
	for body in world._foods.get_children():
		if body is RigidBody2D and bowl_contains(body): result.append(body)
	return result

func _physics_process(_delta: float) -> void:
	stir_feedback = move_toward(stir_feedback, 0.0, _delta * 4.0)
	if docked or not world.simulation_running: return
	var finish_release: bool = false
	if storing: _advance_storage(_delta)
	elif active: _apply_hand(_delta)
	elif releasing:
		_release_elapsed += _delta
		_apply_hand(_delta)
		if rigid.to_global(grip.local_anchor).distance_to(grip.target) < 14.0 or _release_elapsed > 1.5:
			finish_release = true
	position = rigid.position
	rotation = rigid.rotation
	_spoon_velocity = rigid.linear_velocity
	_clock += _delta
	if kind != "spoon": blade.step(self, _delta)
	stir_sweep(_last_head, position)
	if kind == "black" and (active or releasing) and world.backdrop_context.get("food_truck", false):
		var wrist := clampf(angle_difference(cooking_angle(), rotation), -.45, .52)
		var lift := 1.0 if blade.carrying else smoothstep(35.0,240.0,-rigid.linear_velocity.y)*stir_feedback
		var forward_motion := smoothstep(25.0,170.0,rigid.linear_velocity.dot(-Vector2.RIGHT.rotated(rotation)))
		var scoop := forward_motion*stir_feedback
		var pitch := lerpf(STIR_PITCH,SCOOP_PITCH,scoop)
		var roll := lerpf(STIR_ROLL+wrist*.15,SCOOP_ROLL,scoop)
		_metal_pitch = move_toward(_metal_pitch,lerpf(pitch,LIFT_PITCH,lift),_delta*5.2)
		_metal_roll = move_toward(_metal_roll,lerpf(roll,LIFT_ROLL,lift),_delta*7.2)
		queue_redraw()
	_last_head = position
	# Finish after checking the terminal segment, not before it.
	if finish_release: _finish_release()
	if kind != "spoon": return
	var center: = to_global(Vector2(-25, 1))
	for body in world._foods.get_children():
		if not body is RigidBody2D or body.freeze or body == world._held or body.get_meta("is_container", false) or body.get_meta("plated", false): continue
		var key: int = body.get_instance_id()
		var normalized: = ((to_local(body.global_position) - Vector2(-25, 1)) / Vector2(31, 20)).length()
		if normalized <= 1.05:
			var first_capture: = not _bowl_captured.has(key)
			_bowl_captured[key] = body
			body.set_meta("container_location", "spoon")
			if first_capture and body.has_meta("liquid_state"):
				var liquid: Dictionary = body.get_meta("liquid_state")
				var density: float = body.mass/maxf(0.000001,float(liquid.get("volume_ml",0.0)))
				var moved := SauceState.transfer(liquid, _residue, minf(0.8, float(liquid.get("volume_ml", 0.0))))
				var mass_moved := moved*density
				_residue.mass_kg=float(_residue.get("mass_kg",0.0))+mass_moved
				body.mass=maxf(0.000000000001,body.mass-mass_moved)
				body.set_meta("liquid_state", liquid)
				body.set_meta("volume_ml", liquid.get("volume_ml", 0.0))
				queue_redraw()
		if not _bowl_captured.has(key): continue



		if normalized > 1.3:
			_bowl_captured.erase(key)
			body.set_meta("container_location", "pan" if world.pan.contains(body.position) else "worktop")
			continue
		# Support is solely the three bowl colliders. No magnetic centre attraction.

func _apply_hand(dt: float) -> void:
	var requested: Vector2 = grip.target
	var pan_local: Vector2 = world.pan.local_point(rigid.position)
	# Returning to the upright cup includes lifting the working end out of the
	# pan. A straight screen-space pull otherwise hooks the rim and drags the
	# entire skillet. Contacts stay enabled; the hand still uses bounded forces.
	if cup_mouth().has_point(world.to_local(requested)) and absf(world.pan.angle)<0.35 and Rect2(655,520,325,160).has_point(pan_local):
		var clear_y: float = world.pan.point(Vector2(pan_local.x,508)).y
		grip.target = rigid.to_global(grip.local_anchor) + Vector2(0,clear_y-rigid.position.y)
	elif not world.lid.covered and absf(world.pan.angle)<0.35:
		var destination: Vector2 = world.pan.local_point(world.to_local(requested))
		if Rect2(735,535,153,91).has_point(destination) and (pan_local.x < 728 or pan_local.x > 894):
			# Bring the head above the rim before crossing. The same spring drives
			# the approach and the cooking stroke, with contacts still enabled.
			var waypoint := Vector2(pan_local.x if pan_local.y>519 else destination.x,488)
			grip.target = world.to_global(world.pan.point(waypoint))+rigid.to_global(grip.local_anchor)-rigid.global_position
		elif kind!="spoon" and not world.pan.active and Rect2(687,534,246,104).has_point(pan_local):
			# A low stroke meets the inner wall. Limit the painted blade edge,
			# leaving room for a slice between it and the rim. Lifting clears it.
			var blade_arm: Vector2 = (Vector2(-14,0)-grip.local_anchor).rotated(grip.target_angle)
			var blade: Vector2 = world.pan.local_point(world.to_local(requested+blade_arm))
			if blade.y>=550 and blade.y<=632 and blade.x>=656 and blade.x<=965:
				var wall_x := clampf(blade.x,718,903)
				var slide: Vector2 = world.pan.point(Vector2(wall_x,blade.y))-world.pan.point(blade)
				grip.target += world.global_transform.basis_xform(slide)
	grip.apply(rigid,dt)
	grip.target = requested

func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_instance_valid(world): release_tool()

extends Node2D

var world: Node2D
var center: = Vector2(1455, 630)
var active: = false
var moved: = false
var origin: = Vector2.ZERO
var pointer_origin: = Vector2.ZERO
var platform: StaticBody2D
var plate_mask := BitMap.new()
func _ready() -> void :
	z_index = 4
	plate_mask.create_from_image_alpha(preload("res://modules/restaurant/assets/sprite_library.gd").gear(1).get_image(), .1)
	platform = StaticBody2D.new()
	platform.position = center + Vector2(0, 31)
	platform.collision_layer = 1
	var shape: = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(216, 14)
	platform.add_child(shape)
	world.add_child(platform)
	_sync()
func _draw() -> void :
	paint(self)

func paint(target: Node2D) -> void:
	if str(world.plate_presentation.get("vessel", "plate")) == "bowl":
		_ellipse(target,center+Vector2(0,46),Vector2(66,18),Color("8c7861"))
		for level in 12:
			var y:=float(11-level)/11.0
			_ellipse(target,center+Vector2(0,y*40+3),Vector2(120-53*y*y,40-21*y),Color("f1dfbf").lerp(Color("ba9775"),y))
		_ellipse(target,center+Vector2(0,4),Vector2(122,42),Color("ae906c"))
		_ellipse(target, center, Vector2(120, 40), Color("f6ead1"))
		_ellipse(target, center, Vector2(99, 27), Color("bdad88"))
		if float(world.plate_presentation.get("broth_ml", 0.0)) > 0.001:
			var broth := preload("res://modules/restaurant/domain/broth_appearance.gd").colour(world.plate_presentation.get("broth_appearance", {}), float(world.plate_presentation.broth_ml))
			_ellipse(target, center + Vector2(0, 2), Vector2(95, 25), broth)
			_ellipse(target,center+Vector2(-43,-7),Vector2(16,2.8),Color("ffedba",.67))
			_ellipse(target,center+Vector2(-20,-9),Vector2(4,1.8),Color("fff4d8",.8))
			_ellipse(target,center+Vector2(37,10),Vector2(7,3),Color("f9bd57",.58))
		return
	var tex: = preload("res://modules/restaurant/assets/sprite_library.gd").gear(1)
	if tex: target.draw_texture_rect(tex, hit_rect(), false)

func _ellipse(target: Node2D, at: Vector2, radius: Vector2, color: Color) -> void:
	var polygon := PackedVector2Array()
	for index in 48:
		polygon.append(at + Vector2.from_angle(float(index) * TAU / 48.0) * radius)
	target.draw_colored_polygon(polygon, color)
func _input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pointer: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		if not event.pressed and active:
			_drag_to(pointer)
			finish()
			get_viewport().set_input_as_handled()
		elif event.pressed and world.controls_enabled and not world.pan.active and not world._knife_held and not world.has_active_utensil() and not is_instance_valid(world._held) and hits(pointer):
			active = true
			moved = false
			origin = center
			pointer_origin = pointer
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and active:
		var pointer: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		_drag_to(pointer)
		get_viewport().set_input_as_handled()
func _drag_to(pointer: Vector2) -> void:
	if pointer.distance_to(pointer_origin) > 7: moved = true
	if moved: move_to(origin + pointer - pointer_origin)

func hits(point: Vector2) -> bool:
	if str(world.plate_presentation.get("vessel", "plate")) == "bowl":
		return ((point - center) / Vector2(124, 44)).length_squared() <= 1.0
	var rect := hit_rect()
	if not rect.has_point(point): return false
	var pixel := Vector2i((point - rect.position) / rect.size * Vector2(plate_mask.get_size()))
	return plate_mask.get_bitv(pixel)

func hit_rect() -> Rect2:
	if world.backdrop_context.get("food_truck",false) and str(world.plate_presentation.get("vessel","plate")) != "bowl":
		# The truck's plate starts at x=107. Fit it to that space using the
		# ceramic's own alpha mask for both rendering and pointer coordinates.
		var extent := Vector2(plate_mask.get_size())
		extent *= 214.0 / extent.x
		return Rect2(center - extent * .5, extent)
	return Rect2(center - Vector2(123, 39), Vector2(246, 86))
func move_to(destination: Vector2) -> void :
	var next: = destination.clamp(Vector2(130, 580), Vector2(1470, 738))
	var delta: = next - center
	center = next
	for body in world._foods.get_children():
		if body.get_meta("plated", false):
			body.position += delta
			body.set_deferred("position", body.position)
	_sync()
func _sync() -> void :
	platform.position = center + Vector2(0, 31)
	platform.collision_layer = 0 if active and moved else 1
	world._stations.plate = hit_rect()
	queue_redraw()
func finish(open_editor: = true) -> void :
	if not active: return
	active = false
	_sync()
	if moved and open_editor and world.audio.truck_mix:
		world.audio.play_effect("lid_tick", .56)
	if not moved and open_editor and world.controls_enabled: world.interaction.emit("plate", "")
func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: finish(false)

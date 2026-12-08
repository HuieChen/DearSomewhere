extends Node2D
## The edge is aligned with the lower side of the drawn steel, not the handle.
# Use the intact diagonal Procreate layer. Rasterisation happens once, when the tool is drawn.
const ART_RECT := Rect2(-73.7575, -61.5325, 147.515, 123.065)
# Unskew the supplied diagonal drawing, then reflect across the board's horizontal axis.
# This keeps the handle on the right and puts the painted cutting bevel below the steel.
const MOUNT := Transform2D(0.0, Vector2(1.0,-1.0), 0.0, Vector2.ZERO) * Transform2D(-2.22346095,Vector2.ZERO)
const BLADE_MID := Vector2(-44.4418,24.7)
const GRIP := Vector2(53.1984,-15.2427)
var pixels: Image
var _rest_outline := PackedVector2Array()
var show_food_guide := false
var cut_marks := PackedVector2Array():
	set(value):
		if value != cut_marks:
			cut_marks = value
			queue_redraw()
var contact_angle := 0.0:
	set(value):
		contact_angle = value
		queue_redraw()
var contact_motion: Tween

func cut_contact(resistance: float) -> void:
	if contact_motion: contact_motion.kill()
	contact_angle = lerpf(.014,.052,resistance)
	contact_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	contact_motion.tween_property(self,"contact_angle",0.0,lerpf(.08,.14,resistance))

func _load_pixels() -> void:
	if pixels == null:
		pixels = preload("res://modules/restaurant/assets/sprite_library.gd").gear(6).get_image()

func rest_outline() -> PackedVector2Array:
	if _rest_outline.is_empty():
		_load_pixels()
		var mask := BitMap.new()
		mask.create_from_image_alpha(pixels,.15)
		var painted := PackedVector2Array()
		for contour in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,pixels.get_size()),2.0):
			for point: Vector2 in contour:
				painted.append(MOUNT * (ART_RECT.position + point / Vector2(pixels.get_size()) * ART_RECT.size))
		_rest_outline = Geometry2D.convex_hull(painted)
		if _rest_outline.size()>1: _rest_outline.remove_at(_rest_outline.size()-1)
	return _rest_outline

func hits(local_point: Vector2, handle_only: bool = false) -> bool:
	_load_pixels()
	var point := MOUNT.affine_inverse() * local_point
	if handle_only and local_point.x < 23: return false
	for delta: Vector2 in [Vector2.ZERO, Vector2(0, -8), Vector2(0, 8), Vector2(-8, 0), Vector2(8, 0)]:
		var uv := (point + delta - ART_RECT.position) / ART_RECT.size
		if Rect2(0, 0, 1, 1).has_point(uv):
			var sample := Vector2i(uv * Vector2(pixels.get_size()))
			if pixels.get_pixelv(sample).a > 0.12: return true
	return false
var cutting_guide := false:
	set(value):
		cutting_guide = value
		queue_redraw()

func _draw() -> void :
	paint(self)

func paint(target: Node2D) -> void:
	var tex := preload("res://modules/restaurant/assets/sprite_library.gd").gear(6)
	if tex:
		var pivot := GRIP - GRIP.rotated(contact_angle)
		var pose := Transform2D(contact_angle,pivot) * MOUNT
		target.draw_set_transform_matrix(pose.translated(Vector2(1.2,2.6)))
		target.draw_texture_rect(tex, ART_RECT, false, Color(0.36, 0.26, 0.19, 0.38))
		target.draw_set_transform_matrix(pose)
		target.draw_texture_rect(tex, ART_RECT, false)
		target.draw_set_transform(Vector2.ZERO)
	if cutting_guide and show_food_guide and cut_marks.size() == 2:
		var entry := cut_marks[0]
		var exit_point := cut_marks[1]
		var ink := Color("76593ec7")
		var chalk := Color("ffe7b7df")
		target.draw_line(entry,exit_point,ink,3.0,true)
		target.draw_dashed_line(entry,exit_point,chalk,1.6,4.0,true,true)
		target.draw_polyline(PackedVector2Array([exit_point+Vector2(-3,-4),exit_point,exit_point+Vector2(3,-4)]),chalk,1.8,true)
	elif cutting_guide and not show_food_guide:
		var gold := Color(1.0, 0.84, 0.43, 0.55)
		target.draw_circle(BLADE_MID, 3.0, gold)
		target.draw_line(BLADE_MID + Vector2(0, 5), BLADE_MID + Vector2(0, 19), gold, 2.0, true)
		target.draw_colored_polygon(PackedVector2Array([BLADE_MID + Vector2(-5, 15), BLADE_MID + Vector2(5, 15), BLADE_MID + Vector2(0, 22)]), gold)

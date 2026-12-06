extends Node2D
## The edge is aligned with the lower side of the drawn steel, not the handle.
const ART_RECT := Rect2(-94, -16, 188, 32.55)
const MOUNT_ANGLE := 0.22
# The mid-edge coincides with the lower steel contour at (57, 33) of the 231 × 40 painting.
const BLADE_MID := Vector2(-48.82, 0.31)
const GRIP := Vector2(53, 15)
var pixels: Image

func hits(local_point: Vector2, handle_only: bool = false) -> bool:
	if pixels == null:
		pixels = preload("res://modules/restaurant/assets/sprite_library.gd").gear(6).get_image()
	var point := local_point.rotated(-MOUNT_ANGLE)
	if handle_only and point.x < 23: return false
	for delta: Vector2 in [Vector2.ZERO, Vector2(0, -4), Vector2(0, 4), Vector2(-4, 0), Vector2(4, 0)]:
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
	var tex: = preload("res://modules/restaurant/assets/sprite_library.gd").gear(6)
	if tex:
		target.draw_set_transform(Vector2.ZERO, MOUNT_ANGLE)
		target.draw_texture_rect(tex, ART_RECT, false)
		target.draw_set_transform(Vector2.ZERO)
	if cutting_guide:
		var gold := Color(1.0, 0.84, 0.43, 0.85)
		target.draw_circle(BLADE_MID, 3.0, gold)
		target.draw_line(BLADE_MID + Vector2(0, 5), BLADE_MID + Vector2(0, 19), gold, 2.0, true)
		target.draw_colored_polygon(PackedVector2Array([BLADE_MID + Vector2(-5, 15), BLADE_MID + Vector2(5, 15), BLADE_MID + Vector2(0, 22)]), gold)

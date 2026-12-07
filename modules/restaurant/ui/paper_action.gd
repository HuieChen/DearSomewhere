extends Button
## Small illustrated paper tabs; standard Button keyboard/focus/input behavior.
var symbol := "book"
var accent := Color("9a583d")
func _ready() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	preload("res://scripts/ui/paper_ui.gd").apply_button_style(self, true)
	add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "hover_pressed", "pressed", "disabled"]:
		var box := get_theme_stylebox(state).duplicate() as StyleBox
		box.content_margin_left = 54 if not symbol.is_empty() else 10
		box.content_margin_right = 10
		add_theme_stylebox_override(state, box)
	resized.connect(queue_redraw)

func _draw() -> void:
	if symbol.is_empty(): return
	var p := Vector2(27, size.y * 0.5)
	var ink := accent if not disabled else Color("9b9b8c")
	if symbol == "book":
		for side in [-1, 1]:
			var poly := PackedVector2Array([p, p + Vector2(side * 19, -4), p + Vector2(side * 19, -23), p + Vector2(0, -19)])
			poly += PackedVector2Array([p])
			poly = Transform2D(0, Vector2(0, 11)) * poly
			draw_polyline(poly, ink, 2.5, true)
	elif symbol == "arrow":
		draw_line(p + Vector2(17, 0), p - Vector2(15, 0), ink, 3, true)
		draw_polyline(PackedVector2Array([p + Vector2(-3, -11), p + Vector2(-15, 0), p + Vector2(-3, 11)]), ink, 3, true)
	else:
		draw_arc(p, 17, 0, TAU, 32, ink, 2, true)
		draw_polyline(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(-1, 7), p + Vector2(10, -7)]), ink, 3, true)

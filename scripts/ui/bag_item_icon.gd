extends Control
## Small code-drawn physical-object thumbnails for the backpack's item slots.
var kind := "letter"

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	var inset := size * 0.12
	var object := bounds.grow(-inset.x)
	object.position.y = size.y * 0.10
	object.size.y = size.y * 0.78
	var cream := Color("fff5df")
	var ink := Color("806b53")
	var coral := Color("d4876a")
	match kind:
		"letter", "campaign":
			draw_rect(object, cream, true)
			draw_rect(object, ink, false, 2.0)
			draw_line(object.position, object.end, ink, 2.0, true)
			draw_line(Vector2(object.end.x, object.position.y), Vector2(object.position.x, object.end.y), ink, 2.0, true)
			draw_rect(Rect2(object.position + Vector2(object.size.x * 0.75, 5), Vector2(12, 12)), coral, true)
		"photo":
			draw_rect(object, cream, true)
			draw_rect(object, ink, false, 2.0)
			draw_circle(object.position + Vector2(object.size.x * 0.75, object.size.y * 0.24), 5.0, Color("e8b85e"))
			var hill := PackedVector2Array([
				object.position + Vector2(5, object.size.y * 0.76),
				object.position + Vector2(object.size.x * 0.38, object.size.y * 0.42),
				object.position + Vector2(object.size.x * 0.60, object.size.y * 0.72),
				object.position + Vector2(object.size.x * 0.78, object.size.y * 0.52),
				object.position + Vector2(object.size.x - 5, object.size.y * 0.76),
				object.position + Vector2(object.size.x - 5, object.size.y - 5),
				object.position + Vector2(5, object.size.y - 5)
			])
			draw_colored_polygon(hill, Color("8ab6b0"))
		"recording":
			draw_rect(object, cream, true)
			draw_rect(object, ink, false, 2.0)
			var center := object.position + object.size * 0.5
			var heights := [10.0, 19.0, 13.0, 26.0, 15.0, 22.0, 9.0, 17.0]
			for index in heights.size():
				var x := object.position.x + 12.0 + index * (object.size.x - 24.0) / 7.0
				draw_line(Vector2(x, center.y - heights[index] * 0.5), Vector2(x, center.y + heights[index] * 0.5), Color("5f847b"), 3.0, true)
		_:
			draw_rect(object, cream, true)
			draw_rect(object, ink, false, 2.0)
			for line_index in 3:
				var y := object.position.y + object.size.y * (0.38 + line_index * 0.18)
				draw_line(Vector2(object.position.x + 10, y), Vector2(object.end.x - 10, y), Color("bbab8c"), 2.0, true)

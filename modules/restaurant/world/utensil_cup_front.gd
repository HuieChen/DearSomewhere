extends Node2D
## Repaint the fixed cup from the same environment so resting handles sit inside.
func _ready() -> void:
	z_index = 43
func _draw() -> void:
	var parent:=get_parent()
	var kitchen:Node2D=parent.world if parent is CanvasLayer else parent
	if kitchen.backdrop_script != null:
		var room := preload("res://modules/restaurant/assets/truck_art.gd").texture("room")
		# Only the front of the painted cup covers the utensil handles.
		var points:=PackedVector2Array([Vector2(33,572),Vector2(98,569),Vector2(158,577),Vector2(193,569),Vector2(188,618),Vector2(174,661),Vector2(197,701),Vector2(193,718),Vector2(130,722),Vector2(34,699)])
		var uv:=PackedVector2Array()
		for pt in points:uv.append(pt/Vector2(1600,900))
		draw_colored_polygon(points,Color.WHITE,uv,room)
		return
	var room: Texture2D = load("res://modules/restaurant/assets/kitchen_reference_playable.png")
	var destination := Rect2(550, 552, 78, 91)
	var ratio := room.get_size() / Vector2(1600, 900)
	draw_texture_rect_region(room, destination, Rect2(destination.position * ratio, destination.size * ratio))

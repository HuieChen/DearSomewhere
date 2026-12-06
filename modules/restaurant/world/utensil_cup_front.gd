extends Node2D
## Repaint the fixed cup from the same environment so resting handles sit inside.
func _ready() -> void:
	z_index = 43
func _draw() -> void:
	var parent:=get_parent()
	var kitchen:Node2D=parent.world if parent is CanvasLayer else parent
	if kitchen.backdrop_script != null:
		var cup := preload("res://modules/restaurant/assets/truck_art.gd").texture("cup")
		var extent := cup.get_size() * (112.0 / cup.get_width())
		draw_texture_rect(cup,Rect2(Vector2(543,649 - extent.y),extent),false)
		return
	var room = preload("res://modules/restaurant/assets/kitchen_reference_playable.png")
	var destination := Rect2(550, 552, 78, 91)
	var ratio := room.get_size() / Vector2(1600, 900)
	draw_texture_rect_region(room, destination, Rect2(destination.position * ratio, destination.size * ratio))

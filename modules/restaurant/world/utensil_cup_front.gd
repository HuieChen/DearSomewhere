extends Node2D
## Both the parked and returning handles sit behind the same painted cup.
func _ready() -> void:
	z_index = 43
func _draw() -> void:
	var parent:=get_parent()
	var kitchen:Node2D=parent.world if parent is CanvasLayer else parent
	if kitchen.backdrop_script != null:
		var cup := preload("res://modules/restaurant/assets/truck_art.gd").texture("cup")
		var mouth: Rect2 = kitchen._spatula.cup_mouth()
		var extent := cup.get_size() * (mouth.size.x / cup.get_width())
		draw_texture_rect(cup, Rect2(Vector2(mouth.position.x,569),extent), false)
		return
	var room: Texture2D = load("res://modules/restaurant/assets/kitchen_reference_playable.png")
	var destination := Rect2(550, 552, 78, 91)
	var ratio := room.get_size() / Vector2(1600, 900)
	draw_texture_rect_region(room, destination, Rect2(destination.position * ratio, destination.size * ratio))

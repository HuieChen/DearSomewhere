extends Node2D

var world: Node2D
# Height at the worktop and aspect of the supplied board.
const SIZE := Vector2(125.0 * 455 / 113, 125.0)
const START := Vector2(1225, 732.5) - SIZE * .5

func _ready() -> void:
	position = Vector2(649,673) if world.backdrop_context.get("food_truck",false) else START
	# The board rests below the raised pan handle, food and knife.
	z_index = 3
	world._stations["chop"] = rect()
	queue_redraw()

func rect() -> Rect2:
	return Rect2(position, Vector2(332,118) if world.backdrop_context.get("food_truck",false) else SIZE)

func _draw() -> void:
	if world.backdrop_context.get("food_truck",false):return
	var texture := preload("res://modules/restaurant/assets/sprite_library.gd").gear(2)
	if texture:
		var bounds := rect()
		draw_texture_rect(texture, Rect2(bounds.position - position,bounds.size), false)

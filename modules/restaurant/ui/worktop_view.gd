extends Control
## One uniformly scaled physical plane, registered to the original 1600 × 900 room.
## Cooking has its own camera. The service window never moves between stations.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sink = preload("res://modules/restaurant/world/sink_faucet.gd")
const VIEW := Transform2D(Vector2(.9,0), Vector2(0,.9), Vector2(40,61))
const LID_FOOT := Vector2(530,646)
const SILL := Rect2(350,631,862,28)
var room: Control
var board: Rect2
var painted_board: Rect2

func _ready() -> void:
	name = "Worktop"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = room.canvas.size
	board = VIEW * room.kitchen.world.cutting_board.rect()
	var size_on_wood := Vector2(board.size.x, board.size.x/Art.texture("board").get_size().aspect())
	painted_board = Rect2(board.get_center() - size_on_wood*.5, size_on_wood)

func _draw() -> void:
	var paint := Art.texture("room")
	# Replace only the still-life props baked into the lower part of the
	# painting. The window, awning, sill, cabinetry and hanging note are intact.
	draw_texture_rect_region(paint,Rect2(0,534,213,172),Rect2(0,791,341,71))
	var counter := Art.texture("counter")
	draw_texture_rect(counter,Rect2(0,708.75,1570,191.25),false)
	# Extend the clean back strip up to the sill, leaving the bevel and
	# original sloping right edge visible in front of the refrigerator.
	var top := PackedVector2Array([Vector2(0,678),Vector2(1315,678),
		Vector2(1570,809),Vector2(0,809)])
	draw_polygon(top, PackedColorArray([Color.WHITE]), PackedVector2Array([
		Vector2(0,0),Vector2(.84,0),Vector2(1,1),Vector2(0,1)]),Art.texture("worktop"))
	var shade := Color("784c3036")
	# The metal rest now sits directly on the painted sill.
	draw_set_transform(LID_FOOT+Vector2(4,5),0,Vector2(1.0,.115))
	draw_circle(Vector2.ZERO,65,shade)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(Art.texture("basin"),VIEW*Sink.BASIN_RECT,false)
	var plank := Art.texture("board")
	draw_texture_rect(plank,Rect2(painted_board.position+Vector2(0,3),painted_board.size),false,shade)
	draw_texture_rect(plank,painted_board,false)

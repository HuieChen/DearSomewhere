extends Control
## The counter, masks, fire dial and hands share this view of the physical table.
## Frame the board at the same centre. The art, collisions and grip all move
## together, including when an object rotates or changes canvas layers.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sink = preload("res://modules/restaurant/world/sink_faucet.gd")
const VIEW := Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(0, 554 - 732))
const LID_FOOT := Vector2(422, 294)
const WINDOW_LIFT := 168
var room: Control
var board: Rect2

func _ready() -> void:
	name = "Worktop"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = room.canvas.size
	board = VIEW * room.kitchen.world.cutting_board.rect()

func _draw() -> void:
	var wood := Art.texture("worktop")
	var edge := Color("a37a50")
	var rim := Color("f9e4bc")
	var shade := Color("784c3036")
	# Keep the two side cabinets in their original coordinates. Only the
	# service window moves up with the camera, including its hanging slip.
	var paint := Art.texture("room")
	for area in [Rect2(0,0,242,485),Rect2(1398,0,202,827)]:
		draw_texture_rect_region(paint,area,Rect2(area.position*1.6,area.size*1.6))
	# Carry the metal lid rest on a shelf cantilevered from the left cabinet.
	var shelf := lid_shelf()
	draw_colored_polygon(PackedVector2Array([Vector2(shelf.position.x,shelf.end.y),
		Vector2(shelf.position.x+100,shelf.end.y),Vector2(shelf.position.x,shelf.end.y+62)]),Color("af7d52"))
	draw_texture_rect(wood,shelf,false)
	draw_rect(Rect2(shelf.position.x,shelf.end.y-3,shelf.size.x,4),rim)
	draw_rect(Rect2(shelf.position.x,shelf.end.y,shelf.size.x,12),edge)
	draw_set_transform(VIEW*room.kitchen.world.lid._stand.position+Vector2(6,10),0,Vector2(1.0,0.16))
	draw_circle(Vector2.ZERO,78,shade)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,420,1423,421),edge)
	draw_texture_rect(wood,Rect2(0,426,1423,401),false)
	draw_rect(Rect2(0,420,1423,6),rim)
	draw_rect(Rect2(0,815,1423,12),Color("dec096"))
	draw_texture_rect(wood,Rect2(0,252,196,175),false)
	draw_rect(Rect2(0,248,196,5),edge)
	draw_rect(Rect2(195,248,6,175),edge)
	draw_rect(Rect2(0,841,1600,59),Color("b6885e"))
	draw_rect(Rect2(1423,815,177,26),edge)
	draw_texture_rect(wood,Rect2(1423,698,177,117),false)
	draw_rect(Rect2(1423,815,177,12),Color("dec096"))
	draw_texture_rect(Art.texture("basin"),VIEW*Sink.BASIN_RECT,false)
	var plank := Art.texture("board")
	draw_texture_rect(plank,Rect2(board.position+Vector2(0,3),board.size),false,shade)
	draw_texture_rect(plank,board,false)

func lid_shelf() -> Rect2:
	var foot:Vector2=VIEW*room.kitchen.world.lid._stand.position
	return Rect2(226,foot.y-16,foot.x+102-226,37)

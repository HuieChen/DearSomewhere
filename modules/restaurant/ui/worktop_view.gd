extends Control
## The counter, masks, fire dial and hands share this view of the physical table.
## A CanvasLayer projects depth without changing gravity, supports or the stove grip.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sink = preload("res://modules/restaurant/world/sink_faucet.gd")
const VIEW := Transform2D(Vector2.RIGHT,Vector2(0,1.72),Vector2(0,-705))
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
	draw_rect(Rect2(board.position+Vector2(12,14),board.size-Vector2(21,12)),shade)
	draw_texture_rect(Art.texture("board"),board,false)

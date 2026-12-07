extends "res://modules/restaurant/world/kitchen_backdrop.gd"

const Art = preload("res://modules/restaurant/assets/truck_art.gd")
var minute := 540
var locale := "zh"

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,1600,946),Color("514438"))
	draw_texture_rect(Art.sky(minute),Rect2(0,0,1600,520),false)
	draw_texture_rect(Art.texture("prep"),Rect2(0,-35,1600,690),false)
	# Use the broad painted wood of the original 2512px counter layer. The
	# 275px sample was stretched nearly sixfold and blurred beneath sharp tools.
	draw_texture_rect_region(Art.texture("counter"), Rect2(0,520,1600,299), Rect2(420,8,1660,144))
	draw_texture_rect(Art.texture("basin"),preload("res://modules/restaurant/world/sink_faucet.gd").BASIN_RECT,false)

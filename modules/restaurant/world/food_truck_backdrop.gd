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
	draw_texture_rect(Art.texture("worktop"),Rect2(0,520,1600,299),false)
	draw_texture_rect(Art.texture("basin"),preload("res://modules/restaurant/world/sink_faucet.gd").BASIN_RECT,false)
	var bell_hook := Vector2(169, 145)
	draw_line(bell_hook - Vector2(20, 0), bell_hook, Color("556361"), 4.0, true)
	_draw_bell(bell_hook)

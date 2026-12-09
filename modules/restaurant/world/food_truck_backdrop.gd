extends "res://modules/restaurant/world/kitchen_backdrop.gd"

const Art = preload("res://modules/restaurant/assets/truck_art.gd")
var minute := 540
var locale := "zh"

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,1600,946),Color("514438"))
	var sky:=Art.sky_layers(minute)
	var tint:Color=preload("res://scripts/rebuild/room_light.gd").color_at(minute,preload("res://scripts/rebuild/room_light.gd").ROOM_COLORS)
	var opening:=Rect2(0,0,1600,520)
	draw_texture_rect(sky[0],opening,false)
	draw_texture_rect(sky[1],opening,false,Color(1,1,1,float(sky[2])))
	draw_texture_rect(Art.texture("prep"),Rect2(0,-35,1600,690),false,tint)
	preload("res://modules/restaurant/ui/paper_surface.gd").window_fibres(self,Rect2(1250,-39,293,325))
	# Preserve the original broad wood instead of enlarging the 275px sample.
	draw_texture_rect_region(Art.texture("counter"),Rect2(0,520,1600,299),Rect2(420,8,1660,144),tint)
	draw_texture_rect(Art.texture("basin"),preload("res://modules/restaurant/world/sink_faucet.gd").BASIN_RECT,false,tint)

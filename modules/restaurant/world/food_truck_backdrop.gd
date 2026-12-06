extends "res://modules/restaurant/world/kitchen_backdrop.gd"
## Retain the recovered work surfaces; replace the old dining-room view with the authored truck.
var minute := 540
var locale := "zh"
var truck: Texture2D

func _ready() -> void:
	var period := "morning" if minute < 720 else ("noon" if minute < 1020 else ("sunset" if minute < 1140 else "night"))
	var path := "res://assets/authoring/streets_20261101/community_"+period+".png"
	var texture := preload("res://scripts/rebuild/street_texture_cache.gd").auxiliary("community",path)
	if texture != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(7460,0,1640,640)
		truck = atlas
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,1600,946),Color("e8d8ba"))
	if truck != null:draw_texture_rect(truck,Rect2(0,0,1600,625),false)
	# Separate cold storage, odd-ingredient shelves and counter, never repaint originals.
	_piece(Rect2(0,110,452,472))
	_piece(Rect2(1320,175,280,405))
	_piece(Rect2(0,535,1600,265))
	var patch:Texture2D = preload("res://modules/restaurant/assets/cut_states/counter_patch.png")
	var outline := PackedVector2Array([Vector2(433,685.5),Vector2(581.2,685.5),Vector2(581.2,812.1),Vector2(342.7,812.1),Vector2(342.7,752),Vector2(370,752)])
	var uv := PackedVector2Array()
	for point in outline:uv.append((Vector2(329,780)+(point-Vector2(342.7,685.5))/Vector2(238.5,126.6)*Vector2(229,144))/patch.get_size())
	draw_polygon(outline,PackedColorArray([Color.WHITE]),uv,patch)
	draw_rect(Rect2(0,798,1600,148),Color("493b31"))
	draw_string(FONT,Vector2(48,832),"Food truck kitchen" if locale=="en" else "餐车厨房",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("fff1bd"))
	_draw_bell()

func _piece(rect:Rect2) -> void:
	var scale_to_source := ROOM.get_size()/Vector2(1600,900)
	draw_texture_rect_region(ROOM,rect,Rect2(rect.position*scale_to_source,rect.size*scale_to_source))

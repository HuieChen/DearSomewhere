extends Node2D

var cooking: = false
var customer: Dictionary = {}
var knife_held: = false
var time: = 0.0
# Only the standalone restaurant uses this room. The truck overrides
# _ready and _draw, and should never decode this backdrop or its type.
var _sign_font: Font
var _counter_patch: Texture2D

func _ready() -> void:
	_sign_font = load("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
	_counter_patch = load("res://modules/restaurant/assets/cut_states/counter_patch.png")
	var room := Sprite2D.new()
	room.texture = load("res://modules/restaurant/assets/kitchen_reference_no_recipe_stand.png")
	room.centered = false
	room.scale = Vector2(1600, 900) / room.texture.get_size()
	room.z_index = -1
	var light := ShaderMaterial.new()
	light.shader = preload("res://modules/restaurant/assets/room_light.gdshader")
	room.material = light
	add_child(room)

func _draw() -> void :
	# Only replace the old baked-in towel rectangle. The rest is the approved room.
	var patch: Texture2D = _counter_patch
	# Keep the original diagonal basin rim. The old rectangular towel patch
	# extended into the bowl and left an obvious blue square over the sink.
	var outline := PackedVector2Array([Vector2(433,685.5),Vector2(581.2,685.5),Vector2(581.2,812.1),Vector2(342.7,812.1),Vector2(342.7,752),Vector2(370,752)])
	var uv := PackedVector2Array()
	for point in outline: uv.append((Vector2(329,780)+(point-Vector2(342.7,685.5))/Vector2(238.5,126.6)*Vector2(229,144))/patch.get_size())
	draw_polygon(outline,PackedColorArray([Color.WHITE]),uv,patch)
	# Separate small signs leave the illustrated room and chalkboard visible.
	draw_string(_sign_font, Vector2(58, 55), "100饭店", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("fff0b8"))
	draw_string(_sign_font, Vector2(58, 80), "好好吃饭，也好好生活", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("eadbc4"))
	draw_rect(Rect2(0, 798, 1600, 102), Color("393632", 0.96))
	draw_string(_sign_font, Vector2(48, 832), "街角厨房", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("fff1bd"))

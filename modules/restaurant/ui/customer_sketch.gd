extends Control

var customer_id := "guest":
	set(value):
		customer_id = value
		queue_redraw()
var accent := Color("d7653e"):
	set(value):
		accent = value
		queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(118, 128)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	# Same resident on the order, at the window and in the response.
	var source: Texture2D = preload("res://modules/restaurant/domain/truck_guests.gd").texture(customer_id)
	if source == null: return
	var region := Rect2(Vector2.ZERO,source.get_size())
	region.size.y *= .44
	var fit := minf(108.0/region.size.x,118.0/region.size.y)
	var drawn := region.size*fit
	draw_texture_rect_region(source,Rect2((Vector2(118,128)-drawn)*.5,drawn),region)

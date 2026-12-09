extends Control
## A material backing for concise, contextual instructions. Text stays accessible.

var tint:=Color("fff7df")
var ruled:=true
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	var shadow:=StyleBoxFlat.new(); shadow.bg_color=Color("624e39",.13)
	draw_style_box(shadow,Rect2(Vector2(3,5),size))
	var stationery=load("res://scripts/ui/paper_ui.gd")
	draw_style_box(stationery.label_stock(tint,Vector2.ZERO),Rect2(Vector2.ZERO,size))
	preload("res://scripts/ui/paper_fibre.gd").rect(self,Rect2(Vector2(4,4),size-Vector2(8,8)))
	if ruled:
		for y in range(37,int(size.y)-7,28): draw_line(Vector2(16,y),Vector2(size.x-16,y),Color("91856c",.10))
	draw_set_transform(Vector2(size.x*.72,1),-.05)
	draw_rect(Rect2(-35,-6,70,16),Color("b8ad7e",.6))
	draw_set_transform(Vector2.ZERO)

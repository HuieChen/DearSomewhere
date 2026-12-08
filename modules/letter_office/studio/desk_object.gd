extends Button
## Individually interactive original stationery silhouettes, not an image of a desk.
const Paper=preload("res://modules/letter_office/studio/letter_paper.gd")
var kind: String="folio"
var caption: String=""
var font: Font
func _ready() -> void:
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw);mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw);button_up.connect(queue_redraw)
func poly(points: Array, color: Color) -> void:draw_colored_polygon(PackedVector2Array(points),color)
func shadow(points: Array, offset: Vector2=Vector2(4,6)) -> void:
	var cast: Array=[]
	for point in points:cast.append(point+offset)
	poly(cast,Color(0.25,0.19,0.13,0.23))
func stitches(a: Vector2,b: Vector2,color: Color) -> void:
	var steps:=maxi(1,int(a.distance_to(b)/7))
	for i in steps:draw_line(a.lerp(b,float(i)/steps),a.lerp(b,(i+0.47)/steps),color,0.8,true)
func _draw() -> void:
	var lift:=Vector2(0,-3 if is_hovered() else 0)
	draw_set_transform(lift)
	if kind=="folio":
		draw_folio(size.x,size.y)
	else:
		draw_stationery_box(Rect2(Vector2.ZERO,size),false)

func draw_folio(w: float,h: float) -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(w/366.0,h/520.0))
	var skin:=preload("res://modules/letter_office/studio/journal_style.gd").rounded(Color("53676a"),8)
	skin.shadow_color=Color(0.23,0.18,0.12,0.23);skin.shadow_size=5;skin.shadow_offset=Vector2(4,6)
	draw_style_box(skin,Rect2(0,0,366,520))
	for i in range(4,0,-1):
		Paper.paint(self,Rect2(17+i,10+i*1.5,337-i,493),1,false)
	draw_style_box(preload("res://modules/letter_office/studio/journal_style.gd").rounded(Color("53676a"),7),Rect2(0,0,361,510))
	draw_rect(Rect2(8,9,22,493),Color("a66f50"))
	draw_line(Vector2(34,15),Vector2(34,495),Color("505b5a"),3,true)
	draw_polyline(PackedVector2Array([Vector2(42,14),Vector2(348,14),Vector2(348,496),Vector2(43,496)]),Color("b6b399"),1.5,true)
	for entry in [["bd886e",139],["73939c",288],["cfb47e",438]]:draw_rect(Rect2(359,entry[1],12,27),Color(entry[0]))
	Paper.paint(self,Rect2(92,113,182,63),1,false)
	if font:draw_string(font,Vector2(135,154),caption,HORIZONTAL_ALIGNMENT_LEFT,170,25,Color("465d50"))
	draw_line(Vector2(172,395),Vector2(199,308),Color("d1d4af"),2,true)
	for i in 4:
		var q:=Vector2(180+i*5,367-i*17)
		poly([q,q+Vector2(-25,-10),q+Vector2(-30,-26),q+Vector2(-9,-20)],Color("c9bd95"))
		poly([q+Vector2(3,-8),q+Vector2(26,-37),q+Vector2(31,-28),q+Vector2(24,-13)],Color("c9bd95"))
	draw_polyline(PackedVector2Array([Vector2(362,265),Vector2(379,289),Vector2(395,331),Vector2(382,316),Vector2(379,289),Vector2(389,361)]),Color("d9ceaf"),5,true)
	draw_set_transform(Vector2.ZERO)

func draw_stationery_box(rect:Rect2,opened:bool) -> void:
	preload("res://modules/letter_office/studio/stationery_box.gd").paint(self,rect,opened)

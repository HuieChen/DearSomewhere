extends Button
## Simple original illustrated tool silhouettes; native vectors remain sharp at any window size.
var tool_id: String=""
var sample_style: int=-1
var paper_style_index: int=-1
var show_pigment:=false
var pigment_color:=Color.WHITE
const Desk = preload("res://modules/letter_office/desk_view.gd")
const Tape=preload("res://modules/letter_office/studio/tape_art.gd")
const LetterPaper=preload("res://modules/letter_office/studio/letter_paper.gd")
func _draw() -> void:
	if show_pigment:
		var center:=size/2
		draw_circle(center+Vector2(0,1),17,Color("b8b6a1"));draw_circle(center,16,Color("fff6dd"))
		var shape:=PackedVector2Array();var coords:=PackedVector2Array()
		for i in 32:
			var vector:=Vector2.from_angle(i*TAU/32);shape.append(center+vector*(12+sin(i*2.7)*0.45));coords.append(vector*0.5+Vector2.ONE*0.5)
		draw_colored_polygon(shape,pigment_color)
		draw_polygon(shape,PackedColorArray([Color(pigment_color,0.35)]),coords,LetterPaper.texture(19))
	if paper_style_index>=0:LetterPaper.paint(self,Rect2(5,5,size.x-10,size.y-10),paper_style_index,false)
	if sample_style>=0:
		var shape:=PackedVector2Array([Vector2(6,8),Vector2(size.x-5,6),Vector2(size.x-7,13),Vector2(size.x-4,22),Vector2(6,25),Vector2(8,18)])
		Tape.paint(self,shape,sample_style)
	if tool_id.is_empty():return
	var ink:=Color("476258")
	draw_set_transform(Vector2(size.x*0.5,23),-0.10 if is_hovered() else 0.0)
	match tool_id:
		"brush","pen","write":
			var file := "water_brush.webp" if tool_id == "brush" else "dip_pen.webp"
			draw_texture_rect(Desk.Bitmap.texture(Desk.ART+file),Rect2(-19,-18,37,37),false)
		"glue":
			draw_texture_rect(Desk.Bitmap.texture(Desk.ART+"glue_stick.webp"),Rect2(-6,-18,12,36),false)
		"stock":
			draw_texture_rect(preload("res://modules/letter_office/loose_sheet.png"),Rect2(-17,-18,33,37),false)
		"tape":
			draw_texture_rect(preload("res://modules/letter_office/desk_tape.png"),Rect2(-22,-13,44,26),false)
		"rect","free":
			draw_texture_rect(preload("res://modules/letter_office/craft_knife.png"),Rect2(-23,-11,43,8),false)
			if tool_id=="rect":draw_rect(Rect2(-6,1,15,11),ink,false,1.5)
			else:draw_arc(Vector2(0,7),7,.1,4.9,18,ink,1.5,true)
		"move":
			draw_colored_polygon(PackedVector2Array([Vector2(-12,-13),Vector2(-9,14),Vector2(-2,6),Vector2(5,16),Vector2(11,12),Vector2(4,3),Vector2(15,0)]),Color("fff6de"))
			draw_polyline(PackedVector2Array([Vector2(-12,-13),Vector2(-9,14),Vector2(-2,6),Vector2(5,16),Vector2(11,12),Vector2(4,3),Vector2(15,0),Vector2(-12,-13)]),ink,1.7,true)
	draw_set_transform(Vector2.ZERO)

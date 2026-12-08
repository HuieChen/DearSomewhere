extends Control
var g
var material_book:=false
var open_amount:=1.0
var cover:Control
func _ready() -> void:
	if not material_book:return
	cover=preload("res://modules/letter_office/studio/desk_object.gd").new();cover.kind="folio";cover.font=g.font;cover.caption="";cover.size=size;cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(cover)
var preview_id: int=-1
var paper_color:=Color("f8e1b5")
var edge_color:=Color("85baa7")
var postal_trim:=false
func _draw() -> void:
	if not material_book:preload("res://modules/letter_office/studio/stationery_box.gd").paint(self,Rect2(Vector2.ZERO,size),true)
	elif open_amount>0.01:draw_fallback()
	if is_instance_valid(cover):
		cover.visible=open_amount<0.99;cover.scale.x=maxf(0.015,cos(open_amount*PI*0.5))
	if preview_id>=0 and g:
		var window:=Rect2(27,176,312,250)
		draw_rect(window,Color("c5b59b"))
		draw_texture_rect(g.leaf_texture(preview_id),window,false)
		if g.cutting_source==preview_id and g.path.size()>0:
			var trail:=PackedVector2Array()
			var tip:Vector2=g.path[-1]-global_position
			if g.tool=="rect":
				var first:Vector2=g.start-global_position
				trail=PackedVector2Array([first,Vector2(tip.x,first.y),tip,Vector2(first.x,tip.y),first])
			else:
				for point in g.path:trail.append(point-global_position)
			if trail.size()>1:
				draw_set_transform(Vector2(0,1.5))
				draw_polyline(trail,Color("f8ebce"),2,true)
				draw_set_transform(Vector2.ZERO)
				draw_polyline(trail,Color("665443"),1.6,true)
			draw_set_transform(tip,-0.48)
			draw_texture_rect(preload("res://modules/letter_office/gripped_knife.png"),Rect2(-1,-4,94,15),false)
			draw_set_transform(Vector2.ZERO)

func draw_fallback() -> void:
	var board:=Rect2(Vector2.ZERO,size)
	draw_rect(Rect2(Vector2(4,6),size),Color("503b303e"))
	draw_rect(board,Color("697873"))
	draw_rect(Rect2(9,8,size.x-17,size.y-14),Color("ac987a"))
	draw_rect(Rect2(12,6,size.x-21,size.y-16),Color("d9c6a4"))
	draw_rect(Rect2(14,4,size.x-25,size.y-18),Color("f0e4ca"))
	draw_rect(Rect2(8,4,8,size.y-18),Color("b6a386"))
	for y in [108,396]:
		draw_line(Vector2(7,y),Vector2(18,y+2),Color("746c58"),3,true)
		draw_line(Vector2(7,y-1),Vector2(18,y+1),Color("ddcfaa"),1.5,true)

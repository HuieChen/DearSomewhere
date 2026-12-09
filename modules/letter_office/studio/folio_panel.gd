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
	elif open_amount>0.01:draw_open_folio()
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

func draw_open_folio() -> void:
	const Desk = preload("res://modules/letter_office/desk_view.gd")
	draw_texture_rect(Desk.Bitmap.texture(Desk.ART + "open_folio.webp"), Rect2(Vector2.ZERO,size), false)

extends Node2D
const Tape=preload("res://modules/letter_office/studio/tape_art.gd")
var game: Node2D
func _draw() -> void:
	if game.stage!="WORKBENCH":return
	if game.tape_drawing:
		var endpoint:=game.get_global_mouse_position()
		var length:=minf(game.tape_start.distance_to(endpoint),500)
		draw_set_transform((game.tape_start+endpoint)*0.5,(endpoint-game.tape_start).angle())
		Tape.paint(self,PackedVector2Array([Vector2(-length/2,-11),Vector2(length/2,-11),Vector2(length/2,11),Vector2(-length/2,11)]),game.tape_style)
		draw_set_transform(Vector2.ZERO)
	if game.doodle_drawing and game.doodle_path.size()>1: draw_polyline(game.doodle_path,game.pen_color,game.pen_width,true)
	if is_instance_valid(game.glue_piece) and game.wet_time>0:
		var piece=game.glue_piece
		var fade:=clampf(game.wet_time*2.4,0,1)
		draw_set_transform_matrix(piece.transform)
		for i in range(maxi(0,piece.glue_marks.size()-18),piece.glue_marks.size()):
			var at:Vector2=piece.glue_marks[i]
			var dab:=PackedVector2Array()
			for j in 12:dab.append(at+Vector2.from_angle(TAU*j/12.0)*Vector2(12,6))
			for patch in Geometry2D.intersect_polygons(dab,piece.polygon):
				if patch.size()<3 or Geometry2D.triangulate_polygon(patch).is_empty():continue
				var coords:=PackedVector2Array()
				for p in patch:coords.append(piece.texture_point(p,Vector2.ONE))
				if piece.silhouette_texture:draw_polygon(patch,PackedColorArray([Color(1,.96,.82,.46*fade)]),coords,piece.silhouette_texture)
				else:draw_colored_polygon(patch,Color(1,.96,.82,.46*fade))
		draw_set_transform(Vector2.ZERO)
		if game.glue_drawing and piece.hit(game.glue_last):
			draw_set_transform(game.glue_tip,PI-0.54)
			const Desk = preload("res://modules/letter_office/desk_view.gd")
			draw_texture_rect(Desk.Bitmap.texture(Desk.ART+"glue_stick.webp"),Rect2(-7,-1,14,39), false)
			draw_set_transform(Vector2.ZERO)

extends RefCounted

const Desk = preload("res://modules/letter_office/desk_view.gd")

static func paint(canvas:CanvasItem, rect:Rect2, opened:bool) -> void:
	if not opened:
		canvas.draw_texture_rect(Desk.Bitmap.texture(Desk.ART + "closed_kit.webp"), rect, false)
		return
	var box := Desk.Bitmap.texture(Desk.ART + "open_kit.webp")
	var size := box.get_size()
	var rows := Rect2(rect.position, Vector2(rect.size.x, minf(rect.size.y,214)))
	# The shallow lid and two rows of wells follow the accessible tool controls.
	canvas.draw_texture_rect_region(box,Rect2(rows.position,Vector2(rows.size.x,56)),Rect2(Vector2.ZERO,Vector2(size.x,size.y*.46)))
	canvas.draw_texture_rect_region(box,Rect2(rows.position+Vector2(0,56),rows.size-Vector2(0,56)),Rect2(Vector2(0,size.y*.46),Vector2(size.x,size.y*.54)))
	if rect.size.y > rows.size.y:
		var extension := Rect2(rect.position+Vector2(0,rows.size.y),rect.size-Vector2(0,rows.size.y))
		canvas.draw_rect(extension,Color("865834"))
		canvas.draw_rect(extension.grow(-8),Color("ead7b5"))

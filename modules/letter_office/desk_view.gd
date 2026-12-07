extends RefCounted
# Coordinates are in the 640 × 360 right-room reference. Both views sample
# the shipped panorama, including the original machine, table and rollers.
const ROOM = preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const TYPE := Rect2(380,174,244,137.25)
const TABLE := Rect2(207,197,288,162)
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const ART:="res://modules/letter_office/"
static func draw(canvas:CanvasItem,region:Rect2,empty_machine:=false) -> void:
	if region==TABLE or empty_machine:
		var file:="writing_table.webp" if region==TABLE else "typewriter_clear.webp"
		canvas.draw_texture_rect(Bitmap.texture(ART+file),Rect2(0,0,1440,810),false)
		return
	canvas.draw_texture_rect_region(ROOM,Rect2(0,0,1440,810),Rect2(Vector2(2560,0)+region.position*4,region.size*4))

static func from_room(p:Vector2,region:Rect2)->Vector2:
	return (p-region.position)*1440.0/region.size.x


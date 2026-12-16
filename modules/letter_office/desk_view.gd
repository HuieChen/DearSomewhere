extends RefCounted

const Art = preload("res://modules/letter_office/seaside_art.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
const SCRAPS := Rect2(40, 180, 555, 506)
const FOLIO := Rect2(24, 153, 638, 570)
const FOLIO_SCALE := 0.96
const LETTERS := Rect2(1165, 604, 174, 43)
const DRAWER_PULL := Rect2(600, 749, 240, 60)
const OUTGOING := Rect2(1096, 434, 267, 143)
const OLD_LETTER_POSE := Transform2D(-.035, Vector2(1,.789), 0, Vector2(-109,123))
const LETTER_POSE := Transform2D(-.017, Vector2.ONE*.89, 0, Vector2(130,60))

static func folio_point(point: Vector2) -> Vector2:
	return FOLIO.get_center().lerp(point, FOLIO_SCALE)

static func draw_surface(canvas: CanvasItem, close_up := false, seated := true) -> void:
	if seated and not close_up:
		# Seated at the roll-top cabinet. Leave the window and mail tray to sorting.
		var rolltop:=preload("res://modules/letter_office/seated_rolltop.webp")
		canvas.draw_texture_rect_region(rolltop,Rect2(0,0,1440,159),Rect2(0,0,1672,356))
		canvas.draw_texture_rect_region(rolltop,Rect2(0,159,1440,651),Rect2(0,356,1672,585))
		return
	var room:=preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
	canvas.draw_rect(SURFACE,Color("7b4223"))
	if close_up:return
	canvas.draw_texture_rect_region(room,Rect2(0,0,1440,111),Rect2(3100,398,1380,148))
	canvas.draw_rect(Rect2(0,111,1440,30),Color("704022"))
	canvas.draw_rect(Rect2(0,141,1440,18),Color("68381e"))
	canvas.draw_texture_rect_region(room,Rect2(0,718,1440,92),Rect2(3450,1295,1430,145))
	canvas.draw_rect(Rect2(673,744,95,15),Color("4f2919"))
	canvas.draw_rect(Rect2(674,741,93,12),Color("d5a86b"))

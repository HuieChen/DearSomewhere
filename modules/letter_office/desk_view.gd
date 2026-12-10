extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
const SCRAPS := Rect2(40, 180, 555, 506)
const FOLIO := Rect2(24, 161, 662, 566)
const FOLIO_SCALE := 0.96
const LETTERS := Rect2(1165, 604, 174, 43)
const DRAWER_PULL := Rect2(600, 749, 240, 44)
const OUTGOING := Rect2(1096, 434, 267, 143)
const OLD_LETTER_POSE := Transform2D(-.035, Vector2(1,.789), 0, Vector2(-109,123))
const LETTER_POSE := Transform2D(-.017, Vector2.ONE*.89, 0, Vector2(130,60))

static func folio_point(point: Vector2) -> Vector2:
	return FOLIO.get_center().lerp(point, FOLIO_SCALE)

static func draw_surface(canvas: CanvasItem, close_up := false) -> void:
	if close_up:
		var wood := Bitmap.texture(ART + "chair_table.webp")
		canvas.draw_texture_rect_region(wood, SURFACE, Rect2(wood.get_size() * .08, wood.get_size() * .80))
		return
	var cabinet := Bitmap.texture(ART + "seated_rolltop.webp")
	# The chair faces the cabinet. Crop both sides equally to keep its central pull aligned.
	# The back shelf meets the three paper slots. The drawer pull stays on the front rail.
	var pixel_size := cabinet.get_size()
	var source_y := [0.0, .345, .875, 1.0]
	var surface_y := [0.0, 174.0, 717.0, 810.0]
	for i in 3:
		var source := Rect2(Vector2(.07,source_y[i])*pixel_size,Vector2(.86,source_y[i+1]-source_y[i])*pixel_size)
		var target := Rect2(0,surface_y[i],SURFACE.size.x,surface_y[i+1]-surface_y[i])
		canvas.draw_texture_rect_region(cabinet,target,source)


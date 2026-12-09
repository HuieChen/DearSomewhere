extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
const MACHINE_SOURCE := Rect2(275, 212, 455, 352)
const MACHINE := Rect2(907, 208, 386, 298.62)
const SCRAPS := Rect2(165, 294, 187, 101)
const LETTERS := Rect2(936, 600, 253, 117)

const RACK := Rect2(252, 14, 836, 160)
const SLOT_FACES := [Rect2(307, 63, 179, 69), Rect2(566, 63, 185, 69), Rect2(825, 63, 184, 69)]
const FOLIO := Rect2(274, 471, 143, 207)
const DRAWER_PULL := Rect2(650, 746, 141, 49)
const PAPER_STACK := Rect2(126, 455, 112, 133)
const OUTGOING := Rect2(86, 590, 173, 96.33)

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

static func draw_rack(canvas: CanvasItem) -> void:
	canvas.draw_texture_rect(Bitmap.texture(ART + "sorting_rack.webp"), RACK, false)
	for i in SLOT_FACES.size():
		var face: Rect2 = SLOT_FACES[i]
		var offset := Vector2(8, -6)
		var corners := PackedVector2Array([face.position + offset, Vector2(face.end.x, face.position.y) + offset, face.end, Vector2(face.position.x, face.end.y)])
		canvas.draw_colored_polygon(corners, [Color("e2c996"), Color("c49c71"), Color("c6d1cb")][i])
		var uv:=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		preload("res://scripts/ui/paper_fibre.gd").polygon(canvas,corners,uv)
		canvas.draw_line(corners[3] - Vector2(0, 4), corners[2] - Vector2(0, 4), Color("fff1cf"), 2, true)
		if i == 2:
			canvas.draw_polyline(PackedVector2Array([corners[0], face.get_center() + Vector2(0, 10), corners[1]]), Color("829086"), 2, true)

static func machine_art() -> Texture2D:
	return Bitmap.texture(ART + "seated_machine.webp")

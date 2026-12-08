extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
# The machine art retains the PSD coordinates used by its keys and roller.
const MACHINE_SOURCE := Rect2(275, 212, 455, 352)
const MACHINE := Rect2(994, 281, 231, 179)
const SCRAPS := Rect2(155, 300, 132, 77)
const LETTERS := Rect2(946, 603, 196, 94)

static func draw_surface(canvas: CanvasItem, close_up := false) -> void:
	var wood := Bitmap.texture(ART + "seated_window.webp")
	if close_up:
		canvas.draw_texture_rect_region(wood, SURFACE, Rect2(wood.get_size() * Vector2(.14,.27), wood.get_size() * Vector2(.72,.72)))
	else:
		canvas.draw_texture_rect(wood, SURFACE, false)

static func machine_art() -> Texture2D:
	return Bitmap.texture(ART + "seated_machine.webp")

const FOLIO := Rect2(289,490,123,174)
const DRAWER_PULL := Rect2(143,727,218,62)

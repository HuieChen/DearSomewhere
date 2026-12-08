extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
# The machine art retains the PSD coordinates used by its keys and roller.
const MACHINE_SOURCE := Rect2(275, 212, 455, 352)
const MACHINE := Rect2(1035, 177, 270, 209)
const SCRAPS := Rect2(148, 229, 152, 100)
const LETTERS := Rect2(945, 566, 215, 107)

static func draw_surface(canvas: CanvasItem, close_up := false) -> void:
	var wood := Bitmap.texture(ART + "seated_window.webp")
	if close_up:
		canvas.draw_texture_rect_region(wood, SURFACE, Rect2(wood.get_size() * Vector2(.14,.27), wood.get_size() * Vector2(.72,.72)))
	else:
		canvas.draw_texture_rect(wood, SURFACE, false)

static func machine_art() -> Texture2D:
	return Bitmap.texture(ART + "seated_machine.webp")

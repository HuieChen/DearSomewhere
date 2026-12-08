extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
const SEATED_CROP:=Rect2(96,108,1248,702)
# The machine art retains the PSD coordinates used by its keys and roller.
const MACHINE_SOURCE := Rect2(275, 212, 455, 352)
const MACHINE := Rect2(907, 208, 386, 298.62)
const SCRAPS := Rect2(165, 294, 187, 101)
const LETTERS := Rect2(936, 575, 253, 117)

static func draw_surface(canvas: CanvasItem, close_up := false) -> void:
	var wood := Bitmap.texture(ART + "seated_window.webp")
	if close_up:
		canvas.draw_texture_rect_region(wood, SURFACE, Rect2(wood.get_size() * Vector2(.14,.27), wood.get_size() * Vector2(.72,.72)))
	else:
		var pixels:=wood.get_size()/SURFACE.size
		canvas.draw_texture_rect_region(wood,SURFACE,Rect2(SEATED_CROP.position*pixels,SEATED_CROP.size*pixels))

# Trace only the outside of the supplied cutout. The RGB artwork and its internal
# transparency stay intact, including the narrow slots in the roller assembly.
const MACHINE_OUTLINE := """<svg xmlns="http://www.w3.org/2000/svg" width="455" height="352" viewBox="275 212 455 352">
<path fill="white" d="M 377 223
 Q 383 221 387 225 Q 397 218 405 224 Q 413 218 420 221 Q 427 224 431 237
 Q 432 240 437 241 L 641 273 Q 644 273 647 270
 Q 657 261 668 265 Q 675 261 681 263 Q 691 258 696 262
 Q 704 258 710 269 Q 721 280 720 292 Q 719 305 704 317
 L 676 337 Q 674 339 674 344 Q 673 407 665 474
 Q 665 478 661 482 Q 645 501 636 519 Q 620 550 595 552
 Q 588 554 582 552 Q 413 521 292 489 Q 286 488 285 480
 Q 283 468 280 463 Q 282 443 285 423 Q 286 414 292 409
 Q 300 403 312 397 Q 325 390 332 375 Q 348 343 353 318
 L 354 309 Q 364 298 377 280 Q 380 276 375 276
 Q 365 277 361 268 Q 353 257 358 242 Q 364 226 377 223 Z"/></svg>"""
static var _machine: Texture2D

static func machine_art() -> Texture2D:
	if _machine != null:
		return _machine
	var image := Image.load_from_file(ART + "seated_machine.webp")
	var bounds := Rect2i(MACHINE_SOURCE)
	var mask := Image.new()
	if mask.load_svg_from_string(MACHINE_OUTLINE, 2.0) != OK:
		push_error("Could not rasterize typewriter silhouette")
		return Bitmap.texture(ART + "seated_machine.webp")
	mask.resize(bounds.size.x, bounds.size.y, Image.INTERPOLATE_BILINEAR)
	var coverage := mask.get_data()
	var cutout := image.get_region(bounds)
	cutout.convert(Image.FORMAT_RGBA8)
	var pixels := cutout.get_data()
	for alpha in range(3, pixels.size(), 4):
		pixels[alpha] = mini(pixels[alpha], coverage[alpha])
	cutout.set_data(bounds.size.x, bounds.size.y, false, Image.FORMAT_RGBA8, pixels)
	image.blit_rect(cutout, Rect2i(Vector2i.ZERO,bounds.size), bounds.position)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	_machine = ImageTexture.create_from_image(image)
	return _machine

const FOLIO := Rect2(274,471,143,207)
const DRAWER_PULL := Rect2((Vector2(143,727)-SEATED_CROP.position)*SURFACE.size/SEATED_CROP.size,Vector2(218,62)*SURFACE.size/SEATED_CROP.size)

const PAPER_STACK := Rect2(126,455,112,133)
const OUTGOING := Rect2(86,590,173,96.33)

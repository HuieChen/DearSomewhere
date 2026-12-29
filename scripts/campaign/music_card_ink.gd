extends RefCounted
## Both cuts of the supplied drawing have the same paw, shifted by (5, 6).
## Apply the paper mask once at source resolution, before sampling smaller
## levels. The original files, printed sizes and fold anchors stay unchanged.
const GROUP := preload("res://assets/authoring/music_card_20261208/performers.webp")
const SOLO := preload("res://assets/authoring/music_card_20261208/raccoon.webp")
const SOLO_ORIGIN := Vector2i(5, 6)
static var _group: Texture2D
static var _solo: Texture2D

const Bitmap := preload("res://scripts/rebuild/authored_bitmap.gd")

# Copy the imported pixels on the render thread. Only the private Image
# goes to a worker. A direct open can still consume the very same job.
static func prepare_next() -> bool:
	if _solo != null and _group != null:
		return true
	var solo := _solo == null
	var source := SOLO if solo else GROUP
	var path := source.resource_path
	if not Bitmap.queued(path):
		var page := source.get_image()
		if page == null or page.is_empty():
			return true
		Bitmap.prepare_image(path, false, Rect2i(), _retouch.bind(SOLO_ORIGIN if solo else Vector2i.ZERO), page)
	elif Bitmap.ready_to_upload(path):
		if solo: raccoon()
		else: performers()
	return false

static func performers() -> Texture2D:
	if _group == null:
		_group = _prepare(GROUP, Vector2i.ZERO)
	return _group

static func raccoon() -> Texture2D:
	if _solo == null:
		_solo = _prepare(SOLO, SOLO_ORIGIN)
	return _solo

static func _prepare(source: Texture2D, origin: Vector2i) -> Texture2D:
	if Bitmap.queued(source.resource_path):
		return ImageTexture.create_from_image(Bitmap.take_image(source.resource_path, false))
	var page := source.get_image()
	if page == null or page.is_empty():
		return source
	_retouch(page, origin)
	return ImageTexture.create_from_image(page)

static func _retouch(page: Image, origin: Vector2i) -> Image:
	page.clear_mipmaps()
	# Trim the loose second stroke below the raised paw along the inside
	# edge of the old blue seam. Preserve the texture of the adjoining fur.
	for y in range(138, 174):
		var edge := 258.0 - (y - 138) * .94 - maxf(0.0, y - 161.0) * .70
		for x in range(floori(edge), 268):
			var p := Vector2i(x, y) - origin
			var ink := page.get_pixelv(p)
			ink.a *= clampf(edge - x, 0.0, 1.0)
			page.set_pixelv(p, ink)
	# Blue from the sky is trapped in the dark crayon rim. Remove only
	# the cool fringe, leaving warm paper, facial features and fur alone.
	for y in range(6, 263):
		for x in range(5, 268):
			var p := Vector2i(x, y) - origin
			var ink := page.get_pixelv(p)
			if ink.a == 0.0 or ink.b <= ink.r + .055:
				continue
			ink.a *= 1.0 - smoothstep(.34, .65, ink.b - ink.r)
			ink.g = minf(ink.g, ink.r)
			ink.b = ink.r * .95
			page.set_pixelv(p, ink)
	if origin == Vector2i.ZERO:
		# The cloud has its own leaf. Keep it off the moving tail and
		# remove the detached sliver of sky beside the dinosaur's belly.
		page.fill_rect(Rect2i(247, 743, 32, 30), Color.TRANSPARENT)
		for y in range(626, 668):
			for x in range(458, 600):
				var ink := page.get_pixel(x, y)
				if ink.b > ink.g - .09:
					ink.a *= 1.0 - smoothstep(.23, .46, ink.b)
					page.set_pixel(x, y, ink)
	page.fix_alpha_edges()
	page.generate_mipmaps()
	return null

extends RefCounted
## Generated derivative appearance only. Geometry and mass always come from the knife.
const ROWS := {"tomato": [0,0], "onion": [0,1], "carrot": [0,2], "potato": [0,3], "mushroom": [1,0], "eggplant": [1,1], "bell_pepper": [1,2], "bell_pepper_yellow": [1,2], "bell_pepper_lavender": [1,2], "bell_pepper_gold": [1,2], "bell_pepper_purple": [1,2], "bell_pepper_brown": [1,2], "bell_pepper_white": [1,2], "bell_pepper_orange": [1,2], "bell_pepper_green": [1,2], "cucumber": [1,3], "zucchini": [1,3]}
const SHEETS := ["res://modules/restaurant/assets/cut_states/roots.png", "res://modules/restaurant/assets/cut_states/vegetables.png"]
## Explicit alpha bounds: generated cells have uneven gutters and some cross grid lines.
const BOUNDS := [
	[[44,55,216,206],[330,82,166,158],[584,94,137,131],[821,71,166,173],[1094,106,120,119],[1311,86,162,157]],
	[[45,297,213,201],[331,322,168,157],[589,345,125,117],[825,314,157,170],[1098,339,114,124],[1332,324,151,153]],
	[[50,540,196,192],[334,566,150,139],[600,590,103,95],[819,552,161,164],[1097,574,117,122],[1317,562,165,159]],
	[[42,769,212,198],[334,799,158,144],[594,816,119,111],[824,796,153,154],[1099,816,110,115],[1321,794,165,154]],
	[[68,82,177,182],[324,105,166,156],[577,112,102,159],[825,122,148,132],[1096,139,135,116],[1364,164,101,101]],
	[[48,302,204,201],[326,331,168,158],[598,365,126,118],[846,337,132,144],[1113,359,128,126],[1375,384,98,101]],
	[[50,530,215,205],[327,562,186,171],[589,580,149,149],[856,583,134,152],[1132,598,113,136],[1346,612,107,113]],
	[[58,762,217,209],[337,784,186,174],[616,821,119,120],[860,819,134,139],[1130,826,127,132],[1369,845,123,113]]]
const PEPPER_COLORS := {"bell_pepper_lavender":"b55da9", "bell_pepper_gold":"efa923", "bell_pepper_purple":"5b254e", "bell_pepper_brown":"9a642d", "bell_pepper_white":"e7e5ca", "bell_pepper_orange":"df632d", "bell_pepper_green":"629531"}
static var _cache: Dictionary = {}
# The three slice variants are regions of just two fixed sheets. Keep their
# CPU pixels, never a reference to a live item, pan, or shader material.
static var _slice_pixels: Dictionary = {}
const PANTRY_ROWS := {"cheese":[0,0],"blue_cheese":[0,0],"bread":[1,0],"tofu":[2,0],"stinky_tofu":[2,0],"sausage":[0,1],"cabbage":[1,1],"corn":[2,1]}

# Extract cells from one CPU sheet. Reopening the board for another root
# vegetable must not read the full atlas back from the GPU each time.
const INTERIOR_SHEET := "res://modules/restaurant/assets/cut_states/flat_interiors.png"
static var _loading_interior := false

static func request_interior() -> void:
	if _loading_interior or _slice_pixels.has(INTERIOR_SHEET): return
	_loading_interior = ResourceLoader.load_threaded_request(INTERIOR_SHEET, "Texture2D") == OK

static func interior_pending() -> bool:
	return _loading_interior and ResourceLoader.load_threaded_get_status(INTERIOR_SHEET) == ResourceLoader.THREAD_LOAD_IN_PROGRESS

static func interior_sheet() -> Image:
	const source := INTERIOR_SHEET
	if not _slice_pixels.has(source):
		var sheet: Texture2D = ResourceLoader.load_threaded_get(source) if _loading_interior else load(source)
		_loading_interior = false
		var pixels := sheet.get_image()
		if pixels.is_compressed(): pixels.decompress()
		_slice_pixels[source] = pixels
	return _slice_pixels[source]

static func interior_texture(id: String) -> Texture2D:
	if PANTRY_ROWS.has(id):
		var key := "pantry:" + id
		if _cache.has(key): return _cache[key]
		var texture: Texture2D = load("res://modules/restaurant/assets/cut_states/pantry_interiors.png")
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		var cell := texture.get_size() / Vector2(3,2)
		atlas.region = Rect2(Vector2(PANTRY_ROWS[id][0],PANTRY_ROWS[id][1])*cell,cell)
		# Polygon UVs address a real texture rather than the whole atlas RID.
		_cache[key] = ImageTexture.create_from_image(atlas.get_image())
		return _cache[key]
	if not ROWS.has(id): return null
	var key := "interior:" + id
	if _cache.has(key): return _cache[key]
	var pixels := interior_sheet()
	var column: int = ROWS[id][1]
	var row: int = ROWS[id][0]
	var x := roundi(column * pixels.get_width() / 4.0)
	var y := roundi(row * pixels.get_height() / 2.0)
	var region := pixels.get_region(Rect2i(x, y, roundi((column + 1) * pixels.get_width() / 4.0) - x, roundi((row + 1) * pixels.get_height() / 2.0) - y))
	if PEPPER_COLORS.has(id):
		var target := Color(PEPPER_COLORS[id])
		for py in region.get_height():
			for px in region.get_width():
				var c := region.get_pixel(px, py)
				if c.s < 0.3: continue
				c.h = target.h
				c.s *= target.s
				c.v *= target.v
				region.set_pixel(px, py, c)
	var result := ImageTexture.create_from_image(region)
	_cache[key] = result
	return result

# Only a requested sheet may be in flight. Foreground cuts and shutdown
# consume the same request, including if Anne leaves during preparation.
static var _pending_slice := ""

static func finish_slice_load() -> void:
	if _pending_slice.is_empty(): return
	var path := _pending_slice
	var sheet := ResourceLoader.load_threaded_get(path) as Texture2D
	_pending_slice = ""
	if sheet != null:
		var pixels := sheet.get_image()
		if pixels != null and not pixels.is_empty(): _slice_pixels[path] = pixels

static func prepare_slice(id: String) -> bool:
	if not ROWS.has(id): return true
	var source: String = SHEETS[ROWS[id][0]]
	if _slice_pixels.has(source): return true
	if not _pending_slice.is_empty():
		if ResourceLoader.load_threaded_get_status(_pending_slice) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
		finish_slice_load()
		return true
	if ResourceLoader.load_threaded_request(source, "Texture2D") != OK: return true
	_pending_slice = source
	return false

static func texture(id: String, style: String, variant: int = 0) -> Texture2D:
	if not ROWS.has(id): return null
	var key := "%s_%s_%d" % [id, style, posmod(variant, 3)]
	if _cache.has(key): return _cache[key]
	var source: String = SHEETS[ROWS[id][0]]
	if _pending_slice == source: finish_slice_load()
	if not _slice_pixels.has(source):
		var sheet: Texture2D = load(source)
		if sheet == null: return null
		var decoded := sheet.get_image()
		if decoded == null or decoded.is_empty(): return null
		_slice_pixels[source] = decoded
	var sheet_image: Image = _slice_pixels[source]
	var column := posmod(variant, 3) + (3 if style == "dice" else 0)
	var box: Array = BOUNDS[ROWS[id][0] * 4 + ROWS[id][1]][column]
	var region := Rect2i(box[0]-2,box[1]-2,box[2]+4,box[3]+4)
	# Trim transparent gutters in memory; never modify the generated PNG or team art.
	var pixels := sheet_image.get_region(region)
	# Polygon2D uses pixel UVs on its texture RID; an AtlasTexture here samples
	# unrelated cells from the full sheet. Give every face its own runtime region.
	if PEPPER_COLORS.has(id):
		# Recolor the GENERATED yellow cut-face illustration only. Team whole-item
		# JPEGs remain untouched; pale ribs stay pale while pepper walls match skin.
		var target := Color(PEPPER_COLORS[id])
		for y in pixels.get_height():
			for x in pixels.get_width():
				var c := pixels.get_pixel(x, y)
				if c.a < 0.01 or c.s < 0.22: continue
				c.h = target.h
				c.s = target.s * c.s
				c.v = clampf(c.v * target.v / 0.93, 0.0, 1.0)
				pixels.set_pixel(x, y, c)
	var result := ImageTexture.create_from_image(pixels)
	_cache[key] = result
	return result

static func style_for(previous_axis: Vector2, next_axis: Vector2, previous_style: String) -> String:
	if previous_style == "dice": return "dice"
	return "dice" if previous_axis.length() > 0.1 and absf(previous_axis.normalized().dot(next_axis.normalized())) < 0.75 else "slice"

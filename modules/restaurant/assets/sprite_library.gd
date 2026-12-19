extends RefCounted
## Shared raster art adapter. Only presentation; ingredient IDs and physics stay unchanged.
static var _catalog: Array = []
static var _legacy_atlas_ids: Array = []
static var _cache: Dictionary = {}
static var _sheets: Dictionary = {}
const WHOLE := ["shrimp","mushroom","cheese","chicken","pork","beef","fish","tofu","potato","carrot","cucumber","corn","lotus_root","bread","sausage","salmon","watermelon","durian","century_egg","blue_cheese"]
static var _bounds: Dictionary = {}
static var _handdrawn: Dictionary = {}
static var _team_jpeg: Dictionary = {}
static var _supplementary: Dictionary = {}
static var _outlines: Dictionary = {}
static var _hit_pixels: Dictionary = {}
static var _hit_rects: Dictionary = {}
const MYSTERY := ["baseball_bat","computer_mouse","slipper","sock","perfume","doll","lipstick","rubber_duck","rock"]
# Physical silhouettes share a common 30 cm skillet reference. The body
# polygon, held artwork and countertop artwork all use this one scale.
static var _physical_scales: Dictionary = {}
static var _physical_definitions: Dictionary = {}
static var _support_rects: Dictionary = {}
static var prepared_enabled := true
static var _prepared: Dictionary = {}

# Register the larger painting on the original 58 x 94 canvas. Its painted
# centre is (476, 782), 17 px above and left of the 17x canvas centre.
# Keep one cached texture for the alpha mask, cut UVs and serving views.
const ONION_PAINT := "res://modules/restaurant/assets/onion_closeup.png"

static func _onion_closeup() -> Texture2D:
	var source := Bitmap.take_image(ONION_PAINT, false)
	if source == null: return null
	var pixels := Image.create_empty(986,1598,false,source.get_format())
	pixels.blit_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),Vector2i(17,17))
	pixels.shrink_x2()
	preload("res://scripts/rebuild/authored_bitmap.gd").prepare_mipmaps(pixels)
	return ImageTexture.create_from_image(pixels)

static func _prepared_texture(id: String) -> Texture2D:
	if not prepared_enabled: return null
	if _prepared.is_empty():
		const manifest := "res://modules/restaurant/assets/prepared_food_manifest.json"
		if not FileAccess.file_exists(manifest): return null
		_prepared = JSON.parse_string(FileAccess.get_file_as_string(manifest)).get("foods", {})
	if not _prepared.has(id): return null
	var key := "prepared:" + id
	if _cache.has(key): return _cache[key]
	var entry: Dictionary = _prepared[id]
	var b: Array = entry.support
	_support_rects[id] = Rect2(b[0],b[1],b[2],b[3])
	if id == "onion":
		var closeup := _onion_closeup()
		if closeup != null:
			_cache[key] = closeup
			return closeup
	var texture: Texture2D = load(entry.path)
	if texture == null: return null
	var pixels := texture.get_image()
	var result := texture
	if pixels != null and not pixels.is_empty():
		if pixels.is_compressed(): pixels.decompress()
		if id == "tomato": _clean_tomato_rim(pixels)
		if pixels.generate_mipmaps() == OK:
			var filtered := ImageTexture.create_from_image(pixels)
			if filtered != null: result = filtered
	_cache[key] = result
	return result

static func support_rect(id: String) -> Rect2:
	if _support_rects.has(id): return _support_rects[id]
	var texture := food(id)
	if texture == null: return Rect2(-39, -39, 78, 78)
	var pixels := texture.get_image()
	if pixels.is_compressed(): pixels.decompress()
	var mask := BitMap.new()
	mask.create_from_image_alpha(pixels, 0.15)
	var used := Rect2i(pixels.get_width(), pixels.get_height(), 0, 0)
	var left := pixels.get_width()
	var top := pixels.get_height()
	var right := -1
	var bottom := -1
	for y in pixels.get_height():
		for x in pixels.get_width():
			if not mask.get_bit(x, y): continue
			left = mini(left, x); right = maxi(right, x)
			top = mini(top, y); bottom = maxi(bottom, y)
	used = Rect2i(left, top, right-left+1, bottom-top+1)
	var fitted := fit(texture, Vector2.ZERO, Vector2(78, 78))
	var scale := fitted.size / texture.get_size()
	var result := Rect2(fitted.position + Vector2(used.position) * scale, Vector2(used.size) * scale)
	_support_rects[id] = result
	return result
# A light powder still comes in a full jar. Keep its artwork and collision together.
const CONTAINER_SCALES := {"cumin":1.16, "curry":1.16, "oil":1.55, "pepper":1.13, "salt":0.68, "sugar":0.63, "soy_sauce":0.78,
	"ketchup":0.88, "mayonnaise":0.97, "mustard":0.90, "chili_sauce":0.90, "vinegar":0.92}
const LONGEST_SIDE_PX := {
	"tomato":76.0, "carrot":84.0, "cucumber":99.0, "zucchini":99.0, "corn":92.0,
	"eggplant":88.0, "banana":88.0, "noodles":78.0,
	"cabbage":94.0, "lettuce":86.0, "pumpkin":108.0,
	"watermelon":116.0, "durian":115.0,
	"baseball_bat":143.0, "computer_mouse":62.0, "slipper":102.0,
	"sock":81.0, "paper":79.0, "resignation_letter":79.0,
	"toilet_paper":78.0, "toothpaste":69.0, "doll":85.0,
	"rock":79.0, "alarm_clock":71.0, "tennis_ball":45.0,
	"button":23.0, "eraser":33.0, "lipstick":43.0,
	"confetti":28.0, "sponge":44.0
}
# Truck slots use their supplied crop; other storage uses the recipe illustration.
static func art_id(definition: Dictionary) -> String:
	return str(definition.get("pickup_art", definition.get("id", "")))

static func displayed_scale(definition: Dictionary) -> Vector2:
	var size: Array = definition.get("pickup_scale", [])
	if size.size() == 2: return Vector2(size[0], size[1])
	return Vector2.ONE * physical_art_scale(art_id(definition))

static func physical_art_scale(id: String) -> float:
	if id.begins_with("truck/"): return 1.0
	# The artist's ten rack bottles are calibrated against their actual slots.
	if CONTAINER_SCALES.has(id): return float(CONTAINER_SCALES[id])
	if _physical_scales.has(id): return float(_physical_scales[id])
	if _physical_definitions.is_empty():
		for row in JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/ingredients.json")):
			_physical_definitions[str(row.id)] = row
	var definition: Dictionary = _physical_definitions.get(id, {})
	var mass_kg := maxf(0.015, float(definition.get("mass", 0.18)))
	# Cubic-root mass scales the longest visible side like a solid volume.
	# Long produce and irregular objects use measured silhouette overrides.
	var target_px := float(LONGEST_SIDE_PX.get(id, clampf(64.0 * pow(mass_kg / 0.18, 1.0 / 3.0), 35.0, 112.0)))
	var texture := food(id)
	var fit_size := fit(texture, Vector2.ZERO, Vector2(78, 78)).size if texture != null else Vector2(78, 78)
	var value := target_px / maxf(1.0, maxf(fit_size.x, fit_size.y))
	_physical_scales[id] = value
	return value
static func handdrawn_manifest() -> Dictionary:
	if _handdrawn.is_empty():
		_handdrawn = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/assets/handdrawn_manifest.json"))
	return _handdrawn

static func dispenser_geometry(id: String) -> Dictionary:
	return handdrawn_manifest().get(id, {})

static func handdrawn_food(id: String) -> Texture2D:
	var entry: Dictionary = handdrawn_manifest().get(id, {})
	if entry.is_empty(): return null
	var prepared := _prepared_texture(id)
	if prepared != null: return prepared
	var key := "handdrawn:" + id
	if _cache.has(key): return _cache[key]
	var source: Texture2D = load(entry.path)
	if source == null: return null
	var pixels := source.get_image()
	if pixels.is_compressed(): pixels.decompress()
	var b: Array = entry.bounds
	# Original file and interior brushwork stay intact. The user's later edge
	# cleanup permission only affects the display copy's narrow matte fringe.
	var region := pixels.get_region(Rect2i(b[0], b[1], b[2], b[3]))
	_clean_outline_fringe(region)
	_bleed_matte_edge(region)
	region.generate_mipmaps()
	var result := ImageTexture.create_from_image(region)
	_cache[key] = result
	return result

static func team_jpeg_manifest() -> Dictionary:
	if _team_jpeg.is_empty():
		_team_jpeg = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/assets/team_jpeg_manifest.json"))
	return _team_jpeg

# Native-pixel windows on the supplied black-backed sheets. Include the
# thumbnail's padding so the same UV still lands on the same piece of skin.
# The onion has its own transparent close-up. Keep geometry, slice weights
# and knife hits on the calibrated masks returned by food().
const PAINT_WINDOWS := {
	"carrot": Rect2i(492,160,393,408),
	"potato": Rect2i(216,257,140,148),
	"eggplant": Rect2i(452,256,98,197),
	"zucchini": Rect2i(536,403,111,133),
	"bell_pepper_yellow": Rect2i(530,302,172,196),
	"bell_pepper_gold": Rect2i(530,300,172,195),
	"bell_pepper_lavender": Rect2i(535,302,162,298),
	"bell_pepper_green": Rect2i(400,227,124,169),
	"bell_pepper_orange": Rect2i(397,227,130,155),
	"bell_pepper_white": Rect2i(530,302,173,226),
	"bell_pepper_brown": Rect2i(532,302,170,203),
	"bell_pepper_purple": Rect2i(530,302,175,236),
}

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")

# On the orange pepper, red JPEG bleed extends beyond the one-pixel
# black matte. Use a red skin sample opposite the backing, never the
# brightest neighbour (which can be a glint or the green stem).
static func _orange_pepper_edge(raw: PackedByteArray, data: PackedByteArray, row: int, offsets: PackedInt32Array) -> void:
	for i in range(row * 2, raw.size() - row * 2, 4):
		if data[i+3] == 0 or raw[i] <= raw[i+1] or raw[i] >= 205: continue
		if i % row < 8 or i % row >= row - 8: continue
		var skin := i
		var contrast := 0
		for step in offsets:
			var outer: int = i - 2 * step
			if maxi(raw[outer],maxi(raw[outer+1],raw[outer+2])) > 56: continue
			var inner: int = i + 2 * step
			if raw[inner] < 138 or raw[inner] - raw[inner+1] < 75: continue
			var difference: int = raw[inner] - raw[outer]
			if difference > contrast:
				contrast = difference
				skin = inner
		if skin == i: continue
		var coverage := float(raw[i]) / raw[skin]
		data[i+3] = mini(data[i+3], roundi(255.0 * smoothstep(.26, .81, coverage)))
		var keep := smoothstep(.85, 1.0, coverage)
		for channel in 3:
			data[i+channel] = roundi(lerpf(raw[skin+channel], raw[i+channel], keep))

static func _recover_coverage(crop: Image, guide: Image, id: String) -> void:
	var size := crop.get_size()
	crop.convert(Image.FORMAT_RGBA8)
	# Recover coverage from the black matte, relative to the local paint.
	# A single luminance cutoff would eat purple shadows and leave a dark
	# outline on the pale vegetables. The old alpha also rejects JPEG specks.
	if guide.is_compressed() and guide.decompress() != OK: return
	guide.clear_mipmaps()
	guide.convert(Image.FORMAT_RGBA8)
	guide.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
	var ref := guide.get_data()
	var raw := crop.get_data()
	var data := raw.duplicate()
	var row := size.x * 4
	var adjacent := PackedInt32Array([-4,4,-row,row,-row-4,-row+4,row-4,row+4])
	for i in range(0, data.size(), 4):
		var peak := maxi(raw[i],maxi(raw[i+1],raw[i+2]))
		if peak < 24 or (ref[i+3] < 8 and peak < 85):
			data[i+3] = 0
			continue
		if ref[i+3] >= 245 and peak > 110: continue
		# JPEG ringing can be inside the soft guide. Distinguish it from
		# real dark pigment by looking for an adjacent bit of backing.
		var edge := ref[i+3] < 245
		var inside := i
		var brightest := peak
		# Look beyond a one-pixel JPEG fringe only if the first ring
		# is all dark. Never brighten an interior shadow.
		for radius in range(1,3):
			if radius == 2 and (not edge or brightest >= 120 or peak >= 85): break
			for offset in adjacent:
				var n: int = i + radius * offset
				if n < 0 or n >= raw.size(): continue
				var level := maxi(raw[n],maxi(raw[n+1],raw[n+2]))
				if radius == 1 and level < 24: edge = true
				if level > brightest:
					brightest = level
					inside = n
		if not edge: continue
		var coverage := float(peak) / maxf(68.0,brightest)
		data[i+3] = roundi(255.0 * smoothstep(.20,.85,coverage))
		var pigment := smoothstep(.45,1.0,coverage)
		for channel in 3:
			data[i+channel] = roundi(lerpf(raw[inside+channel],raw[i+channel],pigment))
	if id == "bell_pepper_orange":
		_orange_pepper_edge(raw,data,row,adjacent)
	crop.set_data(size.x,size.y,false,Image.FORMAT_RGBA8,data)

static func surface_paint(id: String, mask: Texture2D) -> Texture2D:
	if not prepared_enabled or not PAINT_WINDOWS.has(id): return mask
	var key := "paint:" + id
	if _cache.has(key): return _cache[key]
	var entry: Dictionary = team_jpeg_manifest().get(id, {})
	var path := str(entry.get("path", ""))
	if path.is_empty(): return mask
	var box: Rect2i = PAINT_WINDOWS[id]
	# Standalone kitchens may bypass the street's stock preparation.
	var process := Callable() if Bitmap.queued("%s|%s" % [path,box]) else _recover_coverage.bind(mask.get_image(),id)
	var crop := Bitmap.take_prepared(path,true,box,process).pixels
	if crop == null or crop.is_empty() or crop.detect_alpha() == Image.ALPHA_NONE: return mask
	var paint := ImageTexture.create_from_image(crop)
	_cache[key] = paint
	return paint

static func team_jpeg_food(id: String) -> Texture2D:
	var entry: Dictionary = team_jpeg_manifest().get(id, {})
	if entry.is_empty(): return null
	var prepared := _prepared_texture(id)
	if prepared != null: return prepared
	var key := "team_jpeg:" + id
	if _cache.has(key): return _cache[key]
	var source: Texture2D = load(entry.path) if ResourceLoader.exists(entry.path) else null
	var pixels := source.get_image() if source != null else Image.load_from_file(entry.path)
	if pixels == null or pixels.is_empty(): return null
	if pixels.is_compressed(): pixels.decompress()
	pixels.convert(Image.FORMAT_RGBA8)
	# The supplied originals are opaque JPEGs on black. Leave source files byte-identical;
	# derive downsampled alpha in memory for every presentation and collision path.
	var scale := minf(1.0, 768.0 / maxf(pixels.get_width(), pixels.get_height()))
	pixels.resize(maxi(1, roundi(pixels.get_width() * scale)), maxi(1, roundi(pixels.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	var width := pixels.get_width()
	var height := pixels.get_height()
	var rows := PackedInt32Array()
	var columns := PackedInt32Array()
	rows.resize(height)
	columns.resize(width)
	for y in height:
		for x in width:
			var c := pixels.get_pixel(x, y)
			if maxf(c.r, maxf(c.g, c.b)) > 0.16:
				rows[y] += 1
				columns[x] += 1
	var left := width
	var right := -1
	var top := height
	var bottom := -1
	for x in width:
		if columns[x] >= 3:
			left = mini(left, x)
			right = x
	for y in height:
		if rows[y] >= 3:
			top = mini(top, y)
			bottom = y
	if right < left or bottom < top: return null
	var box := Rect2i(maxi(0, left - 5), maxi(0, top - 5), mini(width - maxi(0, left - 5), right - left + 11), mini(height - maxi(0, top - 5), bottom - top + 11))
	var region := pixels.get_region(box)
	for y in region.get_height():
		for x in region.get_width():
			var c := region.get_pixel(x, y)
			var brightness := maxf(c.r, maxf(c.g, c.b))
			c.a = smoothstep(0.025, 0.125, brightness)
			if c.a < 0.015: c.a = 0.0
			region.set_pixel(x, y, c)
	_clean_outline_fringe(region)
	_bleed_matte_edge(region)
	region.generate_mipmaps()
	var result := ImageTexture.create_from_image(region)
	_cache[key] = result
	return result

static func supplementary_food(id: String) -> Texture2D:
	if _supplementary.is_empty():
		_supplementary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/assets/supplementary_manifest.json"))
	var entry: Dictionary = _supplementary.get(id, {})
	if entry.is_empty(): return null
	var prepared := _prepared_texture(id)
	if prepared != null: return prepared
	var key := "supplementary:" + id
	if _cache.has(key): return _cache[key]
	var source: Texture2D = load(entry.path) if ResourceLoader.exists(entry.path) else null
	var sheet := source.get_image() if source != null else Image.load_from_file(entry.path)
	if sheet == null or sheet.is_empty(): return null
	if sheet.is_compressed(): sheet.decompress()
	var bounds: Array = entry.region
	var pixels := sheet.get_region(Rect2i(bounds[0], bounds[1], bounds[2], bounds[3]))
	_remove_atlas_gutter(pixels)
	_clean_outline_fringe(pixels)
	_bleed_matte_edge(pixels)
	pixels.generate_mipmaps()
	var result := ImageTexture.create_from_image(pixels)
	_cache[key] = result
	return result

static func _remove_atlas_gutter(pixels: Image) -> void:
	# Generated atlas cells can contain a few pixels from a neighbouring cell.
	# Never apply this component filter to the artists' multi-part originals.
	var mask := BitMap.new()
	mask.create_from_image_alpha(pixels, 0.08)
	var polygons := mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, pixels.get_size()), 0.8)
	var largest := 0.0
	var areas: Array[float] = []
	for polygon in polygons:
		var area := 0.0
		for i in polygon.size(): area += polygon[i].cross(polygon[(i+1)%polygon.size()])
		areas.append(absf(area))
		largest = maxf(largest, absf(area))
	if largest <= 0.0: return
	var keep: Array[PackedVector2Array] = []
	for i in polygons.size():
		if areas[i] < largest * 0.12: continue
		var expanded := Geometry2D.offset_polygon(polygons[i], 2.0)
		keep.append_array(expanded)
	for y in pixels.get_height():
		for x in pixels.get_width():
			var c := pixels.get_pixel(x,y)
			if c.a <= 0.0: continue
			var inside := false
			for polygon in keep:
				if Geometry2D.is_point_in_polygon(Vector2(x,y), polygon): inside = true; break
			if not inside: c.a = 0.0; pixels.set_pixel(x,y,c)

# The tomato's pale backing extends several pixels into the opaque skin.
# Sample only the outer band. Keep the original silhouette, stalk and glints.
static func _clean_tomato_rim(image: Image) -> void:
	var source := image.duplicate() as Image
	var size := source.get_size()
	var centre := Vector2(size)*.5
	for y in size.y:
		for x in size.x:
			var at := Vector2i(x,y)
			var pixel := source.get_pixelv(at)
			if pixel.a <= .001 or pixel.b < .32 or pixel.g > pixel.r + .02: continue
			var inward := (centre-Vector2(at)).normalized()
			var outside := at-Vector2i((inward*7.0).round())
			if Rect2i(Vector2i.ZERO,size).has_point(outside) and source.get_pixelv(outside).a > .97: continue
			var sample_at := at+Vector2i((inward*8.0).round())
			var skin := source.get_pixelv(sample_at)
			if at.y < size.y*.22 and (skin.r < .8 or skin.r-skin.g < .24):
				# Sample neighbouring red skin instead of extending a green leaf.
				for dx in [-6,6,-12,12,-18,18]:
					var near_at := sample_at+Vector2i(dx,0)
					if near_at.x<0 or near_at.x>=size.x: continue
					var nearby := source.get_pixelv(near_at)
					if nearby.r > .8 and nearby.r-nearby.g > .24 and nearby.a>.97:
						skin = nearby
						break
			if skin.a < .94 or skin.b >= pixel.b or skin.r <= skin.g: continue
			skin.a = pixel.a
			image.set_pixelv(at,skin)
	_round_tomato_edge(image)
	image.fix_alpha_edges()

# Smooth only the silhouette of the supplied sprite. Average neighbouring
# radii, not the paint, so the stem, brush marks and highlight stay sharp.
static func _round_tomato_edge(image:Image) -> void:
	const COUNT := 96
	var center := Vector2(image.get_size())*.5
	var radii := PackedFloat32Array()
	for i in COUNT:
		var ray := Vector2.from_angle(TAU*i/COUNT)
		var r := 0.0
		while r<maxf(center.x,center.y):
			var at := Vector2i(center+ray*r)
			if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(at) or image.get_pixelv(at).a<.5: break
			r += .5
		if r<center.y*.6: return
		radii.append(r)
	var rounded := PackedFloat32Array()
	for i in COUNT:
		var total := 0.0
		for k in range(-6,7):
			total += radii[posmod(i+k,COUNT)]*(7-absi(k))
		rounded.append(clampf(total/49.0,radii[i]-5.0,radii[i]+4.0))
	for y in image.get_height():
		for x in image.get_width():
			var v := Vector2(x+.5,y+.5)-center
			var dist := v.length()
			if dist<center.y*.58: continue
			var sample := fposmod(v.angle()/TAU,1.0)*COUNT
			var j := floori(sample)
			var edge := lerpf(rounded[j%COUNT],rounded[(j+1)%COUNT],sample-j)
			var col := image.get_pixel(x,y)
			if dist<edge-6.0 or (dist>edge+1 and col.a==0.0): continue
			# Keep the original point of the small green calyx.
			if col.g>col.r and y<center.y*.4: continue
			var cover := smoothstep(-.85,.85,edge-dist)
			if cover>0:
				# A partly opaque original matte can leave a broken dark seam
				# just inside the newly rounded edge in the magnified board view.
				var inner := image.get_pixelv(Vector2i(center+v.normalized()*(edge-8.0)))
				if inner.a>.95 and inner.r>inner.g:
					col = col.lerp(inner,1.0 if col.a<.96 else smoothstep(-6.0,-2.0,dist-edge))
			col.a = cover
			image.set_pixel(x,y,col)

static func supplied_tomato_food() -> Texture2D:
	var prepared := _prepared_texture("tomato")
	if prepared != null: return prepared
	const path := "res://modules/restaurant/assets/derived/tomato.png"
	if _cache.has("supplied:tomato"): return _cache["supplied:tomato"]
	var source: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if source == null:
		var pixels := Image.load_from_file(path)
		if pixels == null or pixels.is_empty(): return null
		source = ImageTexture.create_from_image(pixels)
	var display := source.get_image()
	if display.is_compressed(): display.decompress()
	_clean_tomato_rim(display)
	display.generate_mipmaps()
	var result := ImageTexture.create_from_image(display)
	_cache["supplied:tomato"] = result
	return result

static func _clean_outline_fringe(pixels: Image) -> void:
	# Repair only achromatic black/white pixels on the outermost pixel ring.
	# Interior lines, pale flesh and the artists' coloured outline remain intact.
	var original := pixels.duplicate() as Image
	var size := original.get_size()
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var color := original.get_pixel(x, y)
			if color.a < 0.02: continue
			var light := color.get_luminance()
			if light > 0.15 and light < 0.87: continue
			if maxf(color.r, maxf(color.g, color.b)) - minf(color.r, minf(color.g, color.b)) > 0.12: continue
			var edge := false
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if original.get_pixelv(Vector2i(x,y) + d).a < 0.02: edge = true
			if not edge: continue
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p: Vector2i = Vector2i(x,y) + d * 2
				if p.x < 1 or p.y < 1 or p.x >= size.x-1 or p.y >= size.y-1: continue
				var pigment := original.get_pixelv(p)
				if pigment.a < 0.98 or absf(pigment.get_luminance()-light) < 0.12: continue
				var solid := true
				for n in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if original.get_pixelv(p+n).a < 0.9: solid = false
				if not solid: continue
				pigment.a = color.a
				pixels.set_pixel(x,y,pigment)
				break

static func _bleed_matte_edge(pixels: Image) -> void:
	# Runtime decontamination only: retain alpha, opaque brushwork and archived
	# originals. Matte RGB at an antialiased edge must not be multiplied twice.
	var original := pixels.duplicate() as Image
	var near_solid := BitMap.new()
	near_solid.create_from_image_alpha(original, 0.98)
	near_solid.grow_mask(3, Rect2i(Vector2i.ZERO, original.get_size()))
	for y in pixels.get_height():
		for x in pixels.get_width():
			if not near_solid.get_bit(x, y): continue
			var edge := original.get_pixel(x, y)
			if edge.a >= 0.98: continue
			var best := INF
			var pigment := edge
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var distance := float(dx * dx + dy * dy)
					if distance >= best: continue
					var p := Vector2i(x + dx, y + dy)
					if p.x < 0 or p.y < 0 or p.x >= pixels.get_width() or p.y >= pixels.get_height(): continue
					var inside := original.get_pixelv(p)
					if inside.a < 0.98: continue
					best = distance
					pigment = inside
			pigment.a = edge.a
			pixels.set_pixel(x, y, pigment)

static var _portion_samples: Dictionary = {}

# Share one readback for hit testing and portion weights. Prepare the
# small sample grid when the board opens, before the first knife stroke.
static func prepare_cut(id:String) -> void:
	if _portion_samples.has(id): return
	var texture := food(id)
	if texture == null: return
	var art := _hit_image(id,texture).duplicate() as Image
	var original_rect:Rect2 = _hit_rects[id]
	var native_size := Vector2(art.get_size())
	var sample_size := Vector2i((native_size * minf(1.0,96.0/maxf(native_size.x,native_size.y))).round())
	art.resize(maxi(1,sample_size.x),maxi(1,sample_size.y),Image.INTERPOLATE_BILINEAR)
	var samples := PackedVector3Array()
	var physical_scale := physical_art_scale(id)
	for y in art.get_height():
		for x in art.get_width():
			var alpha := art.get_pixel(x,y).a
			if alpha < .08: continue
			var uv := (Vector2(x,y)+Vector2(.5,.5))/Vector2(art.get_size())
			var position := (original_rect.position+original_rect.size*uv)*physical_scale
			samples.append(Vector3(position.x,position.y,alpha))
	_portion_samples[id] = samples

static func cut_ratio(id: String, polygon: PackedVector2Array, offset: Vector2, normal: Vector2, distance: float, size_ratio := Vector2.ONE) -> float:
	# Convex collision support includes air between stems and the hollow of a curved item.
	# Estimate each piece's material from the actual source alpha within the parent slice.
	prepare_cut(id)
	if not _portion_samples.has(id): return NAN
	var positive := 0.0
	var total := 0.0
	var intersects_paint := false
	for sample: Vector3 in _portion_samples[id]:
		var p := Vector2(sample.x,sample.y)*size_ratio+offset
		if not Geometry2D.is_point_in_polygon(p,polygon): continue
		var side := p.dot(normal)-distance
		intersects_paint = intersects_paint or absf(side) < 1.5
		if side >= 0: positive += sample.z
		total += sample.z
	if not intersects_paint or total <= .01: return -1.0
	return positive/total

static func body_outline(id: String) -> PackedVector2Array:
	if _outlines.has(id): return _outlines[id]
	var texture := food(id)
	if texture == null: return PackedVector2Array()
	var mask := BitMap.new()
	var pixels := texture.get_image()
	if pixels.is_compressed(): pixels.decompress()
	mask.create_from_image_alpha(pixels, 0.1)
	var points := PackedVector2Array()
	var rect := fit(texture, Vector2.ZERO, Vector2(78, 78))
	for polygon in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, mask.get_size()), 1.0):
		for point in polygon:
			points.append((rect.position + point / texture.get_size() * rect.size) * physical_art_scale(id))
	# Stable convex support approximation, sharing the rendered art's coordinates.
	var hull := Geometry2D.convex_hull(points)
	if hull.size() > 1 and hull[0].is_equal_approx(hull[-1]): hull.remove_at(hull.size() - 1)
	_outlines[id] = hull
	return hull

static func authored_alpha_at(id: String, body_point: Vector2) -> float:
	return alpha_at(id, body_point / physical_art_scale(id))

static func alpha_at(id: String, art_point: Vector2) -> float:
	if not art_point.is_finite(): return 0.0
	# Cut faces sample the same two sides along every edge. The texture
	# and its fitted rectangle are invariant throughout these lookups.
	if not _hit_pixels.has(id):
		var texture := food(id)
		if texture == null: return 0.0
		_hit_image(id,texture)
	var rect:Rect2 = _hit_rects[id]
	var uv := (art_point - rect.position) / rect.size
	if uv.x < 0 or uv.y < 0 or uv.x >= 1 or uv.y >= 1: return 0.0
	var sampled:Image = _hit_pixels[id]
	return sampled.get_pixelv(Vector2i(uv * Vector2(sampled.get_size()))).a

static func _hit_image(id:String,texture:Texture2D) -> Image:
	if not _hit_pixels.has(id):
		var pixels := texture.get_image()
		if pixels.is_compressed(): pixels.decompress()
		_hit_rects[id] = fit(texture,Vector2.ZERO,Vector2(78,78))
		_hit_pixels[id] = pixels
	return _hit_pixels[id]

const TruckArt = preload("res://modules/restaurant/assets/truck_art.gd")

# The same 23 cupboard images are re-used across shifts. Sample the alpha
# once, off the mounting frame, with the exact texture used for the button.
static var _truck_masks: Dictionary = {}

static func truck_mask(art: Texture2D) -> BitMap:
	if not _truck_masks.has(art):
		var mask := BitMap.new()
		mask.create_from_image_alpha(art.get_image(), .10)
		_truck_masks[art] = mask
	return _truck_masks[art]

# Use the actual shelf and spice order at the counter. Warm the same
# Texture2Ds the player picks up rather than a separate preview atlas.
const FIRST_SHELF := ["carrot","mushroom","tomato","egg","potato","cucumber","zucchini","onion","eggplant","tofu","cheese","shrimp"]
const RACK := ["oil","soy_sauce","sesame_oil","vinegar","honey","salt","pepper","sugar","cumin","curry","ketchup","mayonnaise","mustard","chili_sauce"]

static func prepare_truck_stock(tree: SceneTree) -> void:
	# Decode while the first shelf is being prepared. Imported textures stay
	# on the resource queue. Only the loose onion PNG goes to the image worker.
	const Cuts = preload("res://modules/restaurant/assets/cut_state_library.gd")
	Cuts.request_interior()
	if prepared_enabled and not _cache.has("prepared:onion") and FileAccess.file_exists(ONION_PAINT):
		Bitmap.prepare_image(ONION_PAINT, false)
	var started := Time.get_ticks_usec()
	# Decode the supplied sheets while the cupboards are opening. A worker
	# only handles private CPU images. Never read back a texture on a worker.
	var pending: Array[String] = []
	var imported: Array[String] = []
	for id: String in PAINT_WINDOWS:
		if not prepared_enabled or _cache.has("paint:" + id): continue
		var path: String = team_jpeg_manifest()[id].path
		# A stock export can have only imported textures. Start those loads
		# on the resource queue. No texture readback inside our image jobs.
		if not FileAccess.file_exists(path):
			if id in FIRST_SHELF and ResourceLoader.exists(path,"Texture2D"):
				if ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
					imported.append(id)
			continue
		var mask := food(id)
		if mask == null: continue
		Bitmap.prepare_image(path,true,PAINT_WINDOWS[id],_recover_coverage.bind(mask.get_image(),id))
		pending.append(id)
		if Time.get_ticks_usec() - started >= 4000:
			await tree.process_frame
			started = Time.get_ticks_usec()
	for id: String in TruckArt.parts():
		var art := food(id)
		if art == null: art = TruckArt.texture(id)
		truck_mask(art)
		if Time.get_ticks_usec() - started >= 4000:
			await tree.process_frame
			started = Time.get_ticks_usec()
	for id: String in RACK + FIRST_SHELF:
		if id == "onion":
			while Bitmap.preparing(ONION_PAINT): await tree.process_frame
		food(id)
		if Time.get_ticks_usec() - started >= 4000:
			await tree.process_frame
			started = Time.get_ticks_usec()
	for id in imported:
		var path: String = team_jpeg_manifest()[id].path
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var texture := ResourceLoader.load_threaded_get(path) as Texture2D
		if texture == null or _cache.has("paint:" + id): continue
		var source := texture.get_image()
		if source == null or source.is_empty(): continue
		if source.is_compressed() and source.decompress() != OK: continue
		var mask := food(id)
		if not mask: continue
		Bitmap.prepare_image(path,true,PAINT_WINDOWS[id],_recover_coverage.bind(mask.get_image(),id),source)
		pending.append(id)
		if Time.get_ticks_usec() - started >= 4000:
			await tree.process_frame
			started = Time.get_ticks_usec()
	for id in pending:
		var path: String = team_jpeg_manifest()[id].path
		while Bitmap.preparing(path, PAINT_WINDOWS[id]): await tree.process_frame
		surface_paint(id,food(id))
		if Time.get_ticks_usec() - started >= 4000:
			await tree.process_frame
			started = Time.get_ticks_usec()
	await tree.process_frame
	while Cuts.interior_pending(): await tree.process_frame
	Cuts.interior_sheet()
	# Warm the three shared serving textures before they are picked up.
	for index in [1, 4, 5]:
		gear(index)
		if Time.get_ticks_usec() - started >= 4000:
			await tree.process_frame
			started = Time.get_ticks_usec()

static func food(id: String) -> Texture2D:
	if id.begins_with("truck/"): return TruckArt.texture(id.trim_prefix("truck/"))
	if id == "tennis_ball": return TruckArt.texture(id)
	# Existing Solmere procurement art, shared by the street and the real kitchen.
	if id in ["herbs", "sea_beans", "star_salt"]:
		return load("res://modules/restaurant/assets/procurement/%s.png" % id)
	# Keep the supplied tomato intact on disk. The cached texture has a cleaned edge.
	# This shared source reaches storage, bodies, plating, photographs and pages.
	if id == "tomato": return supplied_tomato_food()
	var authored := handdrawn_food(id)
	if authored != null: return authored
	var team_source := team_jpeg_food(id)
	if team_source != null: return team_source
	var new_art := supplementary_food(id)
	if new_art != null: return new_art
	if id in MYSTERY and id != "sock":
		var painted := _prepared_texture(id)
		if painted != null: return painted
		return mapped_sprite("odd_objects", str(MYSTERY.find(id)))
	# The original atlas has a fixed authored order. Catalog additions and
	# removals must never shift another ingredient onto the wrong painting.
	if _legacy_atlas_ids.is_empty():
		_legacy_atlas_ids = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/assets/legacy_food_atlas_ids.json"))
	var index := _legacy_atlas_ids.find(id)
	if index < 0: return null
	var sheet := index/20+1
	var item := index%20
	if WHOLE.has(id):
		sheet = 5
		item = WHOLE.find(id)
	var key := "%d:%d" % [sheet,item]
	if _cache.has(key): return _cache[key]
	if _bounds.is_empty(): _bounds = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/assets/food_bounds.json"))
	if not _bounds.has(key): return null
	var values: Array = _bounds[key]
	var path := "res://modules/restaurant/assets/food_atlas_%d.png" % sheet
	if not ResourceLoader.exists(path): return null
	var texture := prepared_region(path,Rect2i(values[0],values[1],values[2],values[3]))
	_cache[key] = texture
	return texture

static func prepared_region(path: String,rect: Rect2i) -> Texture2D:
	# All consumers receive the same alpha-bearing texture, including photographs,
	# clipped physical slices and authoring stickers. Never rely on a scene shader.
	var key := path+str(rect)
	if _cache.has(key): return _cache[key]
	var texture: Texture2D = load(path)
	var pixels := texture.get_image()
	if pixels.is_compressed(): pixels.decompress()
	pixels = pixels.get_region(rect)
	pixels.convert(Image.FORMAT_RGBA8)
	var magenta := false
	var cyan := false
	var native_alpha := pixels.detect_alpha()!=Image.ALPHA_NONE
	for corner in [Vector2i.ZERO,Vector2i(pixels.get_width()-1,0),Vector2i(0,pixels.get_height()-1)]:
		var c := pixels.get_pixelv(corner)
		if c.r>0.8 and c.b>0.8 and c.g<0.25: magenta = true
		if c.g>0.8 and c.b>0.8 and c.r<0.25: cyan = true
	for y in pixels.get_height():
		for x in pixels.get_width():
			var c := pixels.get_pixel(x,y)
			if native_alpha:
				pass
			elif cyan:
				var amount := clampf(minf(c.g,c.b)-c.r,0,1)
				if amount>0.04:
					c.a*=1-amount
					if c.a>0.01:
						c.g=clampf((c.g-amount)/c.a,0,1)
						c.b=clampf((c.b-amount)/c.a,0,1)
						c.r=clampf(c.r/c.a,0,1)
			elif magenta:
				var key_amount := minf(c.r,c.b)-c.g
				if key_amount > 0.04:
					c.a *= 1.0-clampf(key_amount,0,1)
					if c.a>0.01:
						c.r = clampf((c.r-(1-c.a))/c.a,0,1)
						c.b = clampf((c.b-(1-c.a))/c.a,0,1)
						c.g = clampf(c.g/c.a,0,1)
			else:
				# Compatibility for retired checker-matte atlases during an import.
				if maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))<0.055 and c.get_luminance()>0.48: c.a=0
			# Quantized near-transparent atlas matte must not tint a rectangular
			# area behind the ingredient on bright countertops or photographs.
			if c.a<0.05: c=Color.TRANSPARENT
			pixels.set_pixel(x,y,c)
	var result := ImageTexture.create_from_image(pixels)
	_cache[key] = result
	return result

# Match the plate surface and the wooden tool heads to the working projection.
# Both hit masks and the visible tools come from these same transparent cutouts.
const TABLEWARE := {
	1: ["ceramic", Vector2i(362,250)],
	4: ["turner", Vector2i(425,124)],
	5: ["spoon", Vector2i(426,111)],
}

static func gear(index: int) -> Texture2D:
	if TABLEWARE.has(index):
		var key := "tableware:" + str(index)
		if not _cache.has(key):
			var path := "res://modules/restaurant/assets/counter_objects/%s.png" % TABLEWARE[index][0]
			var texture: Texture2D = load(path)
			var pixels := texture.get_image()
			if pixels.is_compressed(): pixels.decompress()
			var footprint: Vector2i = TABLEWARE[index][1]
			pixels.resize(footprint.x, footprint.y, Image.INTERPOLATE_LANCZOS)
			pixels.generate_mipmaps()
			_cache[key] = ImageTexture.create_from_image(pixels)
		return _cache[key]
	var id: String = {2:"board",3:"spatula",6:"knife"}.get(index,"")
	if not id.is_empty():return TruckArt.texture(id)
	return mapped_sprite("kitchen_props",str(index))

static func guest(id: String) -> Texture2D:
	var ids := ["lin","jiao","chen","qi","mei","xu","tao","mo","zhou"]
	return mapped_sprite("customers",str(maxi(0,ids.find(id))))

static func mapped_sprite(atlas: String, id: String) -> Texture2D:
	var path := "res://modules/restaurant/assets/"+atlas
	if not ResourceLoader.exists(path+".png") or not FileAccess.file_exists(path+".json"): return null
	var bounds = JSON.parse_string(FileAccess.get_file_as_string(path+".json"))
	if not bounds is Dictionary or not bounds.has(id): return null
	var r: Array = bounds[id]
	return prepared_region(path+".png",Rect2i(r[0],r[1],r[2],r[3]))

static func tile(path: String,index: int,grid: Vector2i) -> Texture2D:
	var key := path+":"+str(index)
	if _cache.has(key): return _cache[key]
	if not ResourceLoader.exists(path): return null
	if not _sheets.has(path):
		var texture: Texture2D = load(path)
		var image := texture.get_image()
		if image.is_compressed(): image.decompress()
		_sheets[path] = {"texture":texture,"image":image}
	var sheet: Dictionary = _sheets[path]
	var dimensions: Vector2i = sheet.image.get_size()
	var cell := Vector2i(dimensions.x/grid.x,dimensions.y/grid.y)
	var region := Rect2i(Vector2i(index%grid.x,index/grid.x)*cell,cell)
	var pixels: Image = sheet.image.get_region(region)
	var bounds := pixels.get_used_rect()
	if not bounds.has_area(): return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet.texture
	atlas.region = Rect2(region.position+bounds.position,bounds.size)
	atlas.filter_clip = true
	_cache[key] = atlas
	return atlas

static func fit(texture: Texture2D,center: Vector2,maximum: Vector2) -> Rect2:
	var dimensions := texture.get_size()
	var factor := minf(maximum.x/dimensions.x,maximum.y/dimensions.y)
	return Rect2(center-dimensions*factor/2,dimensions*factor)

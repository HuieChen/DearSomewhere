extends RefCounted
## Exact supplied PNGs; atlas bounds omit only distant paint marks.
const MANIFEST = "res://assets/authoring/cast_20261119/provenance.json"
const PORTRAITS = {"Mossner":"mossner_portrait", "Monssner":"mossner_portrait", "周晓六":"zhou_portrait", "Xiaoliu":"zhou_portrait", "宇星晴":"yu_portrait", "Yu Xingqing":"yu_portrait", "BEETMAN":"beetman_portrait", "南星":"nanxing_smile", "尘缘":"chenyuan_portrait", "夏透明":"xia_portrait"}
const CHIBIS = {"周晓六":"zhou_chibi", "宇星晴":"yu_chibi", "BEETMAN":"beetman_chibi", "南星":"nanxing_world"}
const SPEAKER_ALIASES = {"Xiaoliu":"周晓六", "Yu Xingqing":"宇星晴", "Nanxing":"南星", "Chenyuan":"尘缘", "Xia Touming":"夏透明", "TarotGuest":"夏透明"}
static var entries:Dictionary = {}
static var cache:Dictionary = {}

static func portrait_key(speaker:String)->String:
	var name:String=SPEAKER_ALIASES.get(speaker,speaker)
	return "supplied/"+str(PORTRAITS[name]) if PORTRAITS.has(name) else ""

static func _asset(key:String)->Dictionary:
	if entries.is_empty():
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		entries=data.assets
	return entries.get(key,{})

static func chibi_texture(speaker:String)->Texture2D:
	var name:String=SPEAKER_ALIASES.get(speaker,speaker)
	var entry:=_asset(CHIBIS.get(name,""))
	if entry.is_empty():return null
	var area:Array=entry.region
	return world_texture(entry.path,Rect2i(area[0],area[1],area[2],area[3]))

static func prepare_portrait(key:String)->void:
	var entry:=_asset(key)
	if not entry.is_empty() and not cache.has(key):
		preload("res://scripts/rebuild/authored_bitmap.gd").prepare_image(str(entry.path),entry.get("matte")!="connected_white")

static func texture(key:String)->Texture2D:
	key=key.trim_prefix("supplied/")
	if cache.has(key):return cache[key]
	var entry:=_asset(key)
	if entry.is_empty():return null
	var pixels:=preload("res://scripts/rebuild/authored_bitmap.gd").take_image(str(entry.path),entry.get("matte")!="connected_white")
	if pixels==null:return null
	var r: Array = entry.region
	var bounds := Rect2i(r[0], r[1], r[2], r[3])
	if entry.get("matte") == "connected_white":
		pixels = pixels.get_region(bounds)
		pixels.resize(480, roundi(480.0 * pixels.get_height() / pixels.get_width()), Image.INTERPOLATE_LANCZOS)
		_clear_exterior_paper(pixels)
		bounds = pixels.get_used_rect()
		pixels.generate_mipmaps()
	var atlas := AtlasTexture.new()
	atlas.atlas = ImageTexture.create_from_image(pixels)
	atlas.region = Rect2(bounds)
	atlas.filter_clip = true
	cache[key]=atlas
	return atlas

## The supplied Chenyuan portrait is a JPEG. Remove the paper connected to
## its edges, retaining light paint and highlights enclosed by the figure.
static func _clear_exterior_paper(pixels: Image) -> void:
	pixels.convert(Image.FORMAT_RGBA8)
	var width := pixels.get_width()
	var height := pixels.get_height()
	var visited := PackedByteArray()
	visited.resize(width * height)
	var pending := PackedInt32Array()
	for x in width:
		pending.append(x)
		pending.append((height - 1) * width + x)
	for y in range(1, height - 1):
		pending.append(y * width)
		pending.append(y * width + width - 1)
	while not pending.is_empty():
		var i: int = pending[-1]
		pending.resize(pending.size() - 1)
		if visited[i]: continue
		visited[i] = 1
		var x := i % width
		var y := floori(float(i) / width)
		var pixel := pixels.get_pixel(x, y)
		if pixel.v < .86 or pixel.s > .10: continue
		pixels.set_pixel(x, y, Color.TRANSPARENT)
		if x > 0: pending.append(i - 1)
		if x < width - 1: pending.append(i + 1)
		if y > 0: pending.append(i - width)
		if y < height - 1: pending.append(i + width)
	_clean_paper_fringes(pixels)

## A JPEG has no alpha. Reconstruct it at the paper boundary using an
## interior colour from the opposite side of the edge as the foreground.
static func _clean_paper_fringes(pixels: Image) -> void:
	var cutout := pixels.duplicate() as Image
	var bounds := Rect2i(Vector2i.ZERO, pixels.get_size())
	var directions := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for y in bounds.size.y:
		for x in bounds.size.x:
			var point := Vector2i(x,y)
			var colour := cutout.get_pixelv(point)
			if colour.a == 0.0: continue
			var exposed := 0
			var interior := Vector3.ZERO
			var samples := 0
			for direction: Vector2i in directions:
				var outside := point + direction
				if bounds.has_point(outside) and cutout.get_pixelv(outside).a > 0.0: continue
				exposed += 1
				var inward := point - 3 * direction
				if not bounds.has_point(inward): continue
				var reference := cutout.get_pixelv(inward)
				if reference.a == 0.0: continue
				interior += Vector3(reference.r,reference.g,reference.b)
				samples += 1
			if exposed == 0: continue
			if samples == 0:
				pixels.set_pixelv(point,Color.TRANSPARENT)
				continue
			interior /= float(samples)
			var paper := Vector3(.985,.985,.985)
			var difference := paper - interior
			if difference.length_squared() < .022:
				continue
			var observed := Vector3(colour.r,colour.g,colour.b)
			var opacity := clampf((paper - observed).dot(difference) / difference.length_squared(),0.0,1.0)
			if opacity < .12:
				pixels.set_pixelv(point,Color.TRANSPARENT)
			elif opacity < .95:
				var restored := paper + (observed - paper) / opacity
				pixels.set_pixelv(point,Color(clampf(restored.x,0.0,1.0),clampf(restored.y,0.0,1.0),clampf(restored.z,0.0,1.0),opacity))

## The world renders just the registered subject, at its original pixel size.
## Crop before mip generation so visiting a street again doesn't decode the whole sheet.
static func world_texture(path: String, region := Rect2i()) -> Texture2D:
	var key := "%s|%s" % [path,region]
	if cache.has(key):return cache[key]
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():return null
	if region.has_area():
		image = image.get_region(region)
	image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	result.set_meta("source_region",region)
	cache[key] = result
	return result

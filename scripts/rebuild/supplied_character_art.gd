extends RefCounted
## Exact supplied PNGs; atlas bounds omit only distant paint marks.
const NAONAO_PORTRAIT := "cast/naonao_portrait.png"
const MANIFEST = "res://assets/authoring/cast_20261119/provenance.json"
const PORTRAITS = {"Mossner":"mossner_portrait", "Monssner":"mossner_portrait", "周晓六":"zhou_portrait", "Xiaoliu":"zhou_portrait", "宇星晴":"yu_portrait", "Yu Xingqing":"yu_portrait", "BEETMAN":"beetman_portrait", "南星":"nanxing_smile", "尘缘":"chenyuan_portrait", "夏透明":"xia_portrait"}
const CHIBIS = {"周晓六":"zhou_chibi", "宇星晴":"yu_chibi", "BEETMAN":"beetman_chibi", "南星":"nanxing_world"}
const SPEAKER_ALIASES = {"Saturday":"周晓六", "Zhou Xiaoliu":"周晓六", "Xiaoliu":"周晓六", "Yu Xingqing":"宇星晴", "Nanxing":"南星", "Star South":"南星", "Chenyuan":"尘缘", "Xia Touming":"夏透明", "TarotGuest":"夏透明"}
static var entries:Dictionary = {}
static var cache:Dictionary = {}

static func portrait_key(speaker:String)->String:
	if speaker in ["闹闹", "Naonao"]:return NAONAO_PORTRAIT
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

# The three Star South poses share a 1860 x 2220 frame at (200,450).
# Retain a border for sampling and keep the original 32-pixel mip grid.
# The stored PNG, local framing and resolution stay unchanged.
static func _upload_region(key:String,entry:Dictionary)->Rect2i:
	# The portrait takes only 361 px of the 1920 px sheet. Preserve its
	# sampling border and 64-pixel mip grid at full resolution.
	if key=="zhou_portrait" and not entry.has("display_path"):
		var box:Array=entry.region
		if Rect2i(box[0],box[1],box[2],box[3])==Rect2i(738,0,361,1054):
			return Rect2i(640,0,640,1080)
	if entry.has("display_path") or key not in ["nanxing_smile","nanxing_neutral","nanxing_happy"]:return Rect2i()
	var r:Array=entry.region
	if Rect2i(r[0],r[1],r[2],r[3])==Rect2i(200,450,1860,2220):
		return Rect2i(160,416,1952,2304)
	return Rect2i()

# At 1600 × 900 the largest view of Star South fits a 450-wide portrait.
# Keep the full source level if any attached display needs more than 2×.
static func _portrait_filter(area:Rect2i,key:String,prepare:=false)->Callable:
	if key=="chenyuan_portrait":return _measure_cutout.bind(prepare and _fits_portrait_mip())
	if not area.has_area() or key=="zhou_portrait":return Callable()
	for screen in DisplayServer.get_screen_count():
		var size:=DisplayServer.screen_get_size(screen)
		if size.x>3200 and size.y>1800:return Callable()
	return _portrait_mip

# The paper cutout has a large irregular alpha border. Measure the actual
# image on its decoder, before the texture can compete with the first line.
static func _fits_portrait_mip()->bool:
	if DisplayServer.get_name()=="headless":return false
	# The 1040-unit dialogue portrait is 832 px high at 1280 x 720.
	# Its first mip covers 979 px of ink, with the original framing.
	var size:=DisplayServer.window_get_size()
	return size.x>0 and size.y>0 and size.x<=1280 and size.y<=720

static func _measure_cutout(pixels:Image,small:bool)->Image:
	var box:=pixels.get_used_rect()
	pixels.set_meta("painted_bounds",box)
	if not small or box.size.y<1900:return null
	preload("res://scripts/rebuild/authored_bitmap.gd").prepare_mipmaps(pixels)
	var half:=pixels.duplicate() as Image
	half.shrink_x2()
	return half

static func _restore_cutout(atlas:AtlasTexture,pixels:Image)->void:
	# The atlas is shared with a conversation already on screen. Replace
	# its backing on the first resize without opening the file again.
	atlas.atlas=ImageTexture.create_from_image(pixels)

static func _portrait_mip(pixels:Image)->Image:
	# Build the same alpha bleed and mip levels as the native portrait.
	# Drop the unused top level on the decoding worker, before GPU upload.
	preload("res://scripts/rebuild/authored_bitmap.gd").prepare_mipmaps(pixels)
	pixels.shrink_x2()
	return null

static func prepare_portrait(key:String)->void:
	var entry:=_asset(key)
	if not entry.is_empty() and not cache.has(key):
		var area:=_upload_region(key,entry)
		preload("res://scripts/rebuild/authored_bitmap.gd").prepare_image(str(entry.get("display_path",entry.path)),true,area,_portrait_filter(area,key,true))

# Poll only the next pose. The ordinary texture path remains the only
# uploader, including if a resume needs the portrait before the job finishes.
static func prepare_one(key:String)->bool:
	if cache.has(key):return true
	var entry:=_asset(key)
	if entry.is_empty():return true
	var path:=str(entry.get("display_path",entry.path))
	const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
	var area:=_upload_region(key,entry)
	var job:="%s|%s" % [path,area] if area.has_area() else path
	if not Bitmap.queued(job):
		prepare_portrait(key)
		return false
	if not Bitmap.ready_to_upload(job):return false
	texture(key)
	return true

static func texture(key:String)->Texture2D:
	key=key.trim_prefix("supplied/")
	if cache.has(key):return cache[key]
	var entry:=_asset(key)
	if entry.is_empty():return null
	var area:=_upload_region(key,entry)
	var decoded:=preload("res://scripts/rebuild/authored_bitmap.gd").take_prepared(str(entry.get("display_path",entry.path)),true,area,_portrait_filter(area,key))
	var pixels:=decoded.pixels
	if pixels==null:return null
	var r: Array = entry.region
	var bounds := Rect2i(r[0], r[1], r[2], r[3])
	bounds.position-=area.position
	if entry.has("display_path"):
		if pixels.has_meta("painted_bounds"):
			bounds=pixels.get_meta("painted_bounds")
		else:
			bounds = pixels.get_used_rect()
	var atlas := AtlasTexture.new()
	var ink:=decoded.detail if decoded.detail!=null and _fits_portrait_mip() else pixels
	var uploaded:=ImageTexture.create_from_image(ink)
	if ink!=pixels:
		uploaded.set_size_override(pixels.get_size())
		var tree:=Engine.get_main_loop() as SceneTree
		tree.root.size_changed.connect(_restore_cutout.bind(atlas,pixels),CONNECT_ONE_SHOT)
	elif area.has_area() and pixels.get_size()*2==area.size:
		# The gift print samples the same 1710-pixel square in atlas space.
		uploaded.set_size_override(area.size)
	atlas.atlas=uploaded
	atlas.region = Rect2(bounds)
	atlas.filter_clip = true
	cache[key]=atlas
	return atlas

## The world renders just the registered subject, at its original pixel size.
## Crop before mip generation so visiting a street again doesn't decode the whole sheet.
# Only these two crops exceed their maximum visible footprint at 1440p,
# even in the camera and the food-truck close-up. Keep the original on
# larger displays, including monitors the window could move to later.
static func street_filter(id:String)->Callable:
	if id not in ["南星","BEETMAN"] or DisplayServer.get_name()=="headless":return Callable()
	var sizes:=[DisplayServer.window_get_size()]
	for screen in DisplayServer.get_screen_count():
		sizes.append(DisplayServer.screen_get_size(screen))
	for extent:Vector2i in sizes:
		if extent.x>2560 and extent.y>1440:return Callable()
	return _portrait_mip

static func world_texture(path: String, region := Rect2i()) -> Texture2D:
	var key := "%s|%s" % [path,region]
	if cache.has(key):return cache[key]
	var image := preload("res://scripts/rebuild/authored_bitmap.gd").take_image(path, true, region)
	if image == null or image.is_empty():return null
	var result := ImageTexture.create_from_image(image)
	if region.has_area() and image.get_size()==region.size/2:
		result.set_size_override(region.size)
	result.set_meta("source_region",region)
	cache[key] = result
	return result

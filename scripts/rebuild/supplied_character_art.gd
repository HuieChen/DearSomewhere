extends RefCounted
## Exact supplied PNGs; atlas bounds omit only distant paint marks.
const MANIFEST = "res://assets/authoring/cast_20261119/provenance.json"
const PORTRAITS = {"Mossner":"mossner_portrait", "Monssner":"mossner_portrait", "周晓六":"zhou_portrait", "Xiaoliu":"zhou_portrait", "宇星晴":"yu_portrait", "Yu Xingqing":"yu_portrait", "BEETMAN":"beetman_portrait", "南星":"nanxing_smile"}
const CHIBIS = {"周晓六":"zhou_chibi", "宇星晴":"yu_chibi"}
const SPEAKER_ALIASES = {"Xiaoliu":"周晓六", "Yu Xingqing":"宇星晴", "Nanxing":"南星"}
static var entries:Dictionary = {}
static var cache:Dictionary = {}

static func portrait_key(speaker:String)->String:
	var name:String=SPEAKER_ALIASES.get(speaker,speaker)
	return "supplied/"+str(PORTRAITS[name]) if PORTRAITS.has(name) else ""

static func texture(key:String)->Texture2D:
	key=key.trim_prefix("supplied/")
	if cache.has(key):return cache[key]
	if entries.is_empty():
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		entries=data.assets
	if not entries.has(key):return null
	var entry:Dictionary=entries[key]
	var pixels:=Image.load_from_file(str(entry.path))
	if pixels==null:return null
	pixels.generate_mipmaps()
	var atlas:=AtlasTexture.new()
	atlas.atlas=ImageTexture.create_from_image(pixels)
	var r:Array=entry.region
	atlas.region=Rect2(r[0],r[1],r[2],r[3]);atlas.filter_clip=true
	cache[key]=atlas
	return atlas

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

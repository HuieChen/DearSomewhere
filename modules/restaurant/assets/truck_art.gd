extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const DIRECTORY := "res://assets/authoring/food_truck_20261206/"
# Detached export flecks in the original texture coordinates. Keep the same
# view bounds and use the cleaned image in the shelf, hand and cutting view.
const EDGE_FLECKS := {
	"basin":[Rect2i(240,105,4,1)],
	"eggplant":[Rect2i(160,23,1,1),Rect2i(135,46,1,1),Rect2i(183,65,1,1),
		Rect2i(4,176,1,1),Rect2i(101,190,1,1),Rect2i(37,209,1,1)],
	"mushroom":[Rect2i(3,75,1,1)],
}
static var items: Dictionary = {}

static func parts() -> Dictionary:
	if items.is_empty():
		items = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + "parts.json"))
	return items

static func texture(id: String) -> Texture2D:
	var path := DIRECTORY + id + ".webp"
	if not EDGE_FLECKS.has(id): return Bitmap.texture(path)
	if Bitmap.textures.has(path): return Bitmap.textures[path]
	var pixels := Bitmap.take_image(path, false)
	if pixels == null or pixels.is_empty(): return null
	for fleck: Rect2i in EDGE_FLECKS[id]:
		pixels.fill_rect(fleck, Color.TRANSPARENT)
	Bitmap.prepare_mipmaps(pixels)
	var cleaned := ImageTexture.create_from_image(pixels)
	Bitmap.textures[path] = cleaned
	return cleaned

# The four window paintings crossfade at the exact same stops as the community street.
const Atmosphere=preload("res://scripts/rebuild/street_atmosphere.gd")
static func sky_layers(minute:int)->Array:
	var blend:=Atmosphere.time_pair(minute)
	return [texture("window_"+Atmosphere.PERIODS[int(blend.x)]),texture("window_"+Atmosphere.PERIODS[int(blend.y)]),blend.z]

static func sky(minute:int)->Texture2D:
	var layers:=sky_layers(minute)
	return layers[0] if float(layers[2])<.5 else layers[1]

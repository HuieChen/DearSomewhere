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

const BASKET := "res://modules/restaurant/assets/market_basket.png"
const BOARD := "res://modules/restaurant/assets/board_above.png"
const KETTLE := "res://modules/restaurant/assets/enamel_kettle.png"

# These two full-size paintings are the next two stops after taking an order.
# Standalone kitchens may skip prepare_entry. Consume the same job if present.
static func counter_texture(path: String) -> Texture2D:
	if not Bitmap.textures.has(path):
		var pixels := Bitmap.take_image(path, path != BOARD)
		if pixels == null or pixels.is_empty(): return load(path)
		Bitmap.textures[path] = ImageTexture.create_from_image(pixels)
	return Bitmap.textures[path]

# Keep textures and the cache on the main thread, just like the town.
static func prepare_entry(tree: SceneTree, minute: int) -> void:
	var blend := Atmosphere.time_pair(minute)
	var ids := ["room", "fridge_open", "board", "worktop", "skillet", "burner", "spatula", "knife", "tap", "tennis_ball",
		"window_" + Atmosphere.PERIODS[int(blend.x)], "window_" + Atmosphere.PERIODS[int(blend.y)]]
	var pending: Array[String] = []
	for id: String in ids:
		var path := DIRECTORY + id + ".webp"
		if Bitmap.textures.has(path) or path in pending: continue
		Bitmap.prepare_image(path)
		pending.append(path)
	for path: String in [BASKET, BOARD, KETTLE]:
		if Bitmap.textures.has(path): continue
		Bitmap.prepare_image(path, path != BOARD)
		pending.append(path)
	while not pending.is_empty():
		await tree.process_frame
		var started := Time.get_ticks_usec()
		for i in range(pending.size() - 1, -1, -1):
			var path := pending[i]
			if not Bitmap.queued(path):
				pending.remove_at(i)
				continue
			if not Bitmap.ready_to_upload(path): continue
			var image := Bitmap.take_image(path, path != BOARD)
			pending.remove_at(i)
			if image != null and not image.is_empty():
				Bitmap.textures[path] = ImageTexture.create_from_image(image)
			if Time.get_ticks_usec() - started >= 3000: break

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

# The tasting table is a still. Select the same nearer painting as
# the blended window, without decoding the unused neighbour.
static func sky_id(minute:int)->String:
	var blend:=Atmosphere.time_pair(minute)
	var index:=int(blend.x) if blend.z<.5 else int(blend.y)
	return "window_"+Atmosphere.PERIODS[index]

static func sky(minute:int)->Texture2D:
	return texture(sky_id(minute))

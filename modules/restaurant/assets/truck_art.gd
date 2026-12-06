extends RefCounted

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const DIRECTORY := "res://assets/authoring/food_truck_20261206/"
static var items: Dictionary = {}

static func parts() -> Dictionary:
	if items.is_empty():
		items = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + "parts.json"))
	return items

static func texture(id: String) -> Texture2D:
	return Bitmap.texture(DIRECTORY + id + ".webp")

static func sky(minute: int) -> Texture2D:
	var period := "night" if minute < 360 or minute >= 1140 else ("sunset" if minute >= 1020 else ("noon" if minute >= 660 else "morning"))
	return texture("window_" + period)


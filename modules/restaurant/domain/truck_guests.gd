extends RefCounted
## Stable IDs retain old guest notes; the people and art are the town's own cast.
const Art = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Cast = preload("res://scripts/rebuild/authored_cast.gd")
const PORTRAITS := {
	"shi_yongqi":"chef_source.jpg", "beetman":"supplied/beetman_portrait",
	"mossner":"supplied/mossner_portrait", "xanni":"cast/record_clerk_portrait.png",
	"chenyuan":"supplied/chenyuan_portrait", "maya":"cast/bookseller_portrait.png",
	"mingming":"cast/grocer_portrait.png", "zhou_xiaoliu":"supplied/zhou_portrait",
	"xia_touming":"supplied/xia_portrait", "yuxingqing":"supplied/yu_portrait",
	"naonao":preload("res://scripts/rebuild/supplied_character_art.gd").NAONAO_PORTRAIT, "wu_wu":"cast/community_portrait.png"
}
## The window and the order use the same figures as the streets and post office.
const CHIBIS := {"shi_yongqi":"chef","mossner":"Mossner","naonao":"Naonao",
	"beetman":"BEETMAN","xanni":"record_clerk","chenyuan":"FoodTruckGuest",
	"maya":"bookseller","mingming":"grocer","zhou_xiaoliu":"周晓六",
	"xia_touming":"TarotGuest","yuxingqing":"宇星晴","wu_wu":"community"}

static func profiles(source: Array, day := 1, english := false) -> Array:
	var result: Array = []
	for item: Dictionary in source:
		var id := str(item.get("id",""))
		# Xianyu has handed the apron over so she can play; she is not in her own queue.
		if id == "shi_yongqi" or not PORTRAITS.has(id): continue
		var guest: Dictionary = item.duplicate(true)
		if id == "wu_wu": guest.name = "cici"
		preload("res://modules/restaurant/domain/guest_requests.gd").apply(guest, day, english)
		result.append(guest)
	return result

static func texture(id: String, small := false) -> Texture2D:
	if small: return Cast.scene_texture(CHIBIS[id]) if CHIBIS.has(id) else null
	var key: String = PORTRAITS.get(id,"")
	if key.begins_with("figure/"): return Cast.scene_texture(key.trim_prefix("figure/"))
	return Art.texture(key) if not key.is_empty() else null

static func portrait(id: String) -> String:
	return PORTRAITS.get(id,"")

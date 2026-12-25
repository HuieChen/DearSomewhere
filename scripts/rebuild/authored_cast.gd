extends RefCounted
const PLAYER_NAME:="Anne"
const COURIER_WORLD_HEIGHT:=295.0
const CICI_WORLD_HEIGHT:=COURIER_WORLD_HEIGHT
const NEIGHBOUR_WORLD_HEIGHT:=312.0
const CHEF_WORLD_HEIGHT:=NEIGHBOUR_WORLD_HEIGHT
const NANXING_WORLD_FOOT:=Vector2(3225,850)
const BEETMAN_WORLD_FOOT:=Vector2(9685,850)
const SIRI_WORLD_FOOT:=Vector2(9850,850)
const SIRI_WORLD_HEIGHT:=210.0
const NAMES:={"Siri":"Siri","TarotGuest":"夏透明","record_clerk":"Xanni","bookseller":"Maya","Naonao":"闹闹","lookout":"Rae","chef":"咸鱼","FoodTruckGuest":"尘缘","grocer":"冥冥","community":"cici"}
static func speaker_name(value:String,locale:String="zh")->String:
	if value in ["你","You","主角","Anne"]:return PLAYER_NAME
	if value in ["餐车老板","Chef","咸鱼"]:return "Xianyu" if locale=="en" else NAMES.chef
	return value
## The user's location assignments. Positions are in the current street's world space.
const RESIDENTS = {
	"chef":{"family":"community","foot":Vector2(12260,840),"height":CHEF_WORLD_HEIGHT,"zh":"咸鱼","en":"Xianyu"},
	"community":{"family":"community","foot":Vector2(3450,850),"height":CICI_WORLD_HEIGHT,"zh":"cici","en":"cici"},
	"grocer":{"family":"community","foot":Vector2(6660,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"冥冥","en":"Mingming"},
	"resident":{"family":"residential","foot":Vector2(3450,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Arthur","en":"Arthur"},
	"lookout":{"family":"residential","foot":Vector2(6750,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Rae","en":"Rae"},
	"bookseller":{"family":"postal","foot":Vector2(5890,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Maya","en":"Maya"},
	"guitarist":{"family":"coastal","foot":Vector2(3370,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"吉他手","en":"Guitarist"},
	"record_clerk":{"family":"coastal","foot":Vector2(3730,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Xanni","en":"Xanni"}
}

# Use the same standing height when a neighbour visits a different street.
static func street_height(id:String)->float:
	if id=="Siri":return SIRI_WORLD_HEIGHT
	if RESIDENTS.has(id):return RESIDENTS[id].height
	return NEIGHBOUR_WORLD_HEIGHT

## Scene art is a separate lookup from the dialogue portrait bindings.
const NEIGHBOUR_ART := {
	"Naonao": ["naonao.png", Rect2i(112,91,306,799)],
	"FoodTruckGuest": ["hoodie_guest.png", Rect2i(1514,155,380,771)],
	"TarotGuest": ["tarot_guest.png", Rect2i(2151,165,309,750)],
	"Siri": ["siri.png", Rect2i(308,367,1386,2033)],
}

# Start only the destination's cutouts while its panoramas are decoding.
# Cropping and mipmaps run on workers. Main-thread uploads use the ordinary caches.
static func queue_street_cast(family: String, visitor_id := "") -> Dictionary:
	const Supplied = preload("res://scripts/rebuild/supplied_character_art.gd")
	const Art = preload("res://scripts/rebuild/authored_dialogue_art.gd")
	const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
	var jobs := {}
	var extras: Array = {
		"postal":["Naonao"], "community":["南星","BEETMAN","Siri","FoodTruckGuest","TarotGuest"],
		"residential":["周晓六"], "coastal":["TarotGuest"]
	}.get(family,[])
	# Visiting residents can be far from their usual street. Prepare the scheduled guest
	# alongside the usual cast before the road starts drawing.
	if not visitor_id.is_empty() and not RESIDENTS.has(visitor_id) and not extras.has(visitor_id):
		extras.append(visitor_id)
	for id: String in extras:
		var path: String
		var area: Rect2i
		if NEIGHBOUR_ART.has(id):
			var source: Array = NEIGHBOUR_ART[id]
			path = "res://assets/authoring/neighbours_20261109/" + str(source[0])
			area = source[1]
		else:
			var entry := Supplied._asset(Supplied.CHIBIS[id])
			if entry.is_empty():continue
			var r: Array = entry.region
			path = entry.path
			area = Rect2i(r[0],r[1],r[2],r[3])
		var key := "%s|%s" % [path,area]
		if not Supplied.cache.has(key):
			Bitmap.prepare_image(path,true,area)
			jobs[id] = key
	for id: String in RESIDENTS:
		if RESIDENTS[id].family != family and id != visitor_id:continue
		var file := "cast/" + id + "_chibi.png"
		if Art.cache.has(file+str(true)):continue
		var path := Art.CAST_BASE + str(Art.REPLACEMENTS.get(file,file.trim_prefix("cast/")))
		Bitmap.prepare_image(path)
		jobs[id] = path
	return jobs

static func finish_street_cast(tree: SceneTree, jobs: Dictionary) -> void:
	const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
	while not jobs.is_empty():
		for id: String in jobs.keys():
			var key: String = jobs[id]
			if not Bitmap.queued(key):
				jobs.erase(id)
			elif Bitmap.ready_to_upload(key):
				scene_texture(id)
				jobs.erase(id)
				break
		if not jobs.is_empty():await tree.process_frame

static func scene_texture(id: String) -> Texture2D:
	const Supplied = preload("res://scripts/rebuild/supplied_character_art.gd")
	const DialogueArt = preload("res://scripts/rebuild/authored_dialogue_art.gd")
	if id == "Mossner":
		return preload("res://assets/authoring/cast_20261119/mossner_postal_world.png")
	if NEIGHBOUR_ART.has(id):
		var entry: Array = NEIGHBOUR_ART[id]
		return Supplied.world_texture("res://assets/authoring/neighbours_20261109/" + str(entry[0]), entry[1])
	if RESIDENTS.has(id):
		return DialogueArt.texture("cast/" + id + "_chibi.png")
	return Supplied.chibi_texture(id)

static func scene_figure(id: String) -> TextureRect:
	var figure := TextureRect.new()
	figure.texture = scene_texture(id)
	figure.set_meta("scene_cast_id", id)
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return figure

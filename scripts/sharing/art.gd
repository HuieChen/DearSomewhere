extends RefCounted
## Region coordinates are measured on the originals, including two pixels of bleed.
const ATLAS=preload("res://data/sharing/atlas.json")
const ALIAS={"wrapped_cards":"cards","record":"sleeve_lamp","sword_sheathed":"sheathed",
	"drawing":"card","letter":"window_envelope"}
const EXISTING={"cat":"res://assets/bookshop/black_cat.png",
	"bread":"res://assets/illustrated_objects_20261206/bread.png",
	"portrait":"res://assets/authoring/cast_20261119/nanxing_smile.png"}

static func texture(item:String) -> Texture2D:
	var id:String=ALIAS.get(item,item)
	if id in EXISTING:return load(EXISTING[id]) as Texture2D
	var region:Array=ATLAS.data.get(id,[])
	if region.is_empty():
		push_error("Missing sharing art: "+item)
		return null
	var piece:=AtlasTexture.new()
	piece.atlas=load("res://assets/authoring/sharing_0102/%s.png"%region[0])
	piece.region=Rect2(region[1],region[2],region[3],region[4])
	piece.filter_clip=true
	return piece

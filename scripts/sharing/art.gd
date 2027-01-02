extends RefCounted
## Region coordinates are measured on the originals, including two pixels of bleed.
const ATLAS=preload("res://data/sharing/atlas.json")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Comic=preload("res://scripts/campaign/saturday_comic.gd")
const ALIAS={"record":"sleeve_lamp","sword_sheathed":"sheathed",
	"drawing":"card","letter":"window_envelope"}
const EXISTING={"cat":"res://assets/bookshop/black_cat.png",
	"bread":"res://assets/illustrated_objects_20261206/bread.png",
	"portrait":"res://assets/authoring/cast_20261119/nanxing_smile.png"}

# The fries extend above the red carton. Fit the whole serving, including
# the tips, in the same coordinates as the second panel of Saturday's comic.
const CARTON:=Rect2(262,8,244,239)
const SERVING:=Rect2(278,201,181,241)

static func texture(item:String) -> Texture2D:
	var id:String=ALIAS.get(item,item)
	if id=="fries":return Comic._cut(Comic.STASH,CARTON)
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

static func _is_carton(art:Texture2D)->bool:
	var piece:=art as AtlasTexture
	return piece!=null and piece.atlas==Comic.STASH and piece.region==CARTON

static func extent(art:Texture2D)->Vector2:
	return SERVING.size if _is_carton(art) else art.get_size()

static func picture(parent:Node,art:Texture2D,bounds:Rect2)->TextureRect:
	var frame:=UI.texture(parent,"",bounds)
	if not _is_carton(art):
		frame.texture=art
		return frame
	var panel:=Control.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(panel)
	var fit:=minf(bounds.size.x/SERVING.size.x,bounds.size.y/SERVING.size.y)
	panel.scale=Vector2.ONE*fit
	panel.position=bounds.size*.5-SERVING.get_center()*fit
	var box:=Comic._place(panel,"Carton",art,Vector2(280,266),177)
	var fries:=Control.new()
	fries.name="Fries"
	fries.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(fries)
	fries.draw.connect(Comic._fries.bind(fries,box))
	return frame

extends RefCounted
const BASE="res://assets/authoring/dialogue_20261104/"
const CAST_BASE="res://assets/authoring/cast_20261105/"
const DIALOGUE_PAPER_FILE := "res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v2.png"
const DIALOGUE_PAPER_AREA := Rect2i(90,192,2624,745)
const REPLACEMENTS={"chef_source.jpg":"chef_portrait.png","chef_chibi_source.jpg":"chef_chibi.png","courier_source.jpg":"courier_portrait.png","cast/record_clerk_chibi.png":"record_clerk_source_20261105.png"}
static var cache:Dictionary={}
static var bubble_mask:BitMap
static var _opening_prepared := false
static func prepare_first_conversation() -> void:
	if _opening_prepared:return
	_opening_prepared=true
	var images=preload("res://scripts/rebuild/authored_bitmap.gd")
	for path:String in [BASE+"cat_bubble.png",CAST_BASE+"courier_portrait.png",DIALOGUE_PAPER_FILE]:
		images.prepare_image(path)
	preload("res://scripts/rebuild/supplied_character_art.gd").prepare_portrait("mossner_portrait")

# Use the whole cue, including its dismiss button, for edge clearance.
# Measure in the parent canvas so zoom and the courier's camera cancel out.
static func speech_position(body:Rect2,extent:Vector2,frame:Rect2,neighbour:=Rect2())->Vector2:
	var gap:=12.0
	var low:=frame.position+Vector2.ONE*gap
	var high:=(frame.end-extent-Vector2.ONE*gap).max(low)
	var x:=clampf(body.position.x+body.size.x*.64-16.0,low.x,high.x)
	var y:=body.position.y-extent.y-gap
	var place:=Vector2(x,y)
	if neighbour.has_area() and Rect2(place,extent).intersects(neighbour.grow(gap)):
		place.y=minf(place.y,neighbour.position.y-extent.y-gap)
	if place.y>=low.y:
		return place.min(high)
	# A close-up can leave less than one bubble above the hairline.
	# Try the free side before going below the figure.
	var side_y:=clampf(body.position.y+.08*body.size.y,low.y,high.y)
	for side_x:float in [body.end.x+gap,body.position.x-extent.x-gap]:
		var side:=Vector2(side_x,side_y)
		if side_x>=low.x and side_x<=high.x and (not neighbour.has_area() or not Rect2(side,extent).intersects(neighbour)):
			return side
	return Vector2(x,clampf(body.end.y+gap,low.y,high.y))

static func is_character(file:String)->bool:
	return REPLACEMENTS.has(file) or file.begins_with("cast/") or file.begins_with("supplied/")
static func texture(file:String, crop:bool=true)->Texture2D:
	if file.begins_with("supplied/"):return preload("res://scripts/rebuild/supplied_character_art.gd").texture(file)
	var key:=file+str(crop)
	if cache.has(key):return cache[key]
	var path:String=CAST_BASE+REPLACEMENTS[file] if REPLACEMENTS.has(file) else (CAST_BASE+file.trim_prefix("cast/") if file.begins_with("cast/") else BASE+file)
	if file=="paper_dialogue.png":path=DIALOGUE_PAPER_FILE
	var pixels:=preload("res://scripts/rebuild/authored_bitmap.gd").take_image(path)
	if pixels==null:return null
	var tex:=ImageTexture.create_from_image(pixels)
	var bounds:=DIALOGUE_PAPER_AREA if file=="paper_dialogue.png" else pixels.get_used_rect()
	if file=="cat_bubble.png" and crop and bubble_mask==null:
		bubble_mask=BitMap.new()
		bubble_mask.create_from_image_alpha(pixels.get_region(bounds),0.1)
	if file=="cast/record_clerk_chibi.png":
		# Main subject only; omit the original file's isolated far-right paint fleck.
		# This is an atlas sample. The supplied PNG bytes remain unchanged.
		bounds=Rect2i(1018,199,532,1305)
	if file.ends_with(".jpg") and not REPLACEMENTS.has(file):
		# Fixed source-space crops with original transparent matte bounds.
		bounds={"chef_source.jpg":Rect2i(115,48,615,1260),"courier_source.jpg":Rect2i(688,40,380,1039),"chef_chibi_source.jpg":Rect2i(1410,550,880,1700)}.get(file,Rect2i(Vector2i.ZERO,pixels.get_size()))
	if crop or file=="paper_dialogue.png":
		var atlas:=AtlasTexture.new();atlas.atlas=tex;atlas.region=bounds;atlas.filter_clip=true
		cache[key]=atlas
	else:cache[key]=tex
	return cache[key]
static func portrait(file:String)->TextureRect:
	var node:=TextureRect.new();node.texture=texture(file)
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if file.begins_with("supplied/"):return node
	if is_character(file):
		var pigment:=ShaderMaterial.new();pigment.shader=preload("res://scripts/rebuild/character_palette.gdshader")
		node.material=pigment
		return node
	var material:=ShaderMaterial.new();material.shader=preload("res://scripts/rebuild/authored_portrait.gdshader")
	material.set_shader_parameter("matte",texture(file.trim_suffix(".jpg")+"_mask.png",false))
	node.material=material
	return node

## The transaction close-up keeps its separately framed character cutouts.
const HIP_FRACTION := {
	"CHAR_courier":0.62, "courier_source.jpg":0.62, "chef_source.jpg":0.59,
	"cast/chef_portrait.png":0.59, "cast/community_portrait.png":0.65,
	"cast/record_clerk_portrait.png":0.54, "cast/resident_portrait.png":0.61,
	"supplied/mossner_portrait":0.57, "supplied/zhou_portrait":0.60,
	"supplied/yu_portrait":0.55, "supplied/beetman_portrait":0.59,
	"supplied/nanxing_smile":0.73, "supplied/nanxing_neutral":0.73,
	"supplied/nanxing_happy":0.73,
}

static func crop_to_hips(portrait:TextureRect,key:String)->void:
	var source := portrait.texture
	if source == null:return
	var crop := AtlasTexture.new()
	var rect := Rect2(Vector2.ZERO,source.get_size())
	if source is AtlasTexture:
		crop.atlas = source.atlas
		rect = source.region
	else:
		crop.atlas = source
	var fraction:float = HIP_FRACTION.get(key,0.59)
	rect.size.y = roundf(rect.size.y * fraction)
	crop.region = rect
	crop.filter_clip = true
	portrait.texture = crop
	portrait.set_meta("hip_fraction",fraction)

static func fit_dialogue_portrait(portrait:TextureRect,key:String,center:float,paper_edge:float)->void:
	if not is_instance_valid(portrait) or portrait.texture == null:return
	var height := 420.0
	if key in ["CHAR_courier","courier_source.jpg"]:
		height = 380.0
	elif "community_portrait" in key:
		height = 351.0
	var art_size := portrait.texture.get_size()
	var ratio := art_size.x/art_size.y
	height = minf(height,minf(paper_edge-60.0,382.0/ratio))
	portrait.size = Vector2(height*ratio,height)
	portrait.position = Vector2(center-portrait.size.x*0.5,paper_edge-height)

extends RefCounted
const BASE="res://assets/authoring/dialogue_20261104/"
const CAST_BASE="res://assets/authoring/cast_20261105/"
const DIALOGUE_PAPER_FILE := "res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v2.png"
const DIALOGUE_PAPER_AREA := Rect2i(90,192,2624,745)
const REPLACEMENTS={"chef_source.jpg":"chef_portrait.png","chef_chibi_source.jpg":"chef_chibi.png","courier_source.jpg":"courier_portrait.png","cast/record_clerk_chibi.png":"record_clerk_source_20261105.png"}
static var cache:Dictionary={}
static var bubble_mask:BitMap
const OPENING_IMAGES = {
	"cat_bubble.png":BASE+"cat_bubble.png",
	"paper_dialogue.png":DIALOGUE_PAPER_FILE,
	"courier_source.jpg":CAST_BASE+"courier_portrait.png"
}
static func prepare_first_conversation() -> void:
	# A previous scene can exit after queuing the images but before uploading
	# them. Only the live texture cache survives that cancellation.
	var images=preload("res://scripts/rebuild/authored_bitmap.gd")
	for file:String in OPENING_IMAGES:
		if not cache.has(file+str(file!="paper_dialogue.png")):
			images.prepare_image(OPENING_IMAGES[file])
	preload("res://scripts/rebuild/supplied_character_art.gd").prepare_portrait("mossner_portrait")

static func upload_first_conversation(host:Node)->void:
	const Images=preload("res://scripts/rebuild/authored_bitmap.gd")
	const Cast=preload("res://scripts/rebuild/supplied_character_art.gd")
	var tree:=host.get_tree()
	for file:String in OPENING_IMAGES:
		var path:String=OPENING_IMAGES[file]
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():return
		while Images.preparing(path):
			await tree.process_frame
			if not is_instance_valid(host) or not host.is_inside_tree():return
		texture(file,file!="paper_dialogue.png")
	await tree.process_frame
	while is_instance_valid(host) and host.is_inside_tree():
		if Cast.prepare_one("mossner_portrait"):return
		await tree.process_frame

static func painted(actor:Control)->bool:
	if not is_instance_valid(actor) or actor.is_queued_for_deletion() or not actor.is_visible_in_tree():return false
	if actor is TextureRect and actor.texture==null:return false
	var opacity:=actor.self_modulate.a
	var layer:Node=actor
	while layer is CanvasItem:
		opacity*=layer.modulate.a
		if opacity<.1 or layer.is_queued_for_deletion():return false
		layer=layer.get_parent()
	return actor.size.x>0 and actor.size.y>0

# Use the whole cue, including its dismiss button, for edge clearance.
# Measure in the parent canvas so zoom and the courier's camera cancel out.
static func speech_position(body:Rect2,extent:Vector2,frame:Rect2,others:Array[Rect2]=[])->Vector2:
	var gap:=12.0
	var low:=frame.position+Vector2.ONE*gap
	var high:=(frame.end-extent-Vector2.ONE*gap).max(low)
	var x:=clampf(body.position.x+body.size.x*.64-16.0,low.x,high.x)
	var top:=minf(high.y,body.position.y-extent.y-gap)
	var y:=top
	# Start lifting while a taller neighbour is still approaching. Waiting
	# until the rectangles touch makes the close button jump under the mouse.
	for other in others:
		if other.end.y<=frame.position.y or other.position.y>=body.position.y:continue
		var reach:=minf(x+extent.x+gap-other.position.x,other.end.x+gap-x)
		var weight:=smoothstep(-maxf(48.0,body.position.y-other.position.y),0.0,reach)
		y=minf(y,lerpf(top,other.position.y-extent.y-gap,weight))
	if y>=low.y:return Vector2(x,y)
	# At the top of the screen prefer the closest clear side, including
	# the full width of the dismiss control. A passer-by can block one side.
	var side_y:=clampf(body.position.y+.08*body.size.y,low.y,high.y)
	var options:Array[Vector2]=[]
	if top>=low.y:
		for other in others:
			options.append(Vector2(other.position.x-extent.x-gap,top))
			options.append(Vector2(other.end.x+gap,top))
	for side_x:float in [body.end.x+gap,body.position.x-extent.x-gap]:
		options.append(Vector2(side_x,side_y))
		for other in others:options.append(Vector2(side_x,maxf(side_y,other.end.y+gap)))
	options.append(Vector2(x,body.end.y+gap))
	var result:=Vector2(x,clampf(body.end.y+gap,low.y,high.y))
	var best:=INF
	for pos in options:
		if pos.x<low.x or pos.x>high.x or pos.y<low.y or pos.y>high.y:continue
		var area:=Rect2(pos,extent)
		var clear:=true
		for other in others:
			if area.intersects(other.grow(gap-.01)):
				clear=false
				break
		var distance:=pos.distance_squared_to(Vector2(x,maxf(top,low.y)))
		if clear and distance<best:
			best=distance
			result=pos
	return result

static func is_character(file:String)->bool:
	return REPLACEMENTS.has(file) or file.begins_with("cast/") or file.begins_with("supplied/")
static func _source_path(file:String)->String:
	var path:String=CAST_BASE+REPLACEMENTS[file] if REPLACEMENTS.has(file) else (CAST_BASE+file.trim_prefix("cast/") if file.begins_with("cast/") else BASE+file)
	if file=="paper_dialogue.png":path=DIALOGUE_PAPER_FILE
	return path

# Use the very same upload and crop as a spontaneous conversation. If the
# player gets there early, texture() consumes the pending job exactly once.
static func prepare_cast(file:String)->bool:
	if cache.has(file+str(true)):return true
	const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
	var path:=_source_path(file)
	if not Bitmap.queued(path):
		Bitmap.prepare_image(path)
		return false
	if not Bitmap.ready_to_upload(path):return false
	texture(file)
	return true

static func texture(file:String, crop:bool=true)->Texture2D:
	if file.begins_with("supplied/"):return preload("res://scripts/rebuild/supplied_character_art.gd").texture(file)
	# The bone handoff and Xianyu's later visit use the same PNG and crop.
	# Keep the caller's pose key but share the actual pixels across visits.
	if file=="chef_source.jpg":file="cast/chef_portrait.png"
	var key:=file+str(crop)
	if cache.has(key):return cache[key]
	var path:=_source_path(file)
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

extends RefCounted
## Read-only original panoramas, retained for at most two street families.
## Callers own the returned array, so replacing a registered period cannot
## change the originals seen by another street instance.
const MAX_FAMILIES:=2
const SIGN:="res://assets/authoring/truck_wildlife/no_gulls_or_raccoons.png"
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
static var _families:Dictionary={}
# The three transparent spray frames are identical across all streets.
# Share only these originals. Each painted background still belongs to its street.
const SPRAY:="res://assets/authoring/fountain_20261030/frame_%d.png"
static var _water_frames:Dictionary={}
static func _is_spray(path:String)->bool:
 return path in [SPRAY%0,SPRAY%1,SPRAY%2]
static var _clock:=0
static var _preparing := false
const Paint=preload("res://scripts/rebuild/fountain_paint.gd")
const Registration=preload("res://scripts/rebuild/postal_morning_registration.gd")

class StreetPaint:
 var morning:Image
 var water:Array[Image]=[]

 func build(family:String,decoded:Array[Image])->void:
  var sources:Array[Image]=[]
  for i in range(4):
   if decoded[i]==null or decoded[i].is_empty():return
   sources.append(decoded[i])
  if family=="postal":
   var patch:=preload("res://scripts/rebuild/raw_art.gd").read("res://assets/authoring/street_registration_20261106/postal_morning_cluster_patch.png")
   if patch==null or patch.get_size()!=Registration.PATCH_SIZE or sources[0].get_size()!=Registration.SOURCE_SIZE:return
   morning=Registration.apply(sources[0],patch)
   sources[0]=morning
  water=Paint.new(Paint.placement(family)).build(sources)


static func paths_for(family:String)->Array[String]:
 var paths:Array[String]=[]
 for phase:String in preload("res://scripts/rebuild/street_atmosphere.gd").PERIODS:
  if family in ["community","residential"]:
   paths.append("res://assets/authoring/streets_20261101/"+family+"_"+phase+(".jpg" if family=="residential" and phase=="night" else ".png"))
  else:
   paths.append("res://assets/authoring/town_20261029/"+("post_v2_" if family=="postal" else "clean_road_")+phase+".png")
 return paths

# During travel the previous scene stays live while the four original rasters
# decode. Resource upload stays on the render thread and within the same LRU.
static func prepare_arrival(tree:SceneTree,family:String)->void:
 const Sea = preload("res://scripts/ui/street_sea_recording.gd")
 Sea.queue_load()
 if family=="community" and not Bitmap.textures.has(SIGN):Bitmap.prepare_image(SIGN)
 await preload("res://scripts/rebuild/final_walker.gd").prepare_street(tree)
 await Sea.wait_ready(tree)
 if family=="community" and not Bitmap.textures.has(SIGN):
  while Bitmap.queued(SIGN) and not Bitmap.ready_to_upload(SIGN):await tree.process_frame
  var sign_pixels:=Bitmap.take_image(SIGN)
  if sign_pixels!=null:Bitmap.textures[SIGN]=ImageTexture.create_from_image(sign_pixels)
 while _preparing and not _families.has(family):
  await tree.process_frame
 if _families.has(family):return
 _preparing = true
 _trim_to(MAX_FAMILIES - 1)
 await _prepare_family(tree, family)
 _preparing = false

static func _decode_batch(tree: SceneTree, paths: Array[String]) -> Array[Image]:
 var images: Array[Image] = []
 images.resize(paths.size())
 var decode := func(index: int): images[index] = preload("res://scripts/rebuild/raw_art.gd").read(paths[index])
 var task := WorkerThreadPool.add_group_task(decode, paths.size(), 2)
 while not WorkerThreadPool.is_group_task_completed(task):
  await tree.process_frame
 WorkerThreadPool.wait_for_group_task_completion(task)
 return images

# Sea Steps draws just the fountain portion of the community foreground.
# Reuse a texture only for the same source path while the other street
# is resident. Each street still owns its own material and placement.
static func _other_foreground(family:String,path:String)->Texture2D:
 if family not in ["community","residential"] or not path.get_file().begins_with("community_foregrass_"):return null
 var other:="residential" if family=="community" else "community"
 return _families.get(other,{}).get("auxiliary",{}).get(path)

static func _prepare_family(tree: SceneTree, family: String) -> void:
 var paths:=paths_for(family)
 # Cold visits also need the painted foreground, cloud masks and three water frames.
 var assets:=paths.duplicate()
 var auxiliary_art:Dictionary={}
 var mask_root:="res://assets/authoring/street_motion_masks_20261103/"
 if family in ["community","residential","postal"]:
  var prefix:="postal" if family=="postal" else "community"
  for suffix:String in ["alpha","backmap"]:
   var grass:=mask_root+prefix+"_foregrass_"+suffix+".png"
   var previous:=_other_foreground(family,grass)
   if previous!=null:auxiliary_art[grass]=previous
   else:assets.append(grass)
 for suffix:String in ["_cloud_clearance.png","_cloud_star_clearance.png","_foliage_clearance.png"]:
  var path:=mask_root+family+suffix
  if FileAccess.file_exists(path):assets.append(path)
 for index in 3:
  var spray_path:=SPRAY%index
  if not _water_frames.has(spray_path):assets.append(spray_path)
 var images := await _decode_batch(tree, paths)
 if _families.has(family):return
 # Use the pixels already decoded for this street before uploading them.
 # The fountain and registration no longer need to read the panoramas back from the GPU.
 var paint:=StreetPaint.new()
 var painting:=WorkerThreadPool.add_task(paint.build.bind(family,images))
 while not WorkerThreadPool.is_task_completed(painting):await tree.process_frame
 WorkerThreadPool.wait_for_task_completion(painting)
 if _families.has(family):return
 var textures:Array[Texture2D]=[]
 var sky_mask:Image
 for i in paths.size():
  if images[i] == null or images[i].is_empty():return
  textures.append(ImageTexture.create_from_image(images[i]))
  images[i] = null
  await tree.process_frame
 var fountain_sources:Array[Texture2D]=textures.duplicate()
 var registered:Array[Texture2D]=[]
 if paint.morning!=null:
  registered.append(ImageTexture.create_from_image(paint.morning))
  fountain_sources[0]=registered[0]
  paint.morning=null
  await tree.process_frame
 var water:Array[Texture2D]=[]
 for image in paint.water:water.append(ImageTexture.create_from_image(image))
 paint.water.clear()
 # Large foreground masks needn't coexist in CPU memory with all four panoramas.
 for start in range(paths.size(), assets.size(), 2):
  var batch: Array[String] = assets.slice(start, mini(start + 2, assets.size()))
  var layers := await _decode_batch(tree, batch)
  for i in batch.size():
   if layers[i] != null and not layers[i].is_empty():
    var layer:=ImageTexture.create_from_image(layers[i])
    if batch[i].ends_with("_cloud_clearance.png"):sky_mask=_sky_mask(layers[i])
    if _is_spray(batch[i]):_water_frames[batch[i]]=layer
    else:auxiliary_art[batch[i]]=layer
   layers[i] = null
  await tree.process_frame
 if _families.has(family):return
 _retain_family(family,paths,textures)
 _families[family].auxiliary=auxiliary_art
 _families[family].sky_mask=sky_mask
 if not registered.is_empty():retain_derived(family,"postal_morning",[textures[0]],registered)
 if water.size()==4:retain_derived(family,"fountain_background",fountain_sources,water,str(Paint.placement(family)))

static func acquire(family:String,paths:Array[String],selected_index:int)->Array[Texture2D]:
 var empty:Array[Texture2D]=[]
 if paths.size()!=4 or selected_index<0 or selected_index>=paths.size():return empty
 _clock+=1
 if _families.has(family) and _families[family].paths==paths:
  _families[family].used=_clock
  return _copy(_families[family].textures)
 # Decode the currently selected original first, matching the old failure
 # behavior; this texture also fills its period slot without a second decode.
 var selected_image:=preload("res://scripts/rebuild/raw_art.gd").read(paths[selected_index])
 if selected_image==null or selected_image.is_empty():return empty
 var selected:=ImageTexture.create_from_image(selected_image)
 var textures:Array[Texture2D]=[]
 var complete:=true
 for index in range(paths.size()):
  if index==selected_index:textures.append(selected);continue
  var pixels:=preload("res://scripts/rebuild/raw_art.gd").read(paths[index])
  if pixels==null or pixels.is_empty():textures.append(selected);complete=false
  else:textures.append(ImageTexture.create_from_image(pixels))
 # Failed period loads retain the old selected-image fallback, but are not
 # cached: a later successful load must not keep another period's fallback.
 if complete:
  _retain_family(family,paths,textures)
 return _copy(textures)

static func _retain_family(family:String,paths:Array[String],textures:Array[Texture2D])->void:
 _families[family]={"paths":paths.duplicate(),"textures":textures,"used":_clock}
 _trim_to(MAX_FAMILIES)

# Once the final letter is sent there is no street to return to. Retire the
# least recently used panorama first, keeping uploads off the credit roll.
static func retire_for_film() -> bool:
 if _preparing:return false
 if not _families.is_empty():
  _trim_to(_families.size()-1)
  return false
 _water_frames.clear()
 return true

static func _trim_to(limit: int) -> void:
 while _families.size()>limit:
  var oldest:=""
  var age:=_clock+1
  for key:String in _families:
   if int(_families[key].used)<age:oldest=key;age=int(_families[key].used)
  _families.erase(oldest)

static func _copy(textures:Array)->Array[Texture2D]:
 var result:Array[Texture2D]=[]
 result.assign(textures)
 return result

# Keep a small CPU copy for pointer tests at the same lifetime as its street.
# This runs after texture upload, so the original shader mask stays intact.
static func _sky_mask(image:Image)->Image:
 var mask:Image=image.duplicate()
 mask.resize(maxi(1,image.get_width()>>2),maxi(1,image.get_height()>>2),Image.INTERPOLATE_BILINEAR)
 return mask

static func sky_mask(family:String)->Image:
 return _families.get(family,{}).get("sky_mask")

static func auxiliary(family:String,path:String)->Texture2D:
 if _water_frames.has(path):return _water_frames[path]
 # These original masks/frames are immutable, just like the panoramas. Keep
 # them in the same two-family lifetime rather than decoding and uploading
 # several full-width masks on every return to a street.
 if _families.has(family):
  var assets:Dictionary=_families[family].get("auxiliary",{})
  if assets.has(path):return assets[path]
  var previous:=_other_foreground(family,path)
  if previous!=null:
   assets[path]=previous
   _families[family].auxiliary=assets
   return previous
 var pixels:=preload("res://scripts/rebuild/raw_art.gd").read(path)
 if pixels==null or pixels.is_empty():return null
 var texture:=ImageTexture.create_from_image(pixels)
 if _is_spray(path):
  _water_frames[path]=texture
  return texture
 if _families.has(family):
  if not _families[family].has("auxiliary"):_families[family].auxiliary={}
  _families[family].auxiliary[path]=texture
  if path.ends_with("_cloud_clearance.png"):_families[family].sky_mask=_sky_mask(pixels)
 return texture

static func derived_textures(family:String,key:String,sources:Array[Texture2D],signature:String="")->Array[Texture2D]:
 # Runtime registration/repair results share the same bounded family lifetime.
 # Source identity and geometry keep a caller with different input from reusing
 # a derivative made for another painting or fountain placement.
 if not _families.has(family):return []
 var derivatives:Dictionary=_families[family].get("derived",{})
 var entry:Dictionary=derivatives.get(key,{})
 if entry.is_empty() or entry.sources!=sources or entry.signature!=signature:return []
 return _copy(entry.textures)

static func retain_derived(family:String,key:String,sources:Array[Texture2D],textures:Array[Texture2D],signature:String="")->void:
 if not _families.has(family) or textures.is_empty():return
 for texture:Texture2D in textures:
  if texture==null:return
 if not _families[family].has("derived"):_families[family].derived={}
 _families[family].derived[key]={"sources":sources.duplicate(),"textures":textures.duplicate(),"signature":signature}

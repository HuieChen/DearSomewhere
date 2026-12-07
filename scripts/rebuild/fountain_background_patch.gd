extends TextureRect
# Derive each family's mask from its own noon source. Original Image
# objects and animation bytes are never modified. Insert immediately before the
# fountain node; call set_time_of_day alongside the road's existing time update.
const TextureCache=preload("res://scripts/rebuild/street_texture_cache.gd")
const Atmosphere=preload("res://scripts/rebuild/street_atmosphere.gd")
const Paint=preload("res://scripts/rebuild/fountain_paint.gd")
var patch_rect:Rect2i
var period_textures:Array[Texture2D]=[]
var patch_material:ShaderMaterial

func configure(sources:Array[Texture2D],fountain_rect_source_pixels:Rect2=Paint.BASE_FOUNTAIN,family:String="")->void:
 assert(sources.size()==4)
 var paint:=Paint.new(fountain_rect_source_pixels)
 patch_rect=paint.patch_rect
 period_textures=TextureCache.derived_textures(family,"fountain_background",sources,str(fountain_rect_source_pixels))
 if period_textures.is_empty():
  var images:Array[Image]=[]
  for source:Texture2D in sources:images.append(source.get_image())
  for pixels:Image in paint.build(images):
   period_textures.append(ImageTexture.create_from_image(pixels))
  TextureCache.retain_derived(family,"fountain_background",sources,period_textures,str(fountain_rect_source_pixels))
 expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 position=Vector2(patch_rect.position)*1.5
 size=Vector2(patch_rect.size)*1.5
 patch_material=ShaderMaterial.new()
 var patch_shader:=Shader.new()
 patch_shader.code="shader_type canvas_item; render_mode unshaded; uniform sampler2D next_art : source_color, filter_linear, repeat_disable; uniform float light_mix=0.0; void fragment(){COLOR=mix(texture(TEXTURE,UV),texture(next_art,UV),light_mix);}"
 patch_material.shader=patch_shader
 material=patch_material
 set_time_of_day(720.0)

func set_time_of_day(value:float)->void:
 if period_textures.size()!=4:return
 var blend:=Atmosphere.time_pair(fposmod(value,1440.0))
 texture=period_textures[int(blend.x)]
 patch_material.set_shader_parameter("next_art",period_textures[int(blend.y)])
 patch_material.set_shader_parameter("light_mix",blend.z)

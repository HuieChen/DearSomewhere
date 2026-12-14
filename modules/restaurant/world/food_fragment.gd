extends Node2D
const Volume = preload("res://modules/restaurant/domain/cut_volume.gd")
const Finish = preload("res://modules/restaurant/assets/ingredient_finish.gd")
var _detail: Node2D
var _bounds: Rect2
var _last_liquid := -1.0

var definition: Dictionary = {}
var polygon: = PackedVector2Array()
var art_offset: = Vector2.ZERO
var cut: = true
var heat := 0.0:
	set(value):
		if is_equal_approx(heat, value): return
		heat = value
		queue_redraw()
var softness := 0.0
var cut_style := "slice"
var cut_variant := 0
var source_fraction := 0.5
var thermal: Dictionary = {}
var coating: Dictionary = {}
var _skin: Polygon2D
var source_rect := Rect2()
var _last_appearance: Dictionary = {}
var _sections:Array=[]
var _volume_profile:Dictionary={}
var _volume_faces:Array[Polygon2D]=[]
var _volume_root:Node2D
var _inside:Texture2D
var _view_angle:=INF
var _view_soft:=-1.0
var _visible_volume:Array=[]

func _ready() -> void:
	var library = preload("res://modules/restaurant/assets/sprite_library.gd")
	var source_scale: Vector2 = library.displayed_scale(definition)
	var source: Texture2D = library.food(library.art_id(definition))
	source_rect = library.fit(source, Vector2.ZERO, Vector2(78, 78))
	source_rect = Rect2(source_rect.position * source_scale, source_rect.size * source_scale)
	# Direct polygon UVs cut the original silhouette in one draw. Each fragment
	# used to allocate a separate clipping surface containing a full food image.
	_volume_root = Node2D.new()
	_volume_root.name = "FoodVolume"
	add_child(_volume_root)
	_inside = preload("res://modules/restaurant/assets/cut_state_library.gd").interior_texture(str(definition.get("id","")))
	_volume_profile = Volume.profile(definition)
	_sections = Volume.sections(polygon,art_offset,source_scale,definition,library)
	_skin = _textured_face(source)
	for section in _sections:
		var face:=Polygon2D.new()
		face.antialiased=true
		face.texture=_inside
		face.material=_skin.material if _inside else null
		_volume_root.add_child(face)
		_volume_faces.append(face)
	_bounds = Rect2(polygon[0],Vector2.ZERO) if not polygon.is_empty() else Rect2()
	for v in polygon: _bounds = _bounds.expand(v)
	_detail = Node2D.new()
	_detail.draw.connect(_paint_interior)
	add_child(_detail)
	_update_face()
	queue_redraw()

func _textured_face(texture: Texture2D) -> Polygon2D:
	var face := Polygon2D.new()
	face.antialiased = true
	face.polygon = polygon
	face.texture = texture
	var uv := PackedVector2Array()
	for point in polygon: uv.append((point - art_offset - source_rect.position) / source_rect.size * texture.get_size())
	face.uv = uv
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://modules/restaurant/assets/cooking_surface.gdshader")
	face.material = shader
	add_child(face)
	return face

func _process(_delta: float) -> void:
	_update_face()
	var soft:float=float(_last_appearance.get("softened",0.0))
	if not is_finite(_view_angle) or absf(angle_difference(_view_angle,global_rotation))>.004 or absf(soft-_view_soft)>.01:
		_refresh_volume()

func _update_face() -> void:
	var appearance := preload("res://modules/restaurant/assets/cooking_appearance.gd").surface(definition, heat, thermal, coating)
	var liquid := float(thermal.get("liquid_kg",0.0))
	if appearance == _last_appearance and liquid == _last_liquid: return
	_last_liquid = liquid
	var softened := Finish.breakdown(thermal)
	_skin.self_modulate.a = 1.0-softened
	_volume_root.modulate.a = 1.0-softened
	_detail.queue_redraw()
	for key in appearance:
		if appearance[key] != _last_appearance.get(key): _skin.material.set_shader_parameter(key, appearance[key])
	_last_appearance = appearance
	queue_redraw()

func _refresh_volume() -> void:
	_view_angle=global_rotation
	_view_soft=float(_last_appearance.get("softened",0.0))
	_visible_volume=Volume.visible(_sections,global_rotation,source_rect,art_offset,_volume_profile,_last_appearance)
	for i in _volume_faces.size():
		var face:Polygon2D=_volume_faces[i]
		face.visible=i<_visible_volume.size()
		if not face.visible:continue
		var section:Dictionary=_visible_volume[i]
		face.polygon=section.polygon
		if _inside:
			var dimensions:Vector2=_inside.get_size()
			# Keep a repeated cut on the same interior, rather than putting a
			# complete new seed pattern on every tiny fragment.
			var axis:Vector2=(section.b-section.a).normalized()
			if axis.y<-.001 or (absf(axis.y)<.001 and axis.x<0):axis=-axis
			var extent:float=absf(axis.x)*source_rect.size.x+absf(axis.y)*source_rect.size.y
			var origin:Vector2=art_offset+source_rect.get_center()
			var u0:float=clampf(.5+(section.a-origin).dot(axis)/maxf(extent,.001),0,1)
			var u1:float=clampf(.5+(section.b-origin).dot(axis)/maxf(extent,.001),0,1)
			var edge:Vector2=section.b-section.a
			var denominator:float=edge.cross(section.down)
			var texels_per_unit:float=dimensions.x/maxf(extent,.001)
			var vertical_texels:float=minf(dimensions.y*.8,section.depth*texels_per_unit)
			var uv:=PackedVector2Array()
			for vertex:Vector2 in face.polygon:
				var relative:Vector2=vertex-section.a
				var u:float=relative.cross(section.down)/denominator
				var v:float=edge.cross(relative)/denominator
				uv.append(Vector2(lerpf(u0,u1,u)*dimensions.x,dimensions.y*float(_volume_profile.get("sample_row",.5))+(v-.5)*vertical_texels))
			face.uv=uv
			face.color=Color(.87,.85,.81,1)
		else:
			var cooked:float=float(_last_appearance.get("cooked",0.0))
			var charred:float=float(_last_appearance.get("charred",0.0))
			face.color=(_volume_profile.flesh as Color).lerp(Color("b5a181"),cooked*.3).lerp(Color("3c3026"),charred)
	_detail.queue_redraw()
	queue_redraw()

func _paint_interior() -> void:
	if _volume_profile.has("pattern"):
		var wet := float(_last_appearance.get("juice_amount",0.0))
		var cooked := float(_last_appearance.get("cooked",0.0))
		if Finish.breakdown(thermal)<.70:
			for section:Dictionary in _visible_volume:
				Finish.section(_detail,section,_volume_profile,_inside!=null,wet,cooked)
	if _last_liquid > .000001:
		Finish.pool(_detail,thermal,definition,_bounds.get_center(),_bounds.size*.49)

func volume_surfaces() -> Array:
	if not is_instance_valid(_skin):return []
	if not is_finite(_view_angle) or absf(angle_difference(_view_angle,global_rotation))>.004:
		_refresh_volume()
	return _visible_volume.duplicate(true)


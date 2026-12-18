extends Node2D
const Volume = preload("res://modules/restaurant/domain/cut_volume.gd")
const Finish = preload("res://modules/restaurant/assets/ingredient_finish.gd")
var _detail: Node2D
var _pool: Node2D
var _center := Vector2.ZERO
var _rim := PackedVector2Array()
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
var _sections_ready := false
var _volume_profile:Dictionary={}
var _volume_faces:Array[Polygon2D]=[]
var _volume_root:Node2D
var _inside:Texture2D
var _view_angle:=INF
var _view_soft:=-1.0
var _edge_soft:=-1.0
var _visible_volume:Array=[]

# A fragment may be shown in the world, close-up and shadow at once.
# Only the cut intervals are common. Each view writes its own softened rim.
func copy_sections_to(view:Node2D) -> void:
	if not _sections_ready: return
	view._sections = _sections.duplicate(true)
	view._sections_ready = true

func _ready() -> void:
	var library = preload("res://modules/restaurant/assets/sprite_library.gd")
	var source_scale: Vector2 = library.displayed_scale(definition)
	var source: Texture2D = library.food(library.art_id(definition))
	source_rect = library.fit(source, Vector2.ZERO, Vector2(78, 78))
	source_rect = Rect2(source_rect.position * source_scale, source_rect.size * source_scale)
	# Direct polygon UVs cut the original silhouette in one draw. Each fragment
	# used to allocate a separate clipping surface containing a full food image.
	for vertex in polygon: _center+=vertex
	if polygon.size()>0: _center/=polygon.size()
	_pool = Node2D.new()
	_pool.draw.connect(_paint_pool)
	add_child(_pool)
	_volume_root = Node2D.new()
	_volume_root.name = "FoodVolume"
	add_child(_volume_root)
	_inside = preload("res://modules/restaurant/assets/cut_state_library.gd").interior_texture(str(definition.get("id","")))
	_volume_profile = Volume.profile(definition)
	if not _sections_ready:
		_sections = Volume.sections(polygon,art_offset,source_scale,definition,library)
		_sections_ready = true
	_skin = _textured_face(library.surface_paint(library.art_id(definition), source))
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
	face.texture = texture
	_shape_skin(face,0.)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://modules/restaurant/assets/cooking_surface.gdshader")
	face.material = shader
	add_child(face)
	return face

func _shape_skin(face: Polygon2D, soft: float) -> void:
	_edge_soft = soft
	var points := Volume.cut_skin(polygon,_sections,_center,art_offset,_volume_profile,soft)
	face.polygon = points
	var uv := PackedVector2Array()
	var size := face.texture.get_size()
	for point in points: uv.append((point - art_offset - source_rect.position) / source_rect.size * size)
	face.uv = uv

func _process(_delta: float) -> void:
	_update_face()
	var soft:=_edge_softness()
	if not is_finite(_view_angle) or absf(angle_difference(_view_angle,global_rotation))>.004 or absf(soft-_view_soft)>.01:
		_refresh_volume()

func _update_face() -> void:
	var appearance := preload("res://modules/restaurant/assets/cooking_appearance.gd").surface(definition, heat, thermal, coating)
	var liquid := float(thermal.get("liquid_kg",0.0))
	if appearance == _last_appearance and liquid == _last_liquid: return
	_last_liquid = liquid
	var softened := Finish.breakdown(thermal)
	# Retreat into the portion's own juice. Its physical hull already models
	# the softened solids and the fluid remaining in this same portion.
	var fraction := float(thermal.get("converted_kg",0.0))/maxf(.000001,float(thermal.get("initial_kg",.1)))
	var solid := sqrt(maxf(.012,1.0-fraction))
	var size := Vector2(1.-.48*softened,1.-.65*softened)*solid
	var alpha := 1.-.83*softened
	if liquid>.000001:
		if _rim.is_empty(): _rim = Finish.boundary(polygon,_center)
		alpha *= 1.-.85*smoothstep(.72,.96,fraction)
	for node:Node2D in [_skin,_volume_root,_detail]:
		node.scale = size
		node.position = _center*(Vector2.ONE-size)
		node.modulate.a = alpha
	_pool.queue_redraw()
	_detail.queue_redraw()
	for key in appearance:
		if appearance[key] != _last_appearance.get(key): _skin.material.set_shader_parameter(key, appearance[key])
	_last_appearance = appearance
	queue_redraw()

func _edge_softness() -> float:
	return clampf(maxf(softness,float(_last_appearance.get("softened",0.0))),0.,1.)

func _refresh_volume() -> void:
	_view_angle=global_rotation
	_view_soft=_edge_softness()
	if absf(_view_soft-_edge_soft)>.015:
		_shape_skin(_skin,_view_soft)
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
			var browning := float(_last_appearance.get("browned",0.0))
			var flesh := _volume_profile.flesh as Color
			var tint := Color("f1c79b") if _last_appearance.get("food_profile")==1 else Color("ba944f")
			face.color=flesh.lerp(tint,cooked*.52).lerp(Color("97542d"),browning*.72).lerp(Color("3c3026"),charred)
	_detail.queue_redraw()
	queue_redraw()

func _paint_interior() -> void:
	if _volume_profile.has("pattern"):
		var wet := float(_last_appearance.get("juice_amount",0.0))
		var cooked := float(_last_appearance.get("cooked",0.0))
		if Finish.breakdown(thermal)<.70:
			for section:Dictionary in _visible_volume:
				Finish.section(_detail,section,_volume_profile,_inside!=null,wet,cooked)

func _paint_pool() -> void:
	if _last_liquid > .000001:
		Finish.pool(_pool,thermal,definition,_center,_bounds.size*.49,_rim)

func fluid_hit(point: Vector2) -> bool:
	return Finish.contains(point,thermal,str(definition.get("id","")),_center,_bounds.size*.49,_rim)

func solid_point(point: Vector2) -> Vector2:
	return _skin.transform.affine_inverse()*point if is_instance_valid(_skin) else point

func volume_surfaces() -> Array:
	if not is_instance_valid(_skin):return []
	if not is_finite(_view_angle) or absf(angle_difference(_view_angle,global_rotation))>.004 or absf(_edge_softness()-_view_soft)>.01:
		_refresh_volume()
	var surfaces := _visible_volume.duplicate(true)
	if _volume_root.scale.is_equal_approx(Vector2.ONE): return surfaces
	for section in surfaces:
		section.a = _volume_root.transform * section.a
		section.b = _volume_root.transform * section.b
		section.polygon = _volume_root.transform * section.polygon
		section.down = _volume_root.transform.basis_xform(section.down)
		section.depth = section.down.length()
	return surfaces

extends Node2D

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

func _ready() -> void:
	var library = preload("res://modules/restaurant/assets/sprite_library.gd")
	var source_scale: Vector2 = library.displayed_scale(definition)
	var source: Texture2D = library.food(library.art_id(definition))
	source_rect = library.fit(source, Vector2.ZERO, Vector2(78, 78))
	source_rect = Rect2(source_rect.position * source_scale, source_rect.size * source_scale)
	# Direct polygon UVs cut the original silhouette in one draw. Each fragment
	# used to allocate a separate clipping surface containing a full food image.
	_skin = _textured_face(source)
	_update_face()
	queue_redraw()

func _textured_face(texture: Texture2D) -> Polygon2D:
	var face := Polygon2D.new()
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

func _update_face() -> void:
	var appearance := preload("res://modules/restaurant/assets/cooking_appearance.gd").surface(definition, heat, thermal, coating)
	if appearance == _last_appearance: return
	for key in appearance:
		if appearance[key] != _last_appearance.get(key): _skin.material.set_shader_parameter(key, appearance[key])
	_last_appearance = appearance
	queue_redraw()

# Cut boundaries are supplied only by the clipped original artwork.
# No perimeter strokes, coloured seam or extruded strip is drawn here.

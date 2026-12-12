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
var _flesh: Color
var _edge_runs: Array[PackedVector2Array] = []
var source_rect := Rect2()
var _last_appearance: Dictionary = {}
var _cut_view_angle := 0.0

func _ready() -> void:
	var library = preload("res://modules/restaurant/assets/sprite_library.gd")
	var source_scale: Vector2 = library.displayed_scale(definition)
	var source: Texture2D = library.food(library.art_id(definition))
	source_rect = library.fit(source, Vector2.ZERO, Vector2(78, 78))
	source_rect = Rect2(source_rect.position * source_scale, source_rect.size * source_scale)
	# Direct polygon UVs cut the original silhouette in one draw. Each fragment
	# used to allocate a separate clipping surface containing a full food image.
	_skin = _textured_face(source)
	_build_cut_edges(library, source_scale)
	_cut_view_angle = global_rotation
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
	if not _edge_runs.is_empty() and absf(angle_difference(_cut_view_angle,global_rotation))>.008:
		_cut_view_angle = global_rotation
		queue_redraw()

func _update_face() -> void:
	var appearance := preload("res://modules/restaurant/assets/cooking_appearance.gd").surface(definition, heat, thermal, coating)
	if appearance == _last_appearance: return
	for key in appearance:
		if appearance[key] != _last_appearance.get(key): _skin.material.set_shader_parameter(key, appearance[key])
	_last_appearance = appearance
	_flesh = preload("res://modules/restaurant/assets/cooking_appearance.gd").edge_color(definition, appearance)
	queue_redraw()

func _build_cut_edges(library: Script, scale_factor: Vector2) -> void:
	var id: String = library.art_id(definition)
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i+1) % polygon.size()]
		var length := a.distance_to(b)
		if length < 2.0: continue
		var normal := (b-a).normalized().orthogonal() * 1.6
		var count := maxi(2, ceili(length/1.4))
		var run_start := -1
		for j in range(count+1):
			var p := a.lerp(b,(j+.5)/count)
			var skin_on_both_sides := j < count and minf(library.alpha_at(id,(p+normal-art_offset)/scale_factor), library.alpha_at(id,(p-normal-art_offset)/scale_factor)) > .48
			if skin_on_both_sides and run_start < 0: run_start = j
			if not skin_on_both_sides and run_start >= 0:
				_edge_runs.append(PackedVector2Array([a.lerp(b,float(run_start)/count),a.lerp(b,float(j)/count)]))
				run_start = -1

func _draw() -> void:
	# The cut surface softens independently of the printed skin. Only paint
	# uninterrupted cut runs, so a slit between stems remains transparent.
	var soft := float(_last_appearance.get("softened",0.0))
	var depth := clampf(sqrt(maxf(source_fraction,.001))*7.4,1.0,5.5)*lerpf(1.0,.63,soft)
	var down := Vector2(0,depth).rotated(-_cut_view_angle)
	for edge in _edge_runs:
		var a := edge[0]
		var b := edge[1]
		if absf((b-a).cross(down)) > .05:
			draw_colored_polygon(PackedVector2Array([a,b,b+down,a+down]),_flesh.darkened(.16))
			draw_colored_polygon(PackedVector2Array([a,b,b+down*.58,a+down*.58]),_flesh)
		draw_line(a,b,_flesh,.72,true)

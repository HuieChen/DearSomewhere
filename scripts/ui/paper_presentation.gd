extends RefCounted
## One restrained material language for the existing paper surfaces.
const MOTION := &"paper_presentation_motion"

static func cancel(surface:Control)->void:
	if not is_instance_valid(surface) or not surface.has_meta(MOTION):return
	var previous:Tween=surface.get_meta(MOTION)
	if previous!=null and previous.is_valid():previous.kill()
	surface.remove_meta(MOTION)

static func fade_in(surface:Control)->void:
	_reveal(surface,.16)

static func leave(surface:Control,finished:Callable)->void:
	if not is_instance_valid(surface) or not surface.is_inside_tree():return
	cancel(surface)
	var motion:=surface.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	surface.set_meta(MOTION,motion)
	motion.tween_property(surface,"modulate:a",0.0,.12*clampf(surface.modulate.a,.35,1.0))
	motion.tween_callback(surface.remove_meta.bind(MOTION))
	motion.tween_callback(finished)

static func enter(surface:Control)->void:
	_reveal(surface,.18)

static func _reveal(surface:Control,duration:float)->void:
	if not is_instance_valid(surface) or not surface.is_inside_tree():return
	# A second request or a reversed dismissal continues from the visible ink.
	var continuing:=surface.has_meta(MOTION)
	cancel(surface)
	if not continuing:surface.modulate.a=0.0
	var motion:=surface.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	surface.set_meta(MOTION,motion)
	motion.tween_property(surface,"modulate:a",1.0,duration*clampf(1.0-surface.modulate.a,.35,1.0))
	motion.tween_callback(surface.remove_meta.bind(MOTION))

static func backing(color:Color)->StyleBoxFlat:
	var paper:=StyleBoxFlat.new()
	paper.bg_color=color
	paper.border_color=Color("dbcfb7")
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(3)
	paper.shadow_color=Color(.12,.16,.15,.22)
	paper.shadow_size=18
	paper.shadow_offset=Vector2(0,9)
	return paper

static var _surround: ShaderMaterial

static func shade_material() -> ShaderMaterial:
	if _surround == null:
		_surround = ShaderMaterial.new()
		_surround.shader = preload("res://scripts/ui/paper_surround.gdshader")
	return _surround

static func draw_map_sheet(canvas: CanvasItem, artwork: Texture2D, bounds: Rect2) -> void:
	var scale_factor := bounds.size.y / 800.0
	for distance: float in [6.0, 3.0, 1.0]:
		var cast := Rect2(bounds.position + Vector2(0.5, 1.0) * distance * scale_factor, bounds.size)
		canvas.draw_texture_rect(artwork, cast, false, Color(0.14, 0.11, 0.08, 0.075))
	canvas.draw_texture_rect(artwork, bounds, false)

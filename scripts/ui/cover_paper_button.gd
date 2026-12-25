extends Button
## The supplied lettering is an atlas, not redrawn text. Animate only this
## visual so the hit rectangle stays still during hover, focus and press.
signal paper_hovered
const START_INK := Color("5c9fae")
const PAINTED_ENGLISH_INK := Color("9bccd5")
# An extra tag borrows paper from the atlas but has no painted English title.
var print_both_languages:=false
var art:TextureRect
var translated_ink:Label
var blank_ink:ShaderMaterial
static var _tag_shader:Shader
var _motion:Tween
var _confirming:=false
var _held:=false
var _armed:=false
var _pointer_focus:=false

func configure(texture:Texture2D,region:Rect2,label:String)->void:
	set_meta("owns_interaction_feedback",true)
	text=label # Retain the semantic Button label; visible ink comes from the art.
	for state:String in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for state:String in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color","font_outline_color","font_shadow_color"]:
		add_theme_color_override(state,Color.TRANSPARENT)
	add_theme_constant_override("outline_size",0)
	mouse_default_cursor_shape=Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	focus_mode=Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	var atlas:=AtlasTexture.new();atlas.atlas=texture;atlas.region=region;atlas.filter_clip=true
	art=TextureRect.new();art.name="AuthoredPaper";art.texture=atlas
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_SCALE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE;art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(art);art.size=size;art.pivot_offset=size*.5
	mouse_entered.connect(_pointer_entered)
	mouse_exited.connect(_pointer_exited)
	focus_entered.connect(func():_refresh(true))
	focus_exited.connect(func():_held=false;_refresh())
	button_down.connect(_press_paper)
	button_up.connect(func():_held=false;_refresh())
	_arm.call_deferred()

func localize(locale:String, label:String, is_exit:bool=false, custom_ink:bool=false)->void:
	text=label
	if locale!="zh" and not custom_ink and not print_both_languages:
		art.material=null
		if is_instance_valid(translated_ink):translated_ink.hide()
		return
	if not is_instance_valid(translated_ink):
		if _tag_shader==null:
			_tag_shader=Shader.new()
			_tag_shader.code="""
shader_type canvas_item;
uniform vec4 lettering_bounds;
uniform bool slanted_tag = false;
uniform bool colored_stock = false;
uniform vec4 stock_ink : source_color;
varying vec4 paper_tint;
void vertex() {
    paper_tint = COLOR;
}
void fragment() {
    vec4 texel = texture(TEXTURE, UV);
    vec2 ink_uv = UV;
    if (slanted_tag) {
        ink_uv.y += UV.x * 0.23;
    }
    if (all(greaterThan(ink_uv, lettering_bounds.xy)) && all(lessThan(ink_uv, lettering_bounds.zw))) {
        if (texel.g > 0.56) {
            texel.rgb = vec3(0.994);
        }
    }
    if (colored_stock) {
        texel.rgb = stock_ink.rgb * mix(0.71, 1.0, smoothstep(0.31, 0.96, texel.g));
    }
    COLOR = texel * paper_tint;
}
"""
		blank_ink=ShaderMaterial.new()
		# Share just the program. Each paper still owns its own bounds and tint.
		blank_ink.shader=_tag_shader
		# Follow the tilted paper, so clearing English ink cannot erase its bevel.
		blank_ink.set_shader_parameter("slanted_tag",is_exit)
		blank_ink.set_shader_parameter("lettering_bounds",Vector4(0.08,0.29,0.78,0.86) if is_exit else Vector4(0.13,0.13,0.83,0.77))
		translated_ink=Label.new()
		translated_ink.name="LocalizedInk"
		translated_ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
		translated_ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		translated_ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		PaperUI.contain_caption(translated_ink)
		translated_ink.add_theme_color_override("font_color",START_INK)
		translated_ink.add_theme_font_size_override("font_size",31 if is_exit else 44)
		art.add_child(translated_ink)
		translated_ink.size=Vector2(art.size.x*.72,art.size.y*.68)
		translated_ink.position=Vector2(art.size.x*(.07 if is_exit else .13),art.size.y*.10)
		if is_exit:
			translated_ink.pivot_offset=translated_ink.size*.5
			translated_ink.rotation=-.16
	art.material=blank_ink
	translated_ink.text=label
	if print_both_languages:
		translated_ink.add_theme_color_override("font_color",START_INK if locale=="zh" else PAINTED_ENGLISH_INK)
	if custom_ink:
		translated_ink.add_theme_font_override("font",PaperUI.ACTION_FONT)
		translated_ink.add_theme_color_override("font_color",Color("2e6472"))
		translated_ink.add_theme_font_size_override("font_size",27)
		translated_ink.position=Vector2(art.size.x*.10,art.size.y*.12)
		translated_ink.size=Vector2(art.size.x*.72,art.size.y*.66)
		translated_ink.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	translated_ink.show()

func use_start_ink_stock() -> void:
	blank_ink.set_shader_parameter("colored_stock",true)
	blank_ink.set_shader_parameter("stock_ink",START_INK)
	translated_ink.add_theme_color_override("font_color",Color.WHITE)

func _pointer_entered()->void:
	if disabled or focus_mode==Control.FOCUS_NONE:return
	_pointer_focus=true
	# One selected paper, shared by pointer and keyboard navigation.
	if not has_focus():grab_focus()
	else:_refresh(true)

func _pointer_exited()->void:
	if _pointer_focus and has_focus():release_focus()
	_pointer_focus=false
	_refresh()

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed:
		_pointer_focus=false

func _arm()->void:
	# A scene may leave before this deferred hover-sound warm-up runs.
	if not is_inside_tree() or is_queued_for_deletion():return
	await get_tree().create_timer(.35).timeout
	if not is_inside_tree() or is_queued_for_deletion():return
	_armed=true

func _press_paper() -> void:
	if disabled or _confirming:return
	_held = true
	if _motion and _motion.is_valid():_motion.kill()
	art.position = Vector2(0, 4)
	art.modulate = Color(.89, .92, .94)

func confirm_pickup() -> void:
	_confirming = true
	if _motion and _motion.is_valid():_motion.kill()
	_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(art, "position", Vector2(0, -8), .14)
	_motion.tween_property(art, "modulate", Color.WHITE, .14)
	await _motion.finished
	_confirming = false
	_refresh()

func _refresh(with_sound:bool=false)->void:
	if disabled or _confirming or _held:return
	if with_sound and _armed:paper_hovered.emit()
	if is_instance_valid(_motion):_motion.kill()
	_motion=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var offset := Vector2(0,-4) if has_focus() else Vector2.ZERO
	_motion.tween_property(art,"position",offset,.12)
	_motion.tween_property(art,"modulate",Color.WHITE,.12)

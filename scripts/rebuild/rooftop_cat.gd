extends Control
signal meowed
const Art=preload("res://scripts/rebuild/authored_dialogue_art.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
var allowed:Callable
var language:Callable
var hit:Button
var bubble:TextureButton
var caption:Label
var _until:=0
var _motion:Tween
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	process_priority=2 # The road moves its panorama at priority 1.
	hit=Button.new();hit.name="CatBody";hit.flat=true
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state:String in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	# The top half of the painted patch is sky and a thin curling tail.
	# Anchor to the head and back, present in all four lighting paintings.
	UI.place(hit,self,Rect2(Vector2(4,30)*1.5,Vector2(66,31)*1.5));hit.pressed.connect(_meow)
	bubble=TextureButton.new();bubble.name="CatBubble"
	bubble.texture_normal=Art.texture("cat_bubble.png")
	bubble.texture_click_mask=Art.bubble_mask
	var rim:=ShaderMaterial.new();rim.shader=preload("res://scripts/rebuild/cat_bubble_rim.gdshader")
	rim.set_shader_parameter("rim_color",Color("493450"));bubble.material=rim
	bubble.ignore_texture_size=true; bubble.stretch_mode=TextureButton.STRETCH_SCALE
	bubble.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	UI.place(bubble,hit,Rect2(6,-55,72,48))
	caption=UI.label(bubble,"...",Rect2(4,3,64,36),27,Color("4a3a32"))
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_OFF
	caption.clip_text=true;caption.size=Vector2(64,36)
	bubble.pressed.connect(_meow)
	for target:BaseButton in [hit,bubble]:
		target.mouse_entered.connect(func():_feedback(true))
		target.mouse_exited.connect(func():_feedback(false))
		target.focus_entered.connect(func():_feedback(true))
		target.focus_exited.connect(func():_feedback(false))
	hit.hide()

func _available()->bool:
	if not is_visible_in_tree() or (allowed.is_valid() and not allowed.call()):return false
	var road:=get_parent().get_parent() as Control
	if not is_instance_valid(road):return false
	var art:TextureRect=road.art
	if not is_instance_valid(art) or not art.is_visible_in_tree() or art.texture==null or art.modulate.a*art.self_modulate.a<.1:return false
	var local:=road.get_global_transform_with_canvas().affine_inverse()*hit.get_global_transform_with_canvas()
	return Rect2(Vector2.ZERO,road.size).encloses(local*Rect2(Vector2.ZERO,hit.size))

func _process(_delta:float)->void:
	var active:=_available()
	hit.visible=active
	bubble.visible=active
	if _until!=0 and Time.get_ticks_msec()>=_until:
		_until=0
		caption.text="...";caption.add_theme_font_size_override("font_size",27)
func _feedback(active:bool)->void:
	if not hit.is_visible_in_tree():return
	if _motion and _motion.is_valid():_motion.kill()
	_motion=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_property(bubble,"position:y",-58.0 if active else -55.0,.13)
func _meow()->void:
	if not _available():return
	if Time.get_ticks_msec()<_until:return
	_until=Time.get_ticks_msec()+1250
	caption.text="Meow!" if language.is_valid() and language.call()=="en" else "喵～"
	caption.add_theme_font_size_override("font_size",17)
	meowed.emit()
	if _motion and _motion.is_valid():_motion.kill()
	_motion=create_tween().set_trans(Tween.TRANS_SINE)
	_motion.tween_property(bubble,"position:y",-52.0,.07)
	_motion.tween_property(bubble,"position:y",-57.0,.14)
	_motion.tween_property(bubble,"position:y",-55.0,.16)

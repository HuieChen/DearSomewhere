extends Button
## Original transparent icons and native hand-inked paper labels.
const FONT=preload("res://assets/fonts/DearRounded.tres")
var texture_normal:Texture2D:
	set(value):
		texture_normal=value
		if is_instance_valid(_icon): _icon.texture=value
		queue_redraw()
var nameplate_texture:Texture2D
var source_content_size:=Vector2.ZERO
var _icon:TextureRect
var display_icon: Callable
var paint_icon: Callable
var caption:=""
var caption_size:=20
var shade:=1.0:
	set(value):shade=value;queue_redraw()
var lift:=0.0:
	set(value):lift=value;queue_redraw()
var _motion:Tween
var _hover:=false
var _held:=false
func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)
	flat=true
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(_pointer.bind(true))
	mouse_exited.connect(_pointer.bind(false))
	focus_entered.connect(_settle)
	focus_exited.connect(_settle)
	button_down.connect(_press)
	button_up.connect(_release)
	visibility_changed.connect(func():
		if not is_visible_in_tree():_reset())
	get_window().focus_exited.connect(_reset)
	resized.connect(queue_redraw)
	if texture_normal:
		_icon=TextureRect.new()
		_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_icon.texture=texture_normal
		_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		add_child(_icon)
func _reset()->void:
	if _motion and _motion.is_valid():_motion.kill()
	_held=false
	_hover=false
	shade=1.0
	lift=0.0
	set_process(false)
func _pointer(inside:bool)->void:
	_hover=inside
	if _held and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		# The icon comes back up immediately when the user drags away.
		# BaseButton still owns the actual click, including drag-back.
		if inside:_animate(.91,2.0,.062)
		else:_animate(1.0,0.0,.075)
	else:_settle()

func _press()->void:
	if disabled or not is_visible_in_tree():return
	_held=true
	set_process(true)
	shade=move_toward(shade,.91,.045)
	lift=move_toward(lift,2.0,.55)
	_animate(.91,2.0,.062)
func _release()->void:
	if not _held:return
	_held=false
	set_process(false)
	_settle()
func _process(_delta:float)->void:
	if disabled:_reset()
func _animate(amount:float,y:float,duration:float=0.14)->void:
	if disabled:return
	if _motion and _motion.is_valid():_motion.kill()
	_motion=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(self,"shade",amount,duration)
	_motion.tween_property(self,"lift",y,duration)
func _settle()->void:
	if disabled or not is_visible_in_tree():_reset();return
	if _held:return
	var active:=_hover or has_focus(true)
	_animate(1.04 if active else 1.0,-2.0 if active else 0.0,.12)
func keyboard_press()->void:
	_press()
	if _held:_motion.chain().tween_callback(_release)
func _draw()->void:
	draw_set_transform(size*.5+Vector2(0,lift))
	var base:=-size*.5
	var paper:=Rect2(base+Vector2(2,66),Vector2(size.x-4,28)) if texture_normal or paint_icon.is_valid() else Rect2(base+Vector2(3,3),size-Vector2(6,6))
	var pt:=caption_size
	# The six field tools share a narrow strip. Keep long names inside the
	# same patch even when the player switches language on the street.
	var on_bar:=nameplate_texture!=null and size==Vector2(80,108)
	if nameplate_texture:
		paper.size.y=paper.size.x*nameplate_texture.get_height()/nameplate_texture.get_width()
		if on_bar:
			paper.position.x=base.x-2
			paper.size.x=size.x+4
			paper.size.y=maxf(paper.size.y,31.0)
			pt=maxi(pt,21)
			while pt>15 and FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>paper.size.x-4:
				pt-=1
	var tint:=Color(1,1,1,0.48) if disabled else Color(shade,shade,shade)
	if texture_normal:
		var content:=source_content_size if source_content_size!=Vector2.ZERO else texture_normal.get_size()
		var ratio:=minf(60.0/content.x,60.0/content.y)
		var icon_size:=texture_normal.get_size()*ratio
		var art:=texture_normal
		if display_icon.is_valid():
			var to_pixels:=get_viewport().get_final_transform()*get_global_transform_with_canvas()
			art=display_icon.call(60.0*to_pixels.get_scale().abs().x)
		if is_instance_valid(_icon) and _icon.texture!=art:
			_icon.texture=art
		# A soft contact shadow anchors the original cutout above its paper label.
		var shadow_alpha:=clampf(.13+.018*lift,.09,.17)
		draw_texture_rect(art,Rect2(base+Vector2(size.x*.5,34-lift)-icon_size*.5,icon_size),false,Color(.20,.24,.19,shadow_alpha)*tint)
		if is_instance_valid(_icon):
			_icon.size=icon_size
			_icon.position=Vector2(size.x*.5,31+lift)-icon_size*.5
			_icon.modulate=tint
	elif paint_icon.is_valid():
		paint_icon.call(self,Vector2(size.x*.5,31+lift))
		draw_set_transform(size*.5+Vector2(0,lift))
	var p:=paper.position
	var w:=paper.size.x
	var h:=paper.size.y
	if nameplate_texture:
		if on_bar:
			draw_texture_rect(nameplate_texture,Rect2(p+Vector2(0,2),paper.size),false,Color("51302240")*tint)
		var active:=on_bar and not disabled and (_hover or has_focus(true))
		var stock:=Color("f8d6a5") if active else preload("res://scripts/ui/paper_ui.gd").STOCK_TINT
		draw_texture_rect(nameplate_texture,paper,false,stock*tint)
		if active:
			draw_line(p+Vector2(12,h-1),p+Vector2(w-12,h-1),Color("934229"),2.6,true)
	else:
		var contour:=PackedVector2Array()
		var radius:=minf(h*0.44,15.0)
		# Soft, slightly unequal curved corners keep the paper feel without cut-off tips.
		var radii:=[radius,radius*0.94,radius*1.02,radius*0.97]
		for corner in range(4):
			var r:float=radii[corner]
			var center:=p+Vector2(r if corner in [0,3] else w-r,r if corner in [0,1] else h-r)
			for step in range(9):
				var angle:=PI+float(corner)*PI*.5+float(step)*PI/16.0
				var softness:=0.22*sin(float(step)*PI/4.0+float(corner))
				contour.append(center+Vector2(cos(angle),sin(angle))*(r+softness))
		contour.append(contour[0])
		var shadow:=PackedVector2Array()
		for point in contour:shadow.append(point+Vector2(0,2))
		draw_colored_polygon(shadow,Color(0.25,0.23,0.18,0.13)*tint)
		draw_colored_polygon(contour,Color("e7d7bc" if has_focus() else "fff3d9")*tint)
		draw_polyline(contour,Color("998266")*tint,1.1,true)
	var text_size:=FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pt)
	var at:=p+Vector2((w-text_size.x)*.5,(h-FONT.get_height(pt))*.5+FONT.get_ascent(pt))
	draw_string(FONT,at,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color("513d30" if on_bar else "665240")*tint)

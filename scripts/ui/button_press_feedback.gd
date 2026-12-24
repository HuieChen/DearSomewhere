extends Node2D
## One cancellable motion per button; interrupted input always releases the paper.
var _button:BaseButton
var _motion:Tween
var _rest_ink:=Color.WHITE
var _pressing:=false
var _depth:=2.0
var _paper_motion:Tween
var _paper_stock:StyleBoxTexture
var _shadow:StyleBoxTexture
var _rim:StyleBoxTexture
var _last_mode:=-1
var _focused:=false
var _restore_hand:=false

func _ready()->void:
	_button=get_parent() as BaseButton
	if _button==null:
		set_process(false)
		return
	_rest_ink=_button.self_modulate
	# A stationary hit area carries one painted silhouette. Only its paper edge
	# and cast shadow move, never the text or the neighbouring click targets.
	show_behind_parent=true
	_button.draw.connect(_sync_paper)
	_button.resized.connect(queue_redraw)
	_button.button_down.connect(_press)
	_button.button_up.connect(_release)
	_button.focus_exited.connect(_reset)
	_button.mouse_exited.connect(_outside)
	_button.mouse_entered.connect(_inside)
	_button.visibility_changed.connect(_visibility_changed)
	# A method on this child automatically disconnects when the button is freed.
	get_window().focus_exited.connect(_reset)
	set_process(false)

func _sync_paper()->void:
	if _button.disabled and _button.mouse_default_cursor_shape==Control.CURSOR_POINTING_HAND:
		_restore_hand=true
		_button.mouse_default_cursor_shape=Control.CURSOR_ARROW
	elif not _button.disabled and _restore_hand:
		_restore_hand=false
		if _button.mouse_default_cursor_shape==Control.CURSOR_ARROW:
			_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var stock:=_button.get_theme_stylebox("normal") as StyleBoxTexture
	if not stock or _button.get_meta("owns_interaction_feedback",false):
		if _paper_stock:
			_paper_stock=null
			queue_redraw()
		return
	var changed:=_paper_stock!=stock
	if changed:
		_paper_stock=stock
		_shadow=stock.duplicate() as StyleBoxTexture
		_shadow.modulate_color=Color("482c1c35")
		_rim=null
	var mode:=int(_button.get_draw_mode())
	var focus:=_button.has_focus(true) and not _button.disabled
	if not changed and mode==_last_mode and _focused==focus:return
	_last_mode=mode
	_focused=focus
	var target:=2.0
	if _button.disabled:target=0.0
	elif mode in [BaseButton.DRAW_PRESSED,BaseButton.DRAW_HOVER_PRESSED]:target=.5
	elif mode==BaseButton.DRAW_HOVER or focus:target=4.0
	_stop_edge()
	if changed or _button.disabled:
		_depth=target
	elif not is_equal_approx(_depth,target):
		_paper_motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_paper_motion.tween_method(_set_depth,_depth,target,.055 if target<1.0 else .12)
	queue_redraw()

func _stop_edge()->void:
	if _paper_motion and _paper_motion.is_valid():_paper_motion.kill()
	_paper_motion=null

func _set_depth(value:float)->void:
	_depth=value
	queue_redraw()

func _draw()->void:
	if not _paper_stock or _button.disabled:return
	var bounds:=Rect2(Vector2.ZERO,_button.size)
	_shadow.draw(get_canvas_item(),Rect2(Vector2(0,_depth),bounds.size))
	if _focused:
		if not _rim:
			_rim=_paper_stock.duplicate() as StyleBoxTexture
			_rim.modulate_color=_button.get_meta("paper_rim",Color("295f56"))
		_rim.draw(get_canvas_item(),bounds.grow(2.2))

func _press()->void:
	if _button.disabled or not _button.is_visible_in_tree():return
	_pressing=true
	set_process(true)
	_rest_ink=_button.self_modulate if _motion==null else _rest_ink
	# A press and release may both arrive before the next rendered frame.
	# Leave a visible contact even then, without scaling the label or hitbox.
	var contact:=_rest_ink*Color(.90,.92,.88)
	_button.self_modulate=_button.self_modulate.lerp(contact,.45)
	_animate(contact,.055)

func _outside()->void:
	if not _pressing or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):return
	_cancel_motion()
	_button.self_modulate=_rest_ink

func _inside()->void:
	if _pressing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):_press()

func _release()->void:
	if not _pressing:return
	_pressing=false
	set_process(false)
	_animate(_rest_ink,.115)

func _animate(target:Color,duration:float)->void:
	_cancel_motion()
	_motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_button,"self_modulate",target,duration)
	_motion.tween_callback(func():_motion=null)

func _cancel_motion()->void:
	if _motion!=null and _motion.is_valid():_motion.kill()
	_motion=null

func _reset()->void:
	_stop_edge()
	_last_mode=-1
	_focused=false
	_set_depth(2.0)
	var was_active := _pressing or _motion != null
	_cancel_motion()
	_pressing=false
	set_process(false)
	if was_active and is_instance_valid(_button):_button.self_modulate=_rest_ink

func _visibility_changed()->void:
	if not _button.is_visible_in_tree():_reset()

func _process(_delta:float)->void:
	# BaseButton has no disabled_changed signal. Poll only while held down.
	if _button.disabled:_reset()

func _exit_tree()->void:
	_reset()

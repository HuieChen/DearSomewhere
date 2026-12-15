extends Node
## One cancellable motion per button; interrupted input always releases the paper.
var _button:BaseButton
var _motion:Tween
var _rest_ink:=Color.WHITE
var _pressing:=false

func _ready()->void:
	_button=get_parent() as BaseButton
	if _button==null:
		set_process(false)
		return
	_rest_ink=_button.self_modulate
	_button.button_down.connect(_press)
	_button.button_up.connect(_release)
	_button.focus_exited.connect(_reset)
	_button.mouse_exited.connect(_outside)
	_button.mouse_entered.connect(_inside)
	_button.visibility_changed.connect(_visibility_changed)
	# A method on this child automatically disconnects when the button is freed.
	get_window().focus_exited.connect(_reset)
	set_process(false)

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

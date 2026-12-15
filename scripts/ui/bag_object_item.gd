extends Button
## Move the illustration inside a stationary pointer and keyboard target.
var artwork:Control
var _rest:Vector2
var _raised:=false
var _held:=false
var _motion:Tween

func _ready()->void:
	set_process(false)
	set_meta("owns_interaction_feedback",true)
	var empty:=StyleBoxEmpty.new()
	for state:String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		add_theme_stylebox_override(state,empty)
	mouse_exited.connect(set_raised.bind(false))
	focus_entered.connect(set_raised.bind(true))
	focus_exited.connect(func():
		if not is_hovered():set_raised(false))
	button_down.connect(_press)
	button_up.connect(_release)
	visibility_changed.connect(func():
		if not is_visible_in_tree():_reset())
	get_window().focus_exited.connect(_reset)

func attach_art(node:Control)->void:
	artwork=node
	_rest=artwork.position

func _gui_input(event:InputEvent)->void:
	# Enter and the map/notebook shortcuts must act on the previewed item.
	if disabled or not event is InputEventMouseMotion or event.button_mask!=0:return
	if not has_focus():grab_focus()
	else:set_raised(true)

func set_raised(raised:bool)->void:
	if not is_instance_valid(artwork) or raised==_raised:return
	_raised=raised
	if not _held:_settle()

func _press()->void:
	if not is_instance_valid(artwork) or disabled or not is_visible_in_tree():return
	_held=true
	set_process(true)
	# Keep contact immediate without jumping the full distance from hover.
	var contact:=_rest+Vector2.DOWN
	artwork.position=artwork.position.move_toward(contact,.65)
	_move(contact,.068)

func _process(_delta:float)->void:
	if disabled:_reset()

func _release()->void:
	if not _held:return
	_held=false
	set_process(false)
	_settle()

func _reset()->void:
	if _motion:_motion.kill()
	set_process(false)
	_held=false
	_raised=false
	if is_instance_valid(artwork):artwork.position=_rest

func _settle()->void:
	if not is_instance_valid(artwork):return
	if disabled or not is_visible_in_tree():_reset();return
	_move(_rest+Vector2.UP*(6 if _raised else 0),.115)

func _move(destination:Vector2,duration:float)->void:
	if _motion:_motion.kill()
	_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(artwork,"position",destination,duration)


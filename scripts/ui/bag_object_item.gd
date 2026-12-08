extends Button
## Move the illustration inside a stationary pointer and keyboard target.
var artwork:Control
var _rest:Vector2
var _raised:=false
var _motion:Tween

func _ready()->void:
	set_meta("owns_interaction_feedback",true)
	var empty:=StyleBoxEmpty.new()
	for state:String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		add_theme_stylebox_override(state,empty)
	mouse_exited.connect(set_raised.bind(false))
	focus_entered.connect(set_raised.bind(true))
	focus_exited.connect(func():
		if not is_hovered():set_raised(false))

func attach_art(node:Control)->void:
	artwork=node
	_rest=artwork.position

func set_raised(raised:bool)->void:
	if not is_instance_valid(artwork) or raised==_raised:return
	_raised=raised
	if _motion:_motion.kill()
	_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_motion.tween_property(artwork,"position",_rest+Vector2.UP*(6 if raised else 0),.16)


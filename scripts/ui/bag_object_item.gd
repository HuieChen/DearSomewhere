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
	focus_exited.connect(func():
		if not is_hovered():set_raised(false))

func attach_art(node:Control)->void:
	artwork=node
	_rest=artwork.position
	artwork.pivot_offset=artwork.size*.5

func set_raised(raised:bool)->void:
	if not is_instance_valid(artwork) or raised==_raised:return
	_raised=raised
	if _motion:_motion.kill()
	_motion=create_tween().set_parallel()
	# A single small overshoot on entry. Leaving simply sets the object down.
	_motion.set_trans(Tween.TRANS_BACK if raised else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var duration:=.24 if raised else .14
	_motion.tween_property(artwork,"position",_rest+Vector2.UP*(8 if raised else 0),duration)
	_motion.tween_property(artwork,"scale",Vector2.ONE*(1.065 if raised else 1.0),duration)

func _draw()->void:
	if has_focus() and not is_hovered():
		var y:=size.y-3.0
		draw_line(Vector2(size.x*.40,y),Vector2(size.x*.60,y),Color("426f68"),2.5,true)

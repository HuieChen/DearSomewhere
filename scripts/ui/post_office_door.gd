extends Button
## The whole painted doorway stays clickable, with a thin contour on hover.
signal activated
var interaction_allowed:Callable
func _ready()->void:
	flat=true
	action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state:String in ["normal","hover","pressed","hover_pressed","focus","disabled"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	pressed.connect(_activate)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
func _process(_delta:float)->void:
	var blocked:bool=interaction_allowed.is_valid() and not interaction_allowed.call()
	if disabled!=blocked:
		disabled=blocked
		mouse_default_cursor_shape=Control.CURSOR_ARROW if blocked else Control.CURSOR_POINTING_HAND
		queue_redraw()
func _draw()->void:
	if disabled or not (is_hovered() or has_focus()):return
	var edge:=PackedVector2Array([
		Vector2(.036,.025),Vector2(.95,.033),Vector2(.956,.988),
		Vector2(.039,.988),Vector2(.036,.025)
	])
	for i:int in edge.size():edge[i]*=size
	draw_polyline(edge,Color(.23,.19,.14,.44),5.6,true)
	draw_polyline(edge,Color(.995,.982,.943,.96),3.2,true)
func _activate()->void:
	if interaction_allowed.is_valid() and not interaction_allowed.call():return
	activated.emit()

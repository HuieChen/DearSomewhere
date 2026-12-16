extends Button
## The lower edge of the order pad lifts towards the cook.
const UI = preload("res://scripts/ui/paper_ui.gd")
var english := false
var curl := 0.0
var _motion: Tween

func owns_interaction_feedback() -> bool:
	return true

func _ready() -> void:
	name = "TruckRecipes"
	flat = true
	position = Vector2(1112,193)
	size = Vector2(194,228)
	accessibility_name = "Recipes" if english else "我的菜谱"
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","pressed","hover","hover_pressed","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for update:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up,visibility_changed]:
		update.connect(_defer_update)

func _defer_update() -> void:
	_update.call_deferred()

func _update() -> void:
	if not is_inside_tree(): return
	if _motion: _motion.kill()
	var active := is_visible_in_tree() and (is_hovered() or has_focus(true))
	var aim := (0.2 if is_pressed() else 1.0) if active else 0.0
	_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_method(func(v:float):curl=v;queue_redraw(),curl,aim,.13)

func _draw() -> void:
	var ink := Color("6b432b")
	var d := 6.0*curl
	var p := Vector2(91,81-d*.55)
	# A little open book printed in the same ink as its title.
	for side:float in [-1.0,1.0]:
		var edge := PackedVector2Array([p+Vector2(0,-20),p+Vector2(12*side,-27),p+Vector2(36*side,-28),p+Vector2(36*side,17),p+Vector2(12*side,19),p+Vector2(0,26),p+Vector2(0,-20)])
		draw_polyline(edge,ink,3.2,true)
		for line in 3:
			var at := p+Vector2(side*10,-11+line*10)
			draw_line(at,at+Vector2(side*17,-3),ink,2,true)
	draw_string(UI.ACTION_FONT,Vector2(0,155-d),"Recipes" if english else "我的菜谱",HORIZONTAL_ALIGNMENT_CENTER,182,32,ink)
	var base := Vector2(177,220)
	var fold_size := 25.0+curl*24.0
	var left := base-Vector2(fold_size,1)
	var top := base-Vector2(0,fold_size)
	var folded := base-Vector2(fold_size*.91,fold_size*.95)
	draw_colored_polygon(PackedVector2Array([top,folded+Vector2(-4,5),left]),Color("70493440"))
	draw_colored_polygon(PackedVector2Array([top,folded,left]),Color("ffefc9"))
	draw_line(top,left,Color("af7956"),2,true)

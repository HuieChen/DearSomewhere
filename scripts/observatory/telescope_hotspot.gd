extends Control
signal requested
const Space=preload("res://scripts/observatory/nebula_space.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const FOOT:=Vector2(7080,872)
const RECT:=Rect2(6996,450,180,255)
var road:Control
var locale:="zh"
var hit:Button
var hint:Button

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	hit=Button.new();hit.name="TelescopeLens";hit.flat=true
	hit.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	hit.tooltip_text="望远镜" if locale=="zh" else "Telescope"
	hit.accessibility_name=hit.tooltip_text
	for state in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(hit,self,RECT)
	hit.pressed.connect(approach)
	hint=UI.paper_action(self,"E  望远镜" if locale=="zh" else "E  Telescope",Rect2(6970,712,225,58),enter)
	hint.name="TelescopeEntryHint"
	hint.hide()

func near()->bool:
	return is_instance_valid(road) and absf(road.courier.foot.x-FOOT.x)<230

func _process(_delta:float)->void:
	var allowed:bool=is_instance_valid(road) and road.can_interact.call()
	hit.disabled=not allowed
	hint.visible=allowed and (near() or hit.is_hovered() or hit.has_focus() or hint.is_hovered() or hint.has_focus())
	hint.focus_mode=FOCUS_ALL if hint.visible else FOCUS_NONE

func try_shortcut()->bool:
	if not is_instance_valid(road) or not road.can_interact.call():
		return false
	if not (hint.is_visible_in_tree() or hit.is_hovered() or near()):
		return false
	enter()
	return true

func enter()->void:
	if is_instance_valid(road) and road.can_interact.call():
		requested.emit()

func approach()->void:
	if not is_instance_valid(road) or not road.can_interact.call():return
	Space.prepare_sky()
	road.courier.walk_to(FOOT,func():
		if is_inside_tree():enter())

func _exit_tree()->void:
	Space.release_sky()

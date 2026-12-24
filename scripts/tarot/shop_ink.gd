extends RefCounted
## Local to Xia's counter. The paper cuts and button feedback still belong to PaperUI.
const UI = preload("res://scripts/ui/paper_ui.gd")
const INK := Color("50385e")
const TEXT := Color("44354a")
const FOCUS := Color("634276")
const LILAC := Color("dac1ef")
const PALE := Color("f2e6fa")

static func letter(button:Button) -> void:
	for state:String in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var color := INK
		match state:
			"focus","hover": color = Color("622d72")
			"pressed","hover_pressed": color = Color("371f46")
			"disabled": color = Color("75657b")
		button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",color)
		button.add_theme_color_override("icon_"+state+"_color",color)
	if not button.get_theme_stylebox("focus") is StyleBoxTexture:
		button.add_theme_stylebox_override("focus",UI.ink_focus(Color(FOCUS,.13)))

static func dress(button:Button, primary:=false) -> Button:
	letter(button)
	button.set_meta("paper_rim",FOCUS)
	var tint := LILAC if primary else PALE
	for state:String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var stock := button.get_theme_stylebox(state) as StyleBoxTexture
		if not stock: continue
		var sheet := stock.duplicate() as StyleBoxTexture
		sheet.modulate_color = tint
		match state:
			"hover": sheet.modulate_color = tint.lightened(.46)
			"pressed","hover_pressed": sheet.modulate_color = tint.darkened(.09)
			"disabled": sheet.modulate_color = Color(PALE,.74)
			"focus": sheet.modulate_color = Color(FOCUS,.12)
		button.add_theme_stylebox_override(state,sheet)
	return button

static func paper_action(parent:Node, caption:String, at:Rect2, callback:Callable, primary:=false) -> Button:
	return dress(UI.paper_action(parent,caption,at,callback,primary),primary)

static func ink_action(parent:Node, caption:String, at:Rect2, callback:Callable) -> Button:
	var button := UI.ink_action(parent,caption,at,callback)
	letter(button)
	return button

static func paper_heading(parent:Node, caption:String, at:Rect2, points:int) -> Label:
	var label := UI.paper_heading(parent,caption,at,points)
	label.add_theme_color_override("font_color", INK)
	return label

static func scrollbar(bar:VScrollBar) -> void:
	for state:String in ["grabber","grabber_highlight","grabber_pressed"]:
		var thumb:=StyleBoxFlat.new()
		thumb.bg_color = Color("99799d") if state=="grabber" else FOCUS
		thumb.set_corner_radius_all(4)
		bar.add_theme_stylebox_override(state,thumb)

static func check(canvas:Control, at:Vector2) -> void:
	var stroke := PackedVector2Array([at+Vector2(-6,0),at+Vector2(-2,4.5),at+Vector2(6.5,-4.5)])
	canvas.draw_polyline(stroke,FOCUS,2.7,true)

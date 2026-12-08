class_name PaperUI
extends RefCounted

# Shared paper-instrument palette. These colours are deliberately quieter than
# the authored blue Settings page, so field tools read as the same hand-made
# objects without competing with the scene artwork.
const INK = Color("4f4a43")
const PAPER = Color("fff1df")
const TEAL = Color("5f847b")
const MUTED = Color("7e877d")
const CORAL = Color("b86f5e")
const PAINTED_PAPER = preload("res://assets/ui/confirmation_20261109/rounded_paper.png")
const PAINTED_PAPER_REGION := Rect2(32,130,2108,464)
const LABEL_PAPER := preload("res://assets/authoring/quickbar_20261106/nameplate.png")
# Reduced from LABEL_REGION at 1:5 so the nine-patch preserves each painted corner at UI scale.
const CONTROL_PAPER := preload("res://assets/ui/nameplate_control.png")
const LABEL_REGION := Rect2(550,387,820,306)
const NOTEBOOK_PAPER := preload("res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v3.png")
const NOTEBOOK_GRAIN := Rect2(456,410,1970,364)
const ACTION_INSET := Vector2(14,6)

static func place(node: Control, parent: Node, rect: Rect2) -> Control:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node

static func style(color: Color, border: Color = Color.TRANSPARENT, radius: int = 4) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1)
	# Slightly uneven corners keep native controls from looking like a stock
	# rounded-card kit while remaining stable at all three target resolutions.
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = maxi(radius - 2, 0)
	s.corner_radius_bottom_right = radius + 1
	s.corner_radius_bottom_left = maxi(radius - 1, 0)
	s.anti_aliasing = true
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func panel(parent: Node, rect: Rect2, color: Color = PAPER) -> Panel:
	var p = Panel.new()
	p.add_theme_stylebox_override("panel", style(color, Color("d8d3bf")))
	place(p, parent, rect)
	return p

static func painted_paper(parent:Node,rect:Rect2)->TextureRect:
	var paper := TextureRect.new()
	var art := AtlasTexture.new()
	art.atlas = PAINTED_PAPER
	art.region = PAINTED_PAPER_REGION
	art.filter_clip = true
	paper.texture = art
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(paper,parent,rect)
	return paper

static func paper_leaf(parent:Node,rect:Rect2,tint:Color=Color.WHITE)->Control:
	var leaf:=Control.new()
	leaf.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(leaf,parent,rect)
	var stock:=painted_stock(leaf)
	stock.self_modulate=tint
	return leaf

static func painted_stock(parent:Control,offset:Vector2=Vector2.ZERO)->NinePatchRect:
	var stock:=NinePatchRect.new()
	stock.name="PaintedStock"
	stock.texture=PAINTED_PAPER
	stock.region_rect=PAINTED_PAPER_REGION
	for side:Side in [SIDE_TOP,SIDE_LEFT,SIDE_BOTTOM,SIDE_RIGHT]:
		stock.set_patch_margin(side,118)
	stock.position=offset
	stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(stock)
	var fit:=func():
		var edge_scale:=minf(0.38,maxf(1.0,minf(parent.size.x,parent.size.y))/237.0)
		stock.scale=Vector2.ONE*edge_scale
		stock.size=parent.size/edge_scale
	fit.call()
	parent.resized.connect(fit)
	return stock

# Use the same paper cut as the game's hand-drawn HUD labels. On large
# sheets, keep the corners at their original proportions.
static func stationery(parent:Node,rect:Rect2)->Control:
	var sheet := Control.new()
	place(sheet,parent,rect)
	var paper := NinePatchRect.new()
	paper.name = "PaperStock"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.texture = LABEL_PAPER
	paper.region_rect = LABEL_REGION
	for edge:Side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		paper.set_patch_margin(edge,46)
	place(paper,sheet,Rect2(Vector2.ZERO,rect.size))
	var grain := texture(sheet,"",Rect2(24,23,rect.size.x-48,rect.size.y-46))
	grain.name = "PaperGrain"
	var atlas := AtlasTexture.new()
	atlas.atlas = NOTEBOOK_PAPER
	atlas.region = NOTEBOOK_GRAIN
	atlas.filter_clip = true
	grain.texture = atlas
	grain.stretch_mode = TextureRect.STRETCH_SCALE
	grain.self_modulate.a = 0.16
	# Fade the sampled fibers at the edge of the inner patch.
	grain.material = preload("res://scripts/ui/stationery_grain_material.tres")
	return sheet

static func paper_action(parent:Node,text:String,rect:Rect2,callback:Callable,primary:bool=false)->Button:
	return button(parent,text,rect,callback,primary)

static func paper_close(parent:Node,rect:Rect2,callback:Callable)->Button:
	var action:=button(parent,"×",rect,callback)
	apply_button_style(action,true)
	action.add_theme_stylebox_override("focus",ink_focus())
	return action

static func ink_action(parent:Node,text:String,rect:Rect2,callback:Callable)->Button:
	var action:=button(parent,text,rect,callback)
	action.set_meta("owns_interaction_feedback",true)
	var blank:=StyleBoxEmpty.new()
	blank.content_margin_left=10.0
	blank.content_margin_right=10.0
	for state:String in ["normal","hover","pressed","hover_pressed","disabled"]:
		action.add_theme_stylebox_override(state,blank)
	action.add_theme_stylebox_override("focus",ink_focus())
	action.add_theme_color_override("font_color",Color("5f4938"))
	action.add_theme_color_override("font_focus_color",Color("5f4938"))
	action.add_theme_color_override("font_hover_color",Color("8d553a"))
	action.add_theme_color_override("font_pressed_color",Color("795038"))
	action.add_theme_color_override("font_outline_color",Color.TRANSPARENT)
	action.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	return action

static func ink_focus()->StyleBoxFlat:
	var focus:=StyleBoxFlat.new()
	focus.bg_color=Color.TRANSPARENT
	focus.border_color=Color("806646")
	focus.border_width_bottom=2
	focus.expand_margin_left=-12
	focus.expand_margin_right=-12
	focus.expand_margin_bottom=-4
	return focus

static func label_stock(tint:Color,margins:Vector2)->StyleBoxTexture:
	var slip:=StyleBoxTexture.new()
	slip.texture=CONTROL_PAPER
	for edge:Side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		slip.set_texture_margin(edge,10)
	slip.modulate_color=tint
	slip.content_margin_left=margins.x
	slip.content_margin_right=margins.x
	slip.content_margin_top=margins.y
	slip.content_margin_bottom=margins.y
	return slip

static func apply_stationery_action(action:BaseButton,primary:bool)->void:
	for state:String in ["normal","hover","pressed","hover_pressed","disabled"]:
		var tint:=Color("d5e4d7") if primary else Color("f0e4cd")
		if state == "hover":
			tint = Color("e2ecdf")
		elif state in ["pressed","hover_pressed"]:
			tint = Color("c4d7c6")
		elif state == "disabled":
			tint = Color(0.90,0.87,0.80,0.55)
		action.add_theme_stylebox_override(state,label_stock(tint,ACTION_INSET))
	action.add_theme_stylebox_override("focus",ink_focus())

static func label(parent: Node, text: String, rect: Rect2, font_size: int = 22, color: Color = INK) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(l, parent, rect)
	return l

static func contain_caption(caption:Label, lines:int=1)->void:
	caption.clip_text=true
	caption.max_lines_visible=lines
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if lines>1 else TextServer.AUTOWRAP_OFF

static func body(parent: Node, text: String, rect: Rect2, font_size: int = 23) -> RichTextLabel:
	var l = RichTextLabel.new()
	l.text = text
	l.add_theme_color_override("default_color", INK)
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.add_theme_constant_override("line_separation", 9)
	l.selection_enabled = true
	l.scroll_active = true
	l.clip_contents = true
	place(l, parent, rect)
	return l

# Paper controls use the same ink in all interactive states.
const ACTION_PAPER = Color("fff9ee")
const ACTION_INK = Color("3e5f5a")
const ACTION_HOVER = Color("e8f0e8")
const ACTION_PRESSED = Color("d9e5dc")
const ACTION_FONT = preload("res://assets/fonts/DearRounded.tres")

static func theme_writing_controls(book:Theme)->void:
	var page:=label_stock(Color("fff4df"),Vector2(12,8))
	var wash:=style(Color("dce5d7"),Color.TRANSPARENT,3)
	for editor:String in ["LineEdit","TextEdit"]:
		book.set_stylebox("normal",editor,page)
		book.set_stylebox("read_only",editor,page)
		book.set_stylebox("focus",editor,ink_focus())
		book.set_color("font_color",editor,INK)
		book.set_color("font_placeholder_color",editor,Color("796f60"))
		book.set_color("caret_color",editor,ACTION_INK)
		book.set_color("selection_color",editor,Color("c1d1b8"))
		book.set_color("font_selected_color",editor,INK)
	book.set_stylebox("panel","PopupMenu",page)
	book.set_stylebox("hover","PopupMenu",wash)
	book.set_color("font_color","PopupMenu",INK)
	book.set_color("font_hover_color","PopupMenu",INK)
	book.set_color("font_disabled_color","PopupMenu",Color("796f60"))
	book.set_color("font_accelerator_color","PopupMenu",Color("6b766a"))
	for bar:String in ["VScrollBar","HScrollBar"]:
		var track:=StyleBoxEmpty.new()
		var axis:=SIDE_LEFT if bar=="VScrollBar" else SIDE_TOP
		track.set_content_margin(axis,8)
		book.set_stylebox("scroll",bar,track)
		for state:String in ["grabber","grabber_highlight","grabber_pressed"]:
			var thumb:=StyleBoxFlat.new()
			thumb.bg_color=Color("ae9576") if state=="grabber" else Color("866f56")
			thumb.set_corner_radius_all(4)
			book.set_stylebox(state,bar,thumb)

static func apply_button_style(button:BaseButton, embedded:bool=false, primary:bool=false)->void:
	if button is Button:
		button.clip_text=true
		button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_override("font",ACTION_FONT)
	button.add_theme_constant_override("outline_size",0)
	button.add_theme_color_override("font_color",ACTION_INK)
	button.add_theme_color_override("font_hover_color",ACTION_INK)
	button.add_theme_color_override("font_pressed_color",ACTION_INK)
	button.add_theme_color_override("font_hover_pressed_color",ACTION_INK)
	button.add_theme_color_override("font_focus_color",ACTION_INK)
	button.add_theme_color_override("font_disabled_color",Color("747f74"))
	if embedded:
		for state:String in ["normal","disabled"]:
			button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for state:String in ["hover","pressed","hover_pressed"]:
			var tint:=ACTION_HOVER if state=="hover" else ACTION_PRESSED
			button.add_theme_stylebox_override(state,label_stock(tint,Vector2(9,4)))
		button.add_theme_stylebox_override("focus",ink_focus())
	else:
		apply_stationery_action(button,primary)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state:String in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:button.add_theme_color_override(state,ACTION_INK)
	if button is OptionButton:
		button.add_theme_constant_override("modulate_arrow",1)
		var menu:PopupMenu=button.get_popup()
		menu.add_theme_font_override("font",ACTION_FONT)
		menu.add_theme_font_size_override("font_size",21)
		menu.add_theme_color_override("font_color",ACTION_INK)
		menu.add_theme_color_override("font_hover_color",ACTION_INK)
		menu.add_theme_stylebox_override("panel",label_stock(Color("fff1dc"),Vector2(17,12)))
		menu.add_theme_stylebox_override("hover",style(ACTION_HOVER,Color.TRANSPARENT,8))

static func button(parent: Node, text: String, rect: Rect2, callback: Callable, primary: bool = false) -> Button:
	var b = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 21)
	apply_button_style(b,false,primary)
	if text=="×":
		b.add_theme_font_size_override("font_size",32)
		b.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	place(b, parent, rect)
	b.pivot_offset = rect.size * 0.5
	b.add_child(preload("res://scripts/ui/button_press_feedback.gd").new())
	b.mouse_entered.connect(func():_play_sound(b,"title_hover"))
	b.pressed.connect(func():_play_sound(b,"paper"))
	b.pressed.connect(callback)
	return b

static func _play_sound(node: Node, kind: String) -> void:
	var current: Node = node
	while current != null:
		var candidate: Variant = current.get("sound")
		if candidate is Node and candidate.has_method("play"):
			candidate.play(kind)
			return
		current = current.get_parent()

static func texture(parent: Node, path: String, rect: Rect2) -> TextureRect:
	var t = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not path.is_empty() and ResourceLoader.exists(path):
		t.texture = load(path)
	place(t, parent, rect)
	return t

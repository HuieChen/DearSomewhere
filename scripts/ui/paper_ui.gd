class_name PaperUI
extends RefCounted

# Shared paper-instrument palette. These colours are deliberately quieter than
# the authored blue Settings page, so field tools read as the same hand-made
# objects without competing with the scene artwork.
const Fittings := preload("res://scripts/ui/desk_fittings.gd")
const NavigationMark := preload("res://scripts/ui/navigation_mark.gd")
const INK = Color("4f4a43")
const PAPER = Color("f8e7c9")
# Tint the shared blank stock only. Photographs and authored mail keep their ink.
const STOCK_TINT := Color("f9ebce")
const TEAL = Color("5f847b")
const MUTED = Color("7e877d")
const CORAL = Color("b86f5e")
const LABEL_PAPER := preload("res://assets/authoring/quickbar_20261106/nameplate.png")
# Reduced from LABEL_REGION at 1:5 so the nine-patch preserves each painted corner at UI scale.
const CONTROL_PAPER := preload("res://assets/ui/nameplate_control.png")
const LABEL_REGION := Rect2(550,387,820,306)
const NOTEBOOK_PAPER := preload("res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v3.png")
const NOTEBOOK_GRAIN := Rect2(456,410,1970,364)
const ACTION_INSET := Vector2(14,6)
const RECEIPT_INK := Color("563226")
const RECEIPT_RIM := Color("8c5036")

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

static func paper_leaf(parent:Node,rect:Rect2,tint:Color=STOCK_TINT)->Control:
	var leaf:=Control.new()
	leaf.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(leaf,parent,rect)
	var stock:=painted_stock(leaf)
	stock.self_modulate=STOCK_TINT if tint==Color.WHITE else tint
	return leaf

static func painted_stock(parent:Control,offset:Vector2=Vector2.ZERO)->NinePatchRect:
	var stock:=NinePatchRect.new()
	stock.name="PaintedStock"
	stock.texture=LABEL_PAPER
	stock.region_rect=LABEL_REGION
	stock.self_modulate=STOCK_TINT
	for side:Side in [SIDE_TOP,SIDE_LEFT,SIDE_BOTTOM,SIDE_RIGHT]:
		stock.set_patch_margin(side,46)
	stock.position=offset
	stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(stock)
	var fit:=func():
		var edge_scale:=minf(0.38,maxf(1.0,minf(parent.size.x,parent.size.y))/96.0)
		stock.scale=Vector2.ONE*edge_scale
		stock.size=parent.size/edge_scale
	fit.call()
	parent.resized.connect(fit)
	return stock

# Use the same paper cut as the game's hand-drawn HUD labels. On large
# sheets, keep the corners at their original proportions.
static func paper_shadow(parent:Control,dimensions:Vector2,edge_scale:=1.0)->void:
	# Use exactly the cut corners of the painted sheet, including at compact scale.
	for offset:Vector2 in [Vector2(3,10),Vector2(1,4)]:
		var shade:=stationery(parent,Rect2(offset,dimensions/edge_scale))
		shade.name="PaperShade"
		shade.scale=Vector2.ONE*edge_scale
		shade.modulate=Color(.20,.13,.10,.13 if offset.y>5 else .21)
		shade.mouse_filter=Control.MOUSE_FILTER_IGNORE

static func stationery(parent:Node,rect:Rect2)->Control:
	var sheet := Control.new()
	place(sheet,parent,rect)
	var paper := NinePatchRect.new()
	paper.name = "PaperStock"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.texture = LABEL_PAPER
	paper.region_rect = LABEL_REGION
	paper.self_modulate = STOCK_TINT
	for edge:Side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		paper.set_patch_margin(edge,46)
	place(paper,sheet,Rect2(Vector2.ZERO,rect.size))
	return sheet

static func paper_action(parent:Node,text:String,rect:Rect2,callback:Callable,primary:bool=false)->Button:
	return button(parent,text,rect,callback,primary)

# The same cut paper, type and hit target on carried tools. Positions follow
# each object's top right corner, including when its reading scale changes.
static func tool_close(parent:Control,at:Vector2,callback:Callable)->Button:
	var tab:=paper_action(parent,"×",Rect2(at-Vector2(4,4),Vector2(76,72)),callback)
	tab.add_theme_font_size_override("font_size",44)
	return tab

static func tool_action(parent:Control,text:String,rect:Rect2,callback:Callable)->Button:
	var tab:=paper_action(parent,text,rect,callback)
	tab.add_theme_font_size_override("font_size",24)
	return tab

static func paper_close(parent:Node,rect:Rect2,callback:Callable)->Button:
	var action:=button(parent,"×",rect.grow(5),callback)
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

static func ink_focus(fill:=Color("9470482e"))->StyleBoxFlat:
	var focus:=StyleBoxFlat.new()
	focus.bg_color=fill
	focus.set_corner_radius_all(8)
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
	if action is Button and action.text=="×":
		Fittings.surface(action,"corner",Color("ffedcd"),Vector2(3,2))
		return
	# Use the same cut as the receipt index. ButtonPressFeedback already
	# follows the paper edge on keyboard focus, so leave the face unlined.
	if primary or action.get_meta("paper_rim",Color.TRANSPARENT)==RECEIPT_RIM:
		if primary:action.set_meta("paper_rim",RECEIPT_RIM)
		else:action.remove_meta("paper_rim")
		for key:String in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			action.add_theme_color_override(key,RECEIPT_INK if primary else ACTION_INK)
		action.add_theme_color_override("font_disabled_color",Color("806755") if primary else Color("747f74"))
	for state:String in ["normal","hover","pressed","hover_pressed","disabled"]:
		var tint:=Color("f0bd98") if primary else Color("f0e4cd")
		if state == "hover":
			tint = Color("ffdaae") if primary else Color("fff2db")
		elif state in ["pressed","hover_pressed"]:
			tint = Color("e3aa80") if primary else Color("e0ccae")
		elif state == "disabled":
			tint = Color("f3dfc4db") if primary else Color(0.90,0.87,0.80,0.55)
		action.add_theme_stylebox_override(state,label_stock(tint,ACTION_INSET))
	var focus:=Color("94401e1a") if primary else Color("406c622b")
	action.add_theme_stylebox_override("focus",label_stock(focus,Vector2.ZERO))

static func draw_check(canvas:Control,center:Vector2,factor:float=1.0,progress:float=1.0)->void:
	if progress<=0.0:return
	var start:=center+Vector2(-6.5,0)*factor
	var elbow:=center+Vector2(-2,4.5)*factor
	var tip:=center+Vector2(6.5,-4.5)*factor
	var stroke:=PackedVector2Array([start,start.lerp(elbow,minf(progress/.34,1.0))])
	if progress>.34:stroke.append(elbow.lerp(tip,(progress-.34)/.66))
	canvas.draw_polyline(stroke,Color("396557"),maxf(1.25,2.7*factor),true)

# The scrollbar is the source of truth for wheel, keyboard and paper arrows.
# Leave a line in common so the reader can pick up where they stopped.
static func page_edges(parent:Control,body:RichTextLabel,box:Rect2,english:bool)->void:
	var bar:=body.get_v_scroll_bar()
	var extent:=Vector2(56,box.size.y)
	var arrows:Array[Button]=[]
	for direction in [-1,1]:
		var pos:=box.position if direction<0 else Vector2(box.end.x-extent.x,box.position.y)
		var turn:=paper_action(parent,"▲" if direction<0 else "▼",Rect2(pos,extent),func():
			bar.value+=direction*maxf(1,bar.page-body.get_theme_font_size("normal_font_size")*1.6))
		turn.name="NotesUp" if direction<0 else "NotesDown"
		turn.accessibility_name=(["往上翻","Scroll up"] if direction<0 else ["往下翻","Scroll down"])[int(english)]
		arrows.append(turn)
	var refresh:=func():
		var last:=bar.max_value-bar.page
		for arrow in arrows:arrow.visible=last>1.0
		arrows[0].disabled=bar.value<=.5
		arrows[1].disabled=bar.value>=last-.5
	bar.changed.connect(refresh)
	bar.value_changed.connect(func(_value:float):refresh.call())
	refresh.call()

static func fit_action(action:Button,preferred:int,minimum:int=18)->void:
	var available:=action.size.x-action.get_theme_stylebox("normal").get_minimum_size().x-4.0
	if action.icon:available-=action.icon.get_width()+action.get_theme_constant("h_separation")
	var font:=action.get_theme_font("font")
	var points:=preferred
	while points>minimum and font.get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>available:
		points-=1
	action.add_theme_font_size_override("font_size",points)

static func paper_heading(parent:Node,text:String,rect:Rect2,points:int=28)->Label:
	var title:=label(parent,"",rect,points,Color("604838"))
	title.add_theme_font_override("font",ACTION_FONT)
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	# Shape only after the paper width and final font are known.
	title.text=text
	return title

# Page keys work from the focused view. A wheel belongs only to the paper
# under the cursor, never to its background or to a drag in progress.
static func paper_step(event:InputEvent, paper:Control)->int:
	if event is InputEventMouseButton:
		if not event.pressed or event.canceled or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:return 0
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return 0
		if event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):return 0
		if not paper.is_visible_in_tree() or not Rect2(Vector2.ZERO,paper.size).has_point(paper.get_global_transform_with_canvas().affine_inverse()*event.position):return 0
		return 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
	elif event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		if event.keycode==KEY_PAGEUP:return -1
		if event.keycode==KEY_PAGEDOWN:return 1
	return 0

static func label(parent: Node, text: String, rect: Rect2, font_size: int = 22, color: Color = INK) -> Label:
	var l = Label.new()
	l.text = text
	# Small printed captions can use the spare space on their own paper.
	# Keep the author's line breaks and the size of adjacent hit areas.
	if font_size < 24 and font_size >= 15 and not text.is_empty() and not text.contains("\n") and rect.size.y >= 30:
		var face:Font = parent.get_theme_default_font() if parent is Control else ThemeDB.fallback_font
		if face:
			for candidate in range(24,font_size,-1):
				var extent := face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,candidate)
				if extent.x+6.0<=rect.size.x and extent.y<=rect.size.y:
					font_size = candidate
					break
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(l, parent, rect)
	return l

# Zoom the complete paper in smaller windows so hit areas stay on the ink.
# Use physical window size even when a fixed internal resolution is selected.
static func reading_scale(paper:Control, compact:float, normal:=1.0)->void:
	var window:=paper.get_window()
	paper.pivot_offset=paper.size*.5
	var layout:=func():
		var fit:=minf(window.size.x/1600.0,window.size.y/900.0)
		paper.scale=Vector2.ONE*lerpf(normal,compact,clampf((1.0-fit)/.32,0.0,1.0))
	layout.call()
	window.size_changed.connect(layout)
	paper.tree_exiting.connect(func():
		if is_instance_valid(window) and window.size_changed.is_connected(layout):
			window.size_changed.disconnect(layout),CONNECT_ONE_SHOT)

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
const ACTION_PAPER = PAPER
const ACTION_INK = Color("3e5f5a")
const ACTION_HOVER = Color("e8f0e8")
const ACTION_PRESSED = Color("d9e5dc")
const ACTION_FONT = preload("res://assets/fonts/DearRounded.tres")

static func theme_writing_controls(book:Theme)->void:
	var page:=label_stock(STOCK_TINT,Vector2(12,8))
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
	for state:String in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:button.add_theme_color_override(state,button.get_theme_color("font_color"))
	if button is OptionButton:
		button.add_theme_icon_override("arrow",NavigationMark.texture("▼",16))
		button.add_theme_constant_override("modulate_arrow",1)
		var menu:PopupMenu=button.get_popup()
		menu.add_theme_font_override("font",ACTION_FONT)
		menu.add_theme_font_size_override("font_size",21)
		menu.add_theme_color_override("font_color",ACTION_INK)
		menu.add_theme_color_override("font_hover_color",ACTION_INK)
		menu.add_theme_stylebox_override("panel",label_stock(Color("fff1dc"),Vector2(17,12)))
		menu.add_theme_stylebox_override("hover",style(ACTION_HOVER,Color.TRANSPARENT,8))

class CloseTab extends Button:
	func _has_point(point:Vector2)->bool:
		return Rect2(Vector2.ZERO,size).grow(6.0).has_point(point)

static func button(parent: Node, text: String, rect: Rect2, callback: Callable, primary: bool = false) -> Button:
	var b:Button = CloseTab.new() if text=="×" else Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 21)
	apply_button_style(b,false,primary)
	var spare := rect.size-b.get_theme_stylebox("normal").get_minimum_size()
	if not text.is_empty() and ACTION_FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+6<=spare.x and ACTION_FONT.get_height(24)<=spare.y:
		b.add_theme_font_size_override("font_size",24)
	NavigationMark.caption(b,text)
	if text=="×":
		b.add_theme_font_size_override("font_size",36)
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
	if kind=="title_hover" and node is BaseButton and node.disabled:return
	var current: Node = node
	while current != null:
		var candidate: Variant = current.get("sound")
		if candidate is Node and candidate.has_method("play"):
			if candidate.has_method("control_feedback"):
				candidate.control_feedback(kind,node as BaseButton)
			else:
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

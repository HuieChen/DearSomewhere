extends Control
## Shared game prompts are written on the same painted stock as field notes.
signal cover_action_confirmed
const UI = preload("res://scripts/ui/paper_ui.gd")
const Handwriting = preload("res://scripts/rebuild/character_handwriting.gd")
const PaperAction = preload("res://scripts/ui/confirmation_paper_button.gd")
const CoverTag = preload("res://scripts/ui/cover_paper_button.gd")
const COVER_ACTION = preload("res://assets/authoring/opening_cover_20261204/elements/start.png")
const PAPER_INK := Color("533e32")
const COVER_INK := Color("305b68")
const INSET := 52.0
const ACTION_SIZE := Vector2(340, 56)
var _body:RichTextLabel
var _actions:Array[Button]=[]
var _close_button:Button
var _heading:Label
var _width:=760.0
var _cover_style:=false
var _action_size:=ACTION_SIZE
var _cover_action_pending:=false

func postmark(day:int,english:bool)->void:
	# The paper is still a single focus loop. Keep the large painted stamp
	# out of the text column, including when returning from Settings.
	const Finish=preload("res://scripts/ui/postal_finish.gd")
	Finish.postcard(self,day,english,UI.ACTION_FONT)
	_heading.position.x=280
	_heading.size.x=242
	_heading.add_theme_color_override("font_color",Finish.INK)
	_close_button.position.x=_width-79
	for button in _actions:
		button.position.x=272
		button.size.x=316
		button.add_theme_font_size_override("font_size",26)
		Finish.link(button,Finish.INK,true)
	_layout()


func configure(title:String,copy:String,actions:Array,close_action:Callable,focus_on_open:bool=true,cover_style:bool=false,tinted_primary:bool=false)->void:
	name="PaperSheet"
	_cover_style=cover_style
	_width=(565.0 if copy.is_empty() else 700.0) if cover_style else (620.0 if copy.is_empty() else 760.0)
	_action_size=Vector2(295,82) if cover_style else ACTION_SIZE
	var ink:=COVER_INK if cover_style else PAPER_INK
	if cover_style:
		_cover_paper()
	else:
		var shadow:=UI.painted_stock(self,Vector2(3,7))
		shadow.name="PaperShadow"
		shadow.self_modulate=Color(.23,.16,.12,.22)
		UI.painted_stock(self).name="PaintedSheet"
	_heading=UI.paper_heading(self,title,Rect2(INSET,35,_width-154,56),32)
	_heading.name="SheetHeading"
	if cover_style:_heading.add_theme_color_override("font_color",ink)
	_close_button=UI.paper_close(self,Rect2(_width-100,25,52,52),close_action)
	_close_button.name="CloseSheet"
	if cover_style:
		for state:String in ["normal","hover","pressed","hover_pressed"]:
			_close_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		_close_button.add_theme_color_override("font_color",COVER_INK)
		_close_button.add_theme_color_override("font_focus_color",COVER_INK)
		_close_button.add_theme_color_override("font_hover_color",Color("398594"))
	if not copy.is_empty():
		_body=UI.body(self,copy,Rect2(INSET,98,_width-2*INSET,200),24 if cover_style else 27)
		_body.name="SheetBody"
		_body.add_theme_font_override("normal_font",UI.ACTION_FONT if cover_style else Handwriting.font_for("Anne"))
		_body.add_theme_color_override("default_color",ink)
		_body.focus_mode=Control.FOCUS_ALL
		_body.add_theme_stylebox_override("focus",UI.ink_focus(Color("94704817")))
	for i:int in range(actions.size()):
		var button:Button=CoverTag.new() if cover_style else PaperAction.new()
		button.text=str(actions[i][0])
		button.name="SheetAction_"+str(i)
		UI.place(button,self,Rect2(Vector2((_width-_action_size.x)*.5,0),_action_size))
		if cover_style:
			button.configure(COVER_ACTION,Rect2(Vector2.ZERO,COVER_ACTION.get_size()),button.text)
			button.localize("",button.text,false,true)
			if i==0 and tinted_primary:button.use_start_ink_stock()
			button.pressed.connect(_activate_cover_action.bind(button,actions[i][1]))
		else:
			button.pressed.connect(actions[i][1])
		button.pivot_offset=button.size*.5
		_actions.append(button)
	_layout()
	_layout.call_deferred()
	if not cover_style:UI.reading_scale(self,1.14)
	if focus_on_open:_focus_primary.call_deferred()
	preload("res://scripts/ui/paper_presentation.gd").enter.call_deferred(self)

func _activate_cover_action(button:CoverTag,action:Callable)->void:
	if _cover_action_pending:return
	_cover_action_pending=true
	cover_action_confirmed.emit()
	await button.confirm_pickup()
	if is_inside_tree() and not is_queued_for_deletion():action.call()
	_cover_action_pending=false

func _cover_paper()->void:
	var stock:=Panel.new()
	stock.name="CoverConfirmationPaper"
	stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(stock)
	stock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge:=UI.style(Color("f6faf9"),Color("afcbd0"),11)
	edge.shadow_size=6
	edge.shadow_offset=Vector2(1,4)
	edge.shadow_color=Color(.12,.26,.31,.19)
	stock.add_theme_stylebox_override("panel",edge)

func _layout()->void:
	if not is_inside_tree():return
	var heading_font:=_heading.get_theme_font("font")
	var heading_height:=heading_font.get_multiline_string_size(_heading.text,HORIZONTAL_ALIGNMENT_LEFT,_heading.size.x,_heading.get_theme_font_size("font_size")).y
	_heading.size.y=maxf(56.0,ceilf(heading_height)+4.0)
	var y:=_heading.get_rect().end.y+20.0
	var action_height:=0.0
	for button:Button in _actions:
		if not _cover_style:
			var margins:=button.get_theme_stylebox("normal").get_minimum_size()
			var lines:=button.get_theme_font("font").get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_CENTER,button.size.x-margins.x-4.0,button.get_theme_font_size("font_size"))
			button.size.y=maxf(_action_size.y,ceilf(lines.y+margins.y)+6.0)
		action_height+=button.size.y+12.0
	if _body!=null:
		var body_height:=clampf(float(_body.get_content_height())+8.0,48.0,minf(360.0,740.0-y-action_height-60.0))
		_body.position.y=y
		_body.size.y=body_height
		_body.focus_mode=Control.FOCUS_ALL if _body.get_content_height()>body_height else Control.FOCUS_NONE
		y+=body_height+24.0
	for button:Button in _actions:
		button.position.y=y
		button.pivot_offset=button.size*.5
		y+=button.size.y+12.0
	if not _actions.is_empty():y-=12.0
	var height:=y+39.0
	size=Vector2(_width,height)
	pivot_offset=size*.5
	position=(Vector2(1600,900)-size)*.5

func _focus_primary()->void:
	if not is_inside_tree():return
	if not _actions.is_empty():_actions[0].grab_focus()
	else:_close_button.grab_focus()

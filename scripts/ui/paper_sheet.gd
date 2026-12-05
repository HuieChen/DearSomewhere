extends Control
## Shared game prompts are written on the same painted stock as field notes.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Handwriting = preload("res://scripts/rebuild/character_handwriting.gd")
const PaperAction = preload("res://scripts/ui/confirmation_paper_button.gd")
const STOCK_SCALE := 0.38
const PAPER_INK := Color("533e32")
const INSET := 52.0
const ACTION_SIZE := Vector2(340, 56)
const ACTION_SPACING := 68.0
var _body:RichTextLabel
var _backing:NinePatchRect
var _shadow:NinePatchRect
var _actions:Array[Button]=[]
var _close_button:Button
var _heading:Label
var _width:=760.0

func configure(title:String,copy:String,actions:Array,close_action:Callable,focus_on_open:bool=true)->void:
	name="PaperSheet"
	_width=620.0 if copy.is_empty() else 760.0
	_shadow=_paper_layer("PaperShadow",Vector2(3,7),Color(.23,.16,.12,.22))
	_backing=_paper_layer("PaintedSheet",Vector2.ZERO,Color.WHITE)
	_heading=UI.label(self,title,Rect2(INSET,35,_width-154,56),32,PAPER_INK)
	_heading.name="SheetHeading"
	_heading.add_theme_font_override("font",UI.ACTION_FONT)
	_close_button=UI.button(self,"×",Rect2(_width-100,25,52,52),close_action)
	UI.apply_button_style(_close_button,true)
	_close_button.name="CloseSheet"
	if not copy.is_empty():
		_body=UI.body(self,copy,Rect2(INSET,98,_width-2*INSET,200),24)
		_body.name="SheetBody"
		_body.add_theme_font_override("normal_font",Handwriting.font_for("Anne"))
		_body.add_theme_color_override("default_color",PAPER_INK)
		_body.focus_mode=Control.FOCUS_ALL
		var focus_line:=StyleBoxFlat.new();focus_line.bg_color=Color.TRANSPARENT
		focus_line.border_color=UI.ACTION_INK;focus_line.border_width_bottom=2
		_body.add_theme_stylebox_override("focus",focus_line)
	for i:int in range(actions.size()):
		var button:=PaperAction.new()
		button.text=str(actions[i][0])
		button.name="SheetAction_"+str(i)
		UI.place(button,self,Rect2((_width-ACTION_SIZE.x)*.5,0,ACTION_SIZE.x,ACTION_SIZE.y))
		button.pivot_offset=button.size*.5
		button.pressed.connect(actions[i][1])
		_actions.append(button)
	_layout()
	_layout.call_deferred()
	if focus_on_open:_focus_primary.call_deferred()
	preload("res://scripts/ui/paper_presentation.gd").enter.call_deferred(self)

func _paper_layer(layer_name:String, offset:Vector2, tint:Color)->NinePatchRect:
	var stock:=NinePatchRect.new()
	stock.name=layer_name
	stock.texture=UI.PAINTED_PAPER
	stock.region_rect=UI.PAINTED_PAPER_REGION
	for side:Side in [SIDE_TOP,SIDE_LEFT,SIDE_BOTTOM,SIDE_RIGHT]:
		stock.set_patch_margin(side,118)
	stock.position=offset
	stock.scale=Vector2.ONE*STOCK_SCALE
	stock.self_modulate=tint
	stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(stock)
	return stock

func _layout()->void:
	if not is_inside_tree():return
	var y:=maxf(92.0,35.0+_heading.get_minimum_size().y+24.0)
	var action_height:=float(_actions.size())*ACTION_SPACING
	if _body!=null:
		var body_height:=clampf(float(_body.get_content_height())+8.0,48.0,minf(360.0,740.0-y-action_height-60.0))
		_body.position.y=y
		_body.size.y=body_height
		_body.focus_mode=Control.FOCUS_ALL if _body.get_content_height()>body_height else Control.FOCUS_NONE
		y+=body_height+24.0
	for button:Button in _actions:
		button.position.y=y
		y+=ACTION_SPACING
	if not _actions.is_empty():y-=ACTION_SPACING-ACTION_SIZE.y
	var height:=y+39.0
	size=Vector2(_width,height)
	pivot_offset=size*.5
	position=(Vector2(1600,900)-size)*.5
	_backing.size=size/STOCK_SCALE
	_shadow.size=_backing.size

func _focus_primary()->void:
	if not is_inside_tree():return
	if not _actions.is_empty():_actions[0].grab_focus()
	else:_close_button.grab_focus()

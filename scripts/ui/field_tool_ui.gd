extends RefCounted
## Shared camera/recorder scale and placement on the 1600x900 stage.
const Paper=preload("res://scripts/ui/paper_ui.gd")
const FONT=preload("res://assets/fonts/DearRounded.tres")
const TITLE:=Rect2(80,60,154,42)
const STATUS:=Rect2(640,65,320,38)
const FIRST_ACTION:=Rect2(90,124,210,38)
const SECOND_ACTION:=Rect2(316,124,190,38)
const CLOSE:=Rect2(1496,48,48,46)
const TRIGGER:=Rect2(756,732,88,88)
const TRIGGER_HINT:=Rect2(755,831,90,26)
const LOCATION:=Rect2(270,800,430,38)

static func heading(parent:Node,text:String)->Label:
	Paper.paper_leaf(parent,TITLE.grow_individual(10,7,10,10))
	var title:=Paper.paper_heading(parent,text,TITLE,27)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	Paper.contain_caption(title)
	return title

static func button(parent:Node,text:String,rect:Rect2,font_size:int=20)->Button:
	var value:=Button.new();value.text=text
	Paper.apply_button_style(value)
	value.add_theme_font_size_override("font_size",font_size)
	Paper.place(value,parent,rect)
	Paper.NavigationMark.caption(value,text,clampi(font_size,16,32))
	value.pivot_offset=rect.size*.5
	value.add_child(preload("res://scripts/ui/button_press_feedback.gd").new())
	value.mouse_entered.connect(func():Paper._play_sound(value,"title_hover"))
	value.pressed.connect(func():Paper._play_sound(value,"paper"))
	return value

static func label(parent:Node,text:String,rect:Rect2,font_size:int,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var value:=Label.new();value.text=text;value.horizontal_alignment=align;value.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;value.mouse_filter=Control.MOUSE_FILTER_IGNORE
	value.add_theme_font_override("font",FONT);value.add_theme_font_size_override("font_size",font_size);value.add_theme_color_override("font_color",Color("fff5dc"));value.add_theme_color_override("font_shadow_color",Color(0.25,0.25,0.19,0.8));value.add_theme_constant_override("shadow_offset_x",1);value.add_theme_constant_override("shadow_offset_y",2)
	Paper.place(value,parent,rect)
	return value

# Camera stock. These are faces on the original buttons. Keep their actual
# text, existing keyboard paths and focus, and their rigid press feedback.
const DARK:=Color("353440")
const PEACH:=Color("f4c89d")
const IVORY:=Color("fff0cf")
const TEAL:=Color("335e5c")

static func bare(b:Button)->void:
	b.set_meta("owns_interaction_feedback",true)
	var blank:=StyleBoxEmpty.new()
	for state in ["normal","pressed","hover","hover_pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state,blank)
	for key in ["font_color","font_hover_color","font_hover_pressed_color","font_pressed_color","font_focus_color","font_disabled_color","font_outline_color","font_shadow_color"]:
		b.add_theme_color_override(key,Color.TRANSPARENT)
	for s:Signal in [b.mouse_entered,b.mouse_exited,b.focus_entered,b.focus_exited,b.button_down,b.button_up]:
		s.connect(b.queue_redraw)

static func type_line(b:Button,x:float,y:float,width:float,max_size:int,ink:Color)->void:
	var pt:=max_size
	while pt>17 and Paper.ACTION_FONT.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width:pt-=1
	var base:=roundf(y+(Paper.ACTION_FONT.get_ascent(pt)-Paper.ACTION_FONT.get_descent(pt))*.5)
	b.draw_string(Paper.ACTION_FONT,Vector2(x,base),b.text,HORIZONTAL_ALIGNMENT_CENTER,width,pt,ink)

static func dress_camera(view)->void:
	var format_btn:Button=view._format_button
	bare(format_btn)
	for state in ["normal","focus","hover","pressed","hover_pressed","disabled"]:
		format_btn.add_theme_color_override("icon_"+state+"_color",Color.TRANSPARENT)
	format_btn.draw.connect(_strip.bind(format_btn,view))
	var film:Button=view.find_child("CameraLabToggle",true,false)
	if film:
		bare(film)
		film.draw.connect(_swatches.bind(film))
	if is_instance_valid(view._actor_button):
		var actor:Button=view._actor_button
		bare(actor)
		actor.draw.connect(_proof.bind(actor,view))

static func _box(c:CanvasItem,area:Rect2,colour:Color,r:int)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=colour
	style.set_corner_radius_all(r)
	style.anti_aliasing=true
	c.draw_style_box(style,area)

static func _strip(b:Button,view)->void:
	var hover:=b.is_hovered() or b.has_focus()
	var w:=b.size.x
	_box(b,Rect2(-1,-10,w+2,61),DARK.darkened(.32),4)
	_box(b,Rect2(-1,-11,w+2,58),Color("36585b") if hover else DARK,4)
	for y in [-7,39]:
		for i in 18:b.draw_rect(Rect2(9+17.4*i,y,10,5),Color("e9d6ad"))
	_box(b,Rect2(9,2,w-18,34),PEACH if hover or b.button_pressed else IVORY,3)
	var portrait:bool=view.instant_format
	var piece:=Rect2(23,6,22,26) if portrait else Rect2(17,8,34,22)
	b.draw_rect(piece,TEAL)
	b.draw_rect(piece.grow(-3),Color("8bc2bb"))
	b.draw_circle(piece.position+Vector2(7,7),2.7,IVORY,true,-1,true)
	b.draw_line(Vector2(61,6),Vector2(61,32),Color("b48770"),1.4,true)
	type_line(b,68,18,w-116,22,DARK)
	b.draw_colored_polygon(PackedVector2Array([Vector2(w-36,11),Vector2(w-23,19),Vector2(w-36,27)]),TEAL)

static func _proof(b:Button,view)->void:
	var hot:=b.has_focus() or b.is_hovered()
	var w:=b.size.x
	_box(b,Rect2(0,-3,w,48),DARK,4)
	_box(b,Rect2(0,-6,w,48),IVORY if hot else Color("ead5b4"),4)
	var col:=TEAL if view.include_actor else Color("947a72")
	b.draw_circle(Vector2(24,11),6.4,col,true,-1,true)
	b.draw_arc(Vector2(24,31),11,PI,TAU,24,col,4,true)
	if not view.include_actor:b.draw_line(Vector2(10,31),Vector2(37,4),Color("ab4d43"),3,true)
	type_line(b,41,17,w-46,21,DARK)

static func _swatches(b:Button)->void:
	var w:=b.size.x
	var hot:=b.is_hovered() or b.has_focus()
	_box(b,Rect2(0,-3,w,48),DARK,4)
	_box(b,Rect2(0,-6,w,48),IVORY if hot else Color("ead5b4"),4)
	for i in 3:
		b.draw_set_transform(Vector2(23+i*5,29),[-.40,-.09,.24][i])
		_box(b,Rect2(-6,-23,12,26),[Color("b45c4b"),Color("dfab57"),TEAL][i],2)
	b.draw_set_transform(Vector2.ZERO)
	b.draw_circle(Vector2(29,25),2,IVORY,true,-1,true)
	type_line(b,47,17,w-54,21,DARK)

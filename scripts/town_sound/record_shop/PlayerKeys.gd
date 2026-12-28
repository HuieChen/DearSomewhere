extends RefCounted
## Printed dividers stay in the shelf, metal keys stay with the player.
## These draw on the existing controls, including their keyboard focus.
const Paper=preload("res://scripts/ui/paper_ui.gd")
const Tool=preload("res://scripts/ui/field_tool_ui.gd")
const IVORY:=Color("fff0cf")
const INK:=Color("47364a")
const GREEN:=Color("33615e")
const RED:=Color("9b4937")

static func install(d)->Control:
	key(d.switch,"needle",d.deck)
	key(d.table.get_node("Browse"),"sleeves")
	key(d.table.get_node("Previous"),"left")
	key(d.table.get_node("Next"),"right")
	d.count.add_theme_color_override("font_color",INK)
	d.clock_label.add_theme_color_override("font_color",IVORY)
	d.clock_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var dial:=Control.new()
	dial.name="TimeScale"
	dial.mouse_filter=Control.MOUSE_FILTER_IGNORE
	Paper.place(dial,d.table,Rect2(318,818,254,59))
	d.table.move_child(dial,0)
	var rim:=Paper.style(Color("54455a"),Color("f2c6a4"),7)
	var glass:=Paper.style(Color("352f41"),Color("251f31"),5)
	dial.draw.connect(_dial.bind(dial,d.deck,rim,glass))
	d.guide.add_theme_font_size_override("font_size",22)
	d.guide.add_theme_color_override("font_color",INK)
	return dial

static func key(b:Button,kind:String,deck:Control=null)->void:
	Tool.bare(b)
	b.draw.connect(_key.bind(b,kind,deck))
	b.set_meta("player_key",kind)

static func shelves(c:Control)->void:
	# Two shallow wooden rails. Their lit edges align with the index above.
	for row in 2:
		var top:=246+row*289
		c.draw_rect(Rect2(60,top+5,1480,46),Color("45243852"))
		c.draw_rect(Rect2(60,top-3,1480,46),Color("754143"))
		c.draw_rect(Rect2(60,top,1480,37),Color("aa6251"))
		c.draw_rect(Rect2(60,top-3,1480,3),Color("e8a370"))
		c.draw_rect(Rect2(60,top+35,1480,2),Color("c87a56"))
		for x in [73,1527]:
			c.draw_circle(Vector2(x,19+top),4,Color("704142"),true,-1,true)
			c.draw_line(Vector2(x-2,top+19),Vector2(x+2,top+19),Color("ecb982"),1.6)

static func shelf_label(c:Button)->void:
	var lit:=c.has_focus() or c.is_hovered()
	var box:=Rect2(0,239,265,32)
	c.draw_rect(Rect2(0,242,265,32),Color("723e40"))
	c.draw_texture_rect_region(Paper.NOTEBOOK_PAPER,box,Rect2(632,562,402,49),
		Color("ffdc98") if lit else Color("fffae8"))
	for x in [0,260]:
		c.draw_rect(Rect2(x,239,5,32),RED if lit else Color("bf845b"))
		c.draw_rect(Rect2(x,239,5,2),Color("ffd9a2"))

static func _dial(c:Control,deck,rim:StyleBox,glass:StyleBox)->void:
	c.draw_style_box(rim,Rect2(0,0,254,59))
	c.draw_style_box(glass,Rect2(3,2,248,54))
	var at:=clampf(deck.fraction,0.0,1.0)
	for i in 41:
		var x:=17.0+5.5*i
		var ink:=Color("ffc484") if i/40.0<=at else Color("ada1a4")
		c.draw_line(Vector2(x,49),Vector2(x,40 if i%5==0 else 45),ink,1.7)
	var p:=17+220*at
	c.draw_line(Vector2(p,37),Vector2(p,51),Color("ff8561"),3,true)
	c.draw_circle(Vector2(p,37),2.6,Color("ff9775"),true,-1,true)

static func _key(b:Button,kind:String,deck)->void:
	var h:=b.size.y-5
	var w:=b.size.x
	var over:=b.has_focus() or b.is_hovered()
	var down:=b.button_pressed
	var side:=kind in ["left","right"]
	var main:=kind=="needle"
	var active:bool=main and deck.spinning
	var stock:=RED if active else (GREEN if main else Color("f9e7c2"))
	var ink:=IVORY if main else INK
	if side:ink=GREEN
	var face:=stock.lightened(.085) if over else stock
	var y:=4.0 if down else (0.0 if over else 1.0)
	var area:=Rect2(0,0,w,h)
	b.draw_style_box(Paper.style(stock.darkened(.36),Color("50324488"),7),Rect2(0,5,w,h))
	b.draw_set_transform(Vector2(0,y))
	b.draw_style_box(Paper.style(face,Color("62435670"),7),area)
	if not main:
		b.draw_texture_rect_region(Paper.NOTEBOOK_PAPER,area.grow(-2),Rect2(665,468,w*1.4,h*1.4),Color(1,1,1,.47))
	b.draw_line(Vector2(8,2),Vector2(w-8,2),Color("fff8e680"),1.6)
	if over:b.draw_style_box(Paper.style(Color.TRANSPARENT,Color(ink,.85),5),area.grow(-4))
	var mid:=roundf(h*.5)
	if side:
		var sign_x:float=-1.0 if kind=="left" else 1.0
		b.draw_set_transform(Vector2(roundf(w*.5)+sign_x*(w*.5-27),mid+y),0,Vector2(sign_x,1))
		b.draw_polyline(PackedVector2Array([Vector2(-5,-9),Vector2(5,0),Vector2(-5,9)]),ink,3.2,true)
		b.draw_set_transform(Vector2(0,y))
		Tool.type_line(b,41 if sign_x<0 else 8,mid,w-49,23,ink)
	else:
		var pos:=Vector2(34,mid)
		b.draw_line(Vector2(61,9),Vector2(61,h-9),Color(ink,.36),1.5)
		if main:
			if active:
				for x in [25,36]:b.draw_rect(Rect2(x,mid-10,6,20),ink)
			else:
				b.draw_colored_polygon(PackedVector2Array([pos+Vector2(-7,-11),pos+Vector2(10,0),pos+Vector2(-7,11)]),ink)
		elif kind=="sleeves":
			for i in 3:
				b.draw_rect(Rect2(15+4*i,mid-15+3*i,26,22),[RED,Color("d1a062"),GREEN][i])
			b.draw_circle(Vector2(36,mid+2),7,IVORY,false,1.8,true)
			b.draw_circle(Vector2(36,mid+2),2,IVORY)
		else:
			b.draw_circle(pos,14,INK,true,-1,true)
			b.draw_circle(pos,6,RED,true,-1,true)
			b.draw_circle(pos,2,IVORY)
			b.draw_arc(pos,10,3.5,4.7,10,IVORY,1.5,true)
		Tool.type_line(b,65,mid,w-75,23,ink)
	b.draw_set_transform(Vector2.ZERO)

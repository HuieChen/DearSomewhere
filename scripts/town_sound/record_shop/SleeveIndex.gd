extends RefCounted
## Two rows of index cards. The same button owns its print, focus and hit box.
const FieldTool=preload("res://scripts/ui/field_tool_ui.gd")
const LabelStock=preload("res://scripts/ui/paper_ui.gd")
const FACE=LabelStock.ACTION_FONT
const PAPER=LabelStock.NOTEBOOK_PAPER
static var POINTS:=PackedVector2Array([Vector2(0,50),Vector2(0,5),Vector2(5,0),Vector2(158,0),Vector2(164,6),Vector2(164,50)])


static func rail(parent:Control)->void:
	var shelf:=Control.new()
	shelf.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shelf.name="ShelfLip"
	LabelStock.place(shelf,parent,Rect2(0,0,1472,201))
	shelf.draw.connect(_rail.bind(shelf))

static func card(parent:Control,i:int,key:String,caption:String,colour:Color,select:Callable)->Button:
	var b:=LabelStock.ink_action(parent,caption,Rect2(65+i%8*176,49+i/8*74,164,54),select)
	b.name="Genre_"+key
	FieldTool.bare(b)
	b.draw.connect(_label.bind(b,key,i,colour))
	return b

static func choose(b:Button,i:int,chosen:bool,en:bool)->void:
	b.set_meta("chosen",chosen)
	b.accessibility_name=b.text+((" · Selected" if en else " · 已选") if chosen else "")
	b.position.y=49+i/8*74-(6 if chosen else 0)
	b.queue_redraw()

static func _rail(c:Control)->void:
	for row in 2:
		var y:=97+row*74
		c.draw_rect(Rect2(57,y,1412,12),Color("462e3eac"))
		c.draw_rect(Rect2(57,y,1412,6),Color("935353"))
		c.draw_rect(Rect2(57,y,1412,2),Color("eda47a"))

static func _label(b:Button,key:String,i:int,colour:Color)->void:
	var chosen:bool=b.get_meta("chosen",false)
	var hover:=b.is_hovered() or b.has_focus()
	var rise:=(2 if b.button_pressed else (-2 if hover else 0))
	var ink:=colour.darkened(.32)
	b.draw_set_transform(Vector2(0,rise))
	if chosen:
		var centre:=Vector2(34,12 if i<8 else 18)
		b.draw_circle(centre,31,Color("31283d"),true,-1,true)
		for rad in [19,24,27]:
			b.draw_arc(centre,rad,PI,TAU,32,Color("817180"),1.3,true)
		b.draw_arc(centre,24,-1.44,-.85,10,Color("f0d7af"),2.5,true)
		b.draw_circle(centre,16,colour,true,-1,true)
	b.draw_set_transform(Vector2(2,rise+4))
	b.draw_colored_polygon(POINTS,Color("43263d77"))
	b.draw_set_transform(Vector2(0,rise))
	var uv:=PackedVector2Array()
	for point in POINTS:uv.append((Vector2(716+(i%4)*26,450+(i/4)*32)+point*1.32)/PAPER.get_size())
	var tint:=Color.WHITE.lerp(colour,.071)
	b.draw_colored_polygon(POINTS,Color("f4dfbc"))
	b.draw_polygon(POINTS,PackedColorArray([Color("ffedc7") if chosen else (Color.WHITE if hover else tint)]),uv,PAPER)
	b.draw_colored_polygon(PackedVector2Array([Vector2(0,50),Vector2(0,5),Vector2(5,0),Vector2(7,0),Vector2(7,50)]),colour)
	b.draw_line(Vector2(10,2),Vector2(10,48),Color(ink,.47),1.3,true)
	b.draw_line(Vector2(46,43),Vector2(157,43),Color(ink,.52),1.5,true)
	if chosen:b.draw_rect(Rect2(0,47,164,6),colour)
	if hover:
		b.draw_line(Vector2(10,2),Vector2(156,2),ink,2.3,true)
		b.draw_line(Vector2(46,43),Vector2(157,43),ink,2.3,true)
	var pt:=24
	while pt>16 and FACE.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>110:pt-=1
	var base:=roundf(22+(FACE.get_ascent(pt)-FACE.get_descent(pt))*.5)
	b.draw_string(FACE,Vector2(45,base),b.text,HORIZONTAL_ALIGNMENT_CENTER,115,pt,Color("763833" if chosen else "3c3741"))
	b.draw_set_transform(Vector2(27,24+rise))
	imprint(b,key,ink)
	b.draw_set_transform(Vector2.ZERO)

static func line(c:CanvasItem,points:Array,col:Color,weight:=2.3)->void:
	var path:=PackedVector2Array()
	for i in range(0,points.size(),2):path.append(Vector2(points[i],points[i+1]))
	c.draw_polyline(path,col,weight,true)

static func imprint(c:CanvasItem,key:String,d:Color)->void:
	match key:
		"jazz": # A bent saxophone bell.
			line(c,[-11,-10,-5,-12,0,5,3,8,8,6,10,-1],d,4)
			c.draw_colored_polygon(PackedVector2Array([Vector2(4,-6),Vector2(15,-3),Vector2(9,3)]),d)
			for n in 3:c.draw_circle(Vector2(-8+n,-4+n*4),1.4,d,true,-1,true)
		"blues":
			for y in [-5,2,9]:
				c.draw_polyline(_wave(y),d,2.6,true)
		"rag":
			c.draw_rect(Rect2(-13,-10,26,21),d,false,2,true)
			for n in [-7,0,7]:
				c.draw_line(Vector2(n,1),Vector2(n,11),d,1.7,true)
				c.draw_rect(Rect2(n-2,-10,4,12 if n!=0 else 8),d)
		"dance":
			for k in 3:
				var ray:=Vector2.from_angle(TAU*k/3-PI/2)
				c.draw_circle(ray*8,4.6 if k==0 else 3,d,true,-1,true)
				var a:=ray.angle()
				c.draw_arc(Vector2.ZERO,12,a+.55,a+1.6,10,d,2.0,true)
		"folk":
			line(c,[-10,12,7,-8],d)
			for v in [Vector2(-7,5),Vector2(-1,-1),Vector2(5,-7)]:
				line(c,[v.x,v.y,v.x-1,v.y-7],d,3.7)
				line(c,[v.x+2,v.y+1,v.x+9,v.y+1],d,3.7)
		"classical":
			c.draw_arc(Vector2(0,-2),11,-.45,PI+.45,28,d,2.6,true)
			line(c,[-12,-10,12,-10],d)
			line(c,[-7,12,7,12],d,3)
			for x in [-5,0,5]:line(c,[x,-9,x,8],d,1.7)
		"opera":
			line(c,[-13,11,-13,-10,13,-10,13,11],d)
			for side in [1,-1]:
				line(c,[2*side,-9,6*side,0,10*side,3,6*side,10,12*side,10],d,3)
		"sonic":
			for n in 7:
				var h:int=[3,7,4,13,8,3,6][n]
				line(c,[-12+4*n,-h,-12+4*n,h],d)
		"accordion":
			for x in [-13,8]:c.draw_rect(Rect2(x,-10,5,21),d)
			for x in [-5,0,5]:line(c,[x,-8,x,8],d,2.6)
		"winds":
			line(c,[-10,10,10,-10],d,6)
			for x in [-8,-2,4]:
				c.draw_circle(Vector2(x,-x),1.55,Color("f2dbad"),true,-1,true)
			line(c,[6,-14,14,-6],d)
		"quartet":
			for x in [-6,6]:
				for y in [-6,6]:c.draw_circle(Vector2(x,y),4.3,d,false,2.3,true)
		"strings":
			for x in [-9,-3,3,9]:line(c,[x,-11,x,11],d,1.7)
			c.draw_arc(Vector2(0,18),17,-2.48,-.66,15,d,3.7,true)
		"brass":
			c.draw_colored_polygon(PackedVector2Array([Vector2(2,-3),Vector2(12,-10),Vector2(12,6),Vector2(2,0)]),d)
			line(c,[-14,-2,5,-2,5,5,2,8,-7,8,-9,4,-9,-2],d,2.6)
			for x in [-8,-3,2]:line(c,[x,-7,x,2],d)
		"duet":
			for side in [-1,1]:c.draw_circle(Vector2(side*6,0),8,d,false,2.4,true)
		"stage":
			for x in [-11,0,11]:
				line(c,[x,8,x*.35,-10],d,2)
				c.draw_circle(Vector2(x,10),3,d,true,-1,true)
		"popular":
			c.draw_circle(Vector2.ZERO,11,d,false,2.2,true)
			c.draw_arc(Vector2.ZERO,7,-2.8,-1.4,14,d,2,true)
			c.draw_circle(Vector2.ZERO,3.1,d,true,-1,true)

static func _wave(y:int)->PackedVector2Array:
	var path:=PackedVector2Array()
	for x in range(-13,14):path.append(Vector2(x,y+2.7*sin(.22*x)))
	return path

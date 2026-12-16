extends RefCounted
## Shared drawing coordinates. The flat desk, the open water and the small
## paper labels all use the same neck, scroll, glass tints and cork.
const TINT=["9fd4cc","b5d1df","64b69e","db9a52"]
const HEIGHT=[78,86,73,69]
static var profiles:Dictionary={}

static func oval(c:CanvasItem,at:Vector2,extent:Vector2,tint:Color)->void:
	var path:=PackedVector2Array()
	for j in 40:path.append(at+Vector2.from_angle(j*TAU/40)*extent)
	c.draw_colored_polygon(path,tint)

static func silhouette(h:float)->PackedVector2Array:
	if profiles.has(h):return profiles[h]
	# Bottle lies on its side. The rim and the inner scroll share one axis.
	var top:=Curve2D.new()
	top.add_point(Vector2(-250,0),Vector2.ZERO,Vector2(0,-h*.84))
	top.add_point(Vector2(-224,-h),Vector2(-26,0),Vector2(88,-3))
	top.add_point(Vector2(80,-h),Vector2(-87,0),Vector2(72,0))
	top.add_point(Vector2(176,-52),Vector2(-43,0))
	top.add_point(Vector2(256,-52))
	var line:=top.tessellate(5,3)
	var shape:=line.duplicate()
	for j in range(line.size()-1,0,-1):shape.append(line[j]*Vector2(1,-1))
	profiles[h]=shape
	return shape

static func scroll(c:CanvasItem,x:float,axis:float,radius:float,small:=false)->void:
	var cap:=Vector2(x+325,axis)
	var rib:=radius*.31
	var body:=Rect2(x,axis-radius,325,2*radius)
	oval(c,Vector2(x,axis),Vector2(rib,radius),Color("e6c995"))
	c.draw_rect(body,Color("f4dbad"))
	c.draw_rect(Rect2(x,body.position.y+radius*.14,325,radius*.67),Color("faebcc"))
	c.draw_rect(Rect2(x,body.end.y-radius*.38,325,radius*.38),Color("d6ae78"))
	c.draw_line(Vector2(x,body.end.y-radius*.38),cap+Vector2(0,radius*.62),Color("aa7b51"),1.7)
	oval(c,cap,Vector2(rib,radius),Color("a87851"))
	oval(c,cap,Vector2(rib*.9,radius*.93),Color("f8e8be"))
	if small:return
	var winding:=PackedVector2Array()
	for j in 89:
		var t:=j/88.0
		winding.append(cap+Vector2.from_angle(.7+t*TAU*2.55)*Vector2(rib,radius)*lerpf(.83,.09,t))
	c.draw_polyline(winding,Color("ba8e5e"),2,true)

static func back(c:CanvasItem,kind:int)->void:
	var glass:=Color(TINT[kind])
	var shape:=silhouette(HEIGHT[kind])
	c.draw_colored_polygon(shape,Color(glass,.66))
	oval(c,Vector2(248,0),Vector2(14,52),Color("3f645b"))
	oval(c,Vector2(248,0),Vector2(11,46),Color("4f584c"))

static func front(c:CanvasItem,kind:int,plug:Vector2,tag:bool,on_water:bool,pose:Transform2D,small:=false,empty:=false)->void:
	var glass:=Color(TINT[kind])
	var h:float=HEIGHT[kind]
	var shape:=silhouette(h).duplicate()
	c.draw_colored_polygon(shape,Color(glass,.22))
	shape.append(shape[0])
	if on_water:
		c.draw_polyline(shape,Color(glass.lightened(.48),.83),3.8,true)
	else:
		c.draw_polyline(shape,Color(glass.darkened(.28),.78),5 if small else 4,true)
	c.draw_line(Vector2(-207,-h+13),Vector2(88,-h+13),Color("fcfff2af"),6,true)
	c.draw_line(Vector2(-205,h-10),Vector2(77,h-10),Color(glass.darkened(.28),.66),7,true)
	c.draw_line(Vector2(-230,-h+28),Vector2(-230,h-28),Color("f8fff277"),5,true)
	c.draw_line(Vector2(174,-40),Vector2(237,-40),Color("f8fff286"),4,true)
	if not empty:cork(c,plug,small)
	c.draw_rect(Rect2(219,-59,33,118),Color(glass,.61))
	c.draw_rect(Rect2(219,-59,33,118),glass.lightened(.26),false,4)
	c.draw_line(Vector2(221,-43),Vector2(251,-43),Color("ffffefcc"),4)
	if tag:
		c.draw_rect(Rect2(185,-51,9,103),Color("987149"))
		c.draw_line(Vector2(189,8),Vector2(160,91),Color("e7c18a"),4)
		c.draw_set_transform_matrix(pose*Transform2D(.19,Vector2(158,96)))
		c.draw_rect(Rect2(-42,-12,84,57),Color("fff0ce"))
		c.draw_circle(Vector2.ZERO,5,Color("976a45"))
		c.draw_line(Vector2(-24,22),Vector2(24,22),Color("c68e62"),2)

static func cork(c:CanvasItem,plug:Vector2,small:bool)->void:
	c.draw_rect(Rect2(plug-Vector2(0,43),Vector2(93,86)),Color("c5834e"))
	c.draw_rect(Rect2(plug+Vector2(0,18),Vector2(93,25)),Color("a56238"))
	c.draw_rect(Rect2(plug+Vector2(0,-35),Vector2(93,12)),Color("e0a568"))
	oval(c,plug+Vector2(93,0),Vector2(12,43),Color("855431"))
	oval(c,plug+Vector2(93,0),Vector2(10,40),Color("da965b"))
	if small:return
	for p in [Vector2(19,8),Vector2(54,-13),Vector2(76,17)]:c.draw_line(plug+p,plug+p+Vector2(6,-1),Color("96623f"),3)

static func bottle(c:CanvasItem,at:Vector2,s:float,angle:float,kind:int,tag:=false,pages:=1,direction:=1.0,on_water:=true,empty:=false)->void:
	var scale:=Vector2(direction*s,s)
	var pose:=Transform2D(angle,scale,0,at)
	c.draw_set_transform_matrix(pose)
	back(c,kind)
	var small:=s<.24
	if not empty:scroll(c,-225,0,50+pages*2,small)
	front(c,kind,Vector2(215,0),tag,on_water,pose,small,empty)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

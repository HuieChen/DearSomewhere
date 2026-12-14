extends RefCounted
## Small two- and three-ink illustrations on the folio, correspondence and postage.
## The player's writing surface and the supplied illustrations stay unprinted.
const JADE := Color("305c56")
const SEA := Color("608982")
const RED := Color("b45b3c")
const GOLD := Color("e5ab49")
const IVORY := Color("fff3d8")

static func shadow(c:CanvasItem, r:Rect2, lift:=1.0)->void:
	for layer in range(10,0,-1):
		var spread:=float(layer)*.42*lift
		c.draw_rect(Rect2(r.position+Vector2(.55,.79)*spread,r.size).grow(.74*spread),Color(.16,.08,.04,.042-.003*layer))

static func _shape(c:CanvasItem,coords:Array,tint:Color)->void:
	var path:=PackedVector2Array()
	for i in range(0,coords.size(),2):path.append(Vector2(coords[i],coords[i+1]))
	c.draw_colored_polygon(path,tint)
	path.append(path[0])
	c.draw_polyline(path,tint,1.0,true)

static func _lemon(c:CanvasItem)->void:
	_shape(c,[-32,10,-29,6,-26,-4,-18,-12,-5,-16,8,-14,18,-8,23,-6,21,0,18,10,10,17,-2,21,-16,20,-26,15,-30,15],GOLD)
	_shape(c,[-23,14,-12,16,0,15,11,10,19,0,17,9,9,16,-2,20,-15,19],Color("d68537"))
	c.draw_arc(Vector2(-7,6),16,3.54,4.93,12,IVORY,3,true)
	for p in [Vector2(6,7),Vector2(10,3),Vector2(4,3)]:c.draw_circle(p,1.2,RED)
	c.draw_line(Vector2(18,-7),Vector2(26,-18),JADE,2,true)
	_shape(c,[18,-11,10,-13,3,-19,-1,-27,10,-26,17,-21],JADE)
	_shape(c,[21,-10,28,-11,35,-8,41,-1,32,0,25,-3],SEA)
	c.draw_line(Vector2(17,-13),Vector2(7,-22),Color("91ab80"),1.3,true)

static func _light(c:CanvasItem)->void:
	c.draw_circle(Vector2(14,-12),12,GOLD,true,-1,true)
	for x in [-26,-15]:
		var y:=-16 if x==-26 else -23
		c.draw_polyline(PackedVector2Array([Vector2(x-6,y-2),Vector2(x,y+1),Vector2(x+5,y-3)]),JADE,1.9,true)
	_shape(c,[-14,14,-10,-13,0,-13,5,14],JADE)
	_shape(c,[-11,12,-8,-12,-2,-12,1,12],IVORY)
	_shape(c,[-10,-1,0,-5,1,1,-11,5],RED)
	c.draw_rect(Rect2(-12,-20,14,8),JADE)
	c.draw_rect(Rect2(-9,-18,7,5),IVORY)
	_shape(c,[-15,-20,-5,-27,5,-20],RED)
	_shape(c,[-28,16,-19,11,-7,10,6,12,14,16],JADE)
	for i in 3:
		var y:=16+i*5
		var edge:=30-i*7
		c.draw_line(Vector2(-edge,y),Vector2(edge,y),SEA,2.5,true)

static func _record(c:CanvasItem)->void:
	c.draw_circle(Vector2(-6,1),26,JADE,true,-1,true)
	for r in [15,19,23]:
		for a in [.38,3.52]:c.draw_arc(Vector2(-6,1),r,a,a+1.34,16,SEA,1.4,true)
	c.draw_circle(Vector2(-6,1),10,RED,true,-1,true)
	c.draw_circle(Vector2(-6,1),2.4,IVORY)
	c.draw_line(Vector2(30,-21),Vector2(30,9),RED,3,true)
	c.draw_circle(Vector2(26,10),5,RED,true,-1,true)
	_shape(c,[30,-22,39,-16,40,-10,30,-15],RED)

static func _tea(c:CanvasItem)->void:
	c.draw_arc(Vector2(19,2),10,-1.72,1.8,18,JADE,4,true)
	_shape(c,[-26,-7,19,-7,16,9,10,17,-16,17,-22,10],SEA)
	_shape(c,[-22,8,16,8,10,17,-16,17],JADE)
	c.draw_line(Vector2(-25,-3),Vector2(18,-3),IVORY,2,true)
	_shape(c,[-31,19,27,19,19,23,-23,23],RED)
	for x in [-11,1]:
		var steam:=PackedVector2Array()
		for i in 16:steam.append(Vector2(x+sin(.35*i)*2,-12-i))
		c.draw_polyline(steam,RED,2,true)

static func _train(c:CanvasItem)->void:
	for i in 3:c.draw_circle(Vector2(-17+i*9,-19-i*2),3+i,IVORY,true,-1,true)
	c.draw_rect(Rect2(-22,-12,7,13),JADE)
	c.draw_rect(Rect2(-25,-15,13,5),JADE)
	c.draw_rect(Rect2(-28,-4,38,19),RED)
	c.draw_rect(Rect2(5,-15,25,30),JADE)
	c.draw_rect(Rect2(2,-17,31,4),JADE)
	c.draw_rect(Rect2(10,-10,14,11),IVORY)
	c.draw_rect(Rect2(-31,10,63,5),JADE)
	c.draw_circle(Vector2(-27,1),4,GOLD)
	for x in [-18,0,19]:
		c.draw_circle(Vector2(x,16),7,JADE,true,-1,true)
		c.draw_circle(Vector2(x,16),3,IVORY)
	c.draw_line(Vector2(-36,24),Vector2(36,24),SEA,3,true)

static func _motif(c:CanvasItem,kind:String)->void:
	match kind:
		"Mara","Lemon":_lemon(c)
		"Theo":_record(c)
		"June":_tea(c)
		"Train":_train(c)
		_:_light(c)

static func roundel(c:CanvasItem,at:Vector2,kind:String,factor:=1.0)->void:
	c.draw_set_transform(at,-.10,Vector2.ONE*factor)
	c.draw_circle(Vector2.ZERO,45,Color("f1dfb880"),true,-1,true)
	c.draw_arc(Vector2.ZERO,46,0,TAU,64,SEA,1.8,true)
	c.draw_arc(Vector2.ZERO,41,.42,2.78,32,SEA,1.3,true)
	c.draw_arc(Vector2.ZERO,41,3.47,5.86,32,SEA,1.3,true)
	_motif(c,kind)
	c.draw_set_transform(Vector2.ZERO)

static func postage(c:CanvasItem,at:Vector2,kind:String,factor:float)->void:
	c.draw_set_transform(at,0,Vector2.ONE*factor)
	var edge:=RED if kind=="Train" else JADE
	var field:=Color("acd1c0") if kind=="Lemon" else Color("f6dbad") if kind=="Train" else Color("b5d1cc")
	c.draw_rect(Rect2(-58,-43,116,86),IVORY)
	for side in [-1,1]:
		for x in range(-54,55,9):c.draw_circle(Vector2(x,42*side),4.0,IVORY,true,-1,true)
		for y in range(-36,37,9):c.draw_circle(Vector2(57*side,y),4.0,IVORY,true,-1,true)
	c.draw_rect(Rect2(-49,-34,98,68),field)
	c.draw_rect(Rect2(-52,-37,104,74),edge,false,2,true)
	_motif(c,kind)
	c.draw_set_transform(Vector2.ZERO)

static func letterhead(c:Control,who:String)->void:
	var rule:=Color("b79464")
	c.draw_line(Vector2(49,89),Vector2(465,89),rule,1.3,true)
	c.draw_line(Vector2(49,89),Vector2(109,89),RED,3,true)
	c.draw_line(Vector2(49,438),Vector2(591,438),Color("b794648c"),1.2,true)
	roundel(c,Vector2(548,56),who,.80)
	c.draw_line(Vector2(42,17),Vector2(598,17),Color("fff4db88"),1.0,true)

static func guide(c:Control,current:int)->void:
	var brass:=Color("ebc385")
	for i in 3:
		var at:=Vector2(40+i*365,27)
		if i>0:c.draw_line(at+Vector2(-34,-10),at+Vector2(-34,43),Color("ecc98861"),1.3,true)
		c.draw_circle(at,17,brass if current==i else Color("f3ddaeab"),current==i,-1 if current==i else 1.5,true)

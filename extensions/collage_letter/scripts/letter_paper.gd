extends RefCounted
const STOCK := [Color("eccba2"),Color("fff0d7"),Color("e4c4a1"),Color("f7e5b0")]
static func outline(rect: Rect2, style: int) -> PackedVector2Array:
	var points:=PackedVector2Array()
	var corners: Array=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	var depth: float=1.6 if style%4==0 else 0.6
	depth=minf(depth,minf(rect.size.x,rect.size.y)*0.15)
	for side in 4:
		var a: Vector2=corners[side];var b: Vector2=corners[(side+1)%4]
		var steps:=maxi(3,int(a.distance_to(b)/5))
		for k in steps:
			var t:=float(k)/steps
			# Only normal displacement, always inside the page's export rectangle.
			var inward: Vector2=(b-a).normalized().orthogonal()*-1
			var wobble: float=(0.42+0.30*sin(k*0.83+side*4)+0.20*sin(k*2.13+side))*depth
			points.append(a.lerp(b,t)+inward*wobble*sin(t*PI))
	return points

static func paint(node:CanvasItem,rect:Rect2,style:int,shadow:=true)->void:
	var poly:=outline(rect,style)
	if shadow:
		var below:=PackedVector2Array()
		for point in poly:below.append(point+Vector2(2,4))
		node.draw_colored_polygon(below,Color("3c291a42"))
	var stock:Color=STOCK[posmod(style,STOCK.size())]
	node.draw_colored_polygon(poly,stock)
	poly.append(poly[0])
	node.draw_polyline(poly,stock,1.15,true)

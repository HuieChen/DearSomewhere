extends RefCounted
const Fibre = preload("res://scripts/ui/paper_fibre.gd")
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

# Letter faces use the same scans as the correspondence on the post-office counter.
# Keep the existing clipping/stamp stock separate from the paper being written on.
const Art = preload("res://modules/letter_office/seaside_art.gd")

static func sheet(node:CanvasItem,rect:Rect2,style:int,shadow:=true)->void:
	if not rect.has_area():return
	Art.place(node,"sheet%d" % posmod(style,4),rect,4.0 if shadow else 0.0)

static func paint(node:CanvasItem,rect:Rect2,style:int,shadow:=true)->void:
	sheet(node,rect,style,shadow)

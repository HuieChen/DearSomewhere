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
const CATALOG=preload("res://assets/authoring/campaign_mail_20261204/catalog.json")
const ROLES:=["cans_sheet","thanks_sheet","rae_sheet","cici_sheet"]
static var scans:Dictionary={}

static func sheet(node:CanvasItem,rect:Rect2,style:int,shadow:=true)->void:
	if not rect.has_area():return
	var role:String=ROLES[posmod(style,ROLES.size())]
	var entry:Dictionary=CATALOG.data[role]
	if not scans.has(role):
		scans[role]=load("res://assets/authoring/campaign_mail_20261204/"+str(entry.cutout))
	var scan:Texture2D=scans[role]
	var b:Array=entry.cutout_bounds
	var sample:=Rect2(float(b[0]),float(b[1]),float(b[2]-b[0]),float(b[3]-b[1]))
	sample=sample.grow(-minf(sample.size.x,sample.size.y)*.075)
	if shadow:
		node.draw_rect(Rect2(rect.position+Vector2(2,4),rect.size),Color("3c291a42"),true,-1,true)
	# A narrow coverage ramp follows the cut edge, including when the page is tilted.
	var half_edge := minf(0.8, minf(rect.size.x, rect.size.y) * 0.25)
	var inner := rect.grow(-half_edge)
	var outer := rect.grow(half_edge)
	var inset := (inner.position - rect.position) / rect.size * sample.size
	node.draw_texture_rect_region(scan, inner, Rect2(sample.position + inset, sample.size - 2.0 * inset))
	Fibre.rect(node,inner)
	var inside := _corners(inner)
	var outside := _corners(outer)
	var colors := PackedColorArray([Color.WHITE, Color.WHITE, Color(1,1,1,0), Color(1,1,1,0)])
	for side in 4:
		var next := (side + 1) % 4
		var edge := PackedVector2Array([inside[side], inside[next], outside[next], outside[side]])
		var uvs := PackedVector2Array()
		for point in edge:
			uvs.append((sample.position + (point - rect.position) / rect.size * sample.size) / scan.get_size())
		node.draw_polygon(edge, colors, uvs, scan)


static func _corners(rect:Rect2)->PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x,rect.position.y),
		rect.end, Vector2(rect.position.x,rect.end.y)])


static func paint(node:CanvasItem,rect:Rect2,style:int,shadow:=true)->void:
	var poly:=outline(rect,style)
	if shadow:
		var below:=PackedVector2Array()
		for point in poly:below.append(point+Vector2(2,4))
		node.draw_colored_polygon(below,Color("3c291a42"))
	var stock:Color=STOCK[posmod(style,STOCK.size())]
	node.draw_colored_polygon(poly,stock)
	var coords:=PackedVector2Array()
	for point in poly:coords.append((point-rect.position)/rect.size)
	Fibre.polygon(node,poly,coords)
	poly.append(poly[0])
	node.draw_polyline(poly,stock,1.15,true)

extends Node2D

const Art = preload("res://modules/letter_office/seaside_art.gd")

static func art(id:String)->Texture2D:
	match id:
		"spoon":return preload("res://modules/letter_office/wax_spoon.png")
		"seal":return preload("res://modules/letter_office/wax_stamp.png")
		"beads":return preload("res://modules/letter_office/wax_pellets.png")
	return Art.get_art(id)

# Objects use the seated work surface coordinates.
const AREAS := {
	"beads": Rect2(1052,335,125,56),
	"spoon": Rect2(1181,338,197,59.71),
	"candle": Rect2(1247,126,118,185.08),
	"seal": Rect2(1096,167,77,143),
	"tape": Rect2(1038,610,98,52.06),
	"knife": Rect2(1172,675,185,27.75)
}
const WICK_SOURCE:=Vector2(59,70)
const CANDLE=preload("res://modules/letter_office/tarot_candle.png")
# Local UVs for the brass holder and the wax. Leave the printed flame
# and the books behind it outside the moving part of the scene.
const WAX_EDGE:=[Vector2(33,84),Vector2(35,78),Vector2(42,73),Vector2(51,70),Vector2(72,69),Vector2(84,66),Vector2(90,69),Vector2(91,76),Vector2(88,84),Vector2(87,97),Vector2(90,106),Vector2(87,112),Vector2(87,133),Vector2(84,136),Vector2(82,129),Vector2(82,171),Vector2(91,173),Vector2(105,179),Vector2(112,187),Vector2(109,201),Vector2(98,215),Vector2(83,222),Vector2(66,226),Vector2(47,225),Vector2(27,219),Vector2(15,210),Vector2(6,193),Vector2(4,186),Vector2(12,179),Vector2(23,175),Vector2(34,172),Vector2(35,117),Vector2(33,117)]
const HANDLE_EDGE:=[Vector2(105,182),Vector2(113,166),Vector2(120,161),Vector2(130,159),Vector2(139,164),Vector2(142,174),Vector2(139,185),Vector2(130,194),Vector2(117,197),Vector2(109,196),Vector2(111,190),Vector2(121,192),Vector2(131,187),Vector2(136,178),Vector2(134,170),Vector2(129,167),Vector2(121,168),Vector2(116,175),Vector2(114,189),Vector2(109,190)]
const PEN=preload("res://modules/letter_office/dip_pen.webp")
const PEN_REST=Rect2(990,426,69,242)

static func pen(canvas:CanvasItem)->void:
	canvas.draw_set_transform(PEN_REST.get_center(),-.64)
	var target:=Rect2(-83,-83,166,166)
	canvas.draw_texture_rect(PEN,Rect2(target.position+Vector2(-6,4),target.size),false,Color("2f190c66"))
	canvas.draw_texture_rect(PEN,target,false)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

static func candle_piece(canvas:CanvasItem,outline:Array,rect:Rect2)->void:
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for pixel:Vector2 in outline:
		var p:=pixel/Vector2(146,229)
		points.append(rect.position+p*rect.size)
		uv.append(p)
	canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,CANDLE)


# The painted wick is the same anchor in the idle and enlarged candle.
static func paint_flame(canvas:CanvasItem,wick:Vector2,scale:float,clock:float,cover:=0.0,ignition:=1.0)->void:
	var lean:=(5.7*sin(clock*4.3)+2.6*sin(clock*7.7+.5)+3.0*cover)*scale
	var height:=66.0*scale*(.72+.07*sin(clock*5.0)+.035*sin(clock*8.7))*(1.0-.27*cover)*ignition
	for core in [false,true]:
		var path:=PackedVector2Array()
		var radius:=scale*(6.0 if core else 12.0)
		for xy:Vector2 in [Vector2(0,0),Vector2(-.65,.08),Vector2(-1,.28),Vector2(-.8,.51),Vector2(0,1),Vector2(.45,.74),Vector2(1,.38),Vector2(.88,.16),Vector2(.56,.05)]:
			var y:=xy.y*(.62 if core else 1.0)
			path.append(wick+Vector2(xy.x*radius+lean*y*y,-height*y))
		canvas.draw_colored_polygon(path,Color("fff7ba") if core else Color("ffa12d"))

static func paint_candle(canvas:CanvasItem,rect:Rect2,lit:bool,clock:=0.0,cover:=0.0,ignition:=1.0)->void:
	var scale:=rect.size.x/146.0
	var wick:=rect.position+WICK_SOURCE*scale
	_foot(canvas,rect)
	candle_piece(canvas,HANDLE_EDGE,rect)
	candle_piece(canvas,WAX_EDGE,rect)
	canvas.draw_line(wick+Vector2(1,6)*scale,wick-Vector2(1,4)*scale,Color("60331c"),2.5*scale,true)
	if lit:paint_flame(canvas,wick,scale*1.64,clock,cover,ignition)

static func _foot(canvas:CanvasItem,rect:Rect2)->void:
	var at:=rect.position+rect.size*Vector2(.46,.93)
	for i in range(8,0,-1):
		var points:=PackedVector2Array()
		for step in 24:
			points.append(at+Vector2.from_angle(TAU*step/24)*rect.size.x*Vector2(.33+i*.022,.08+i*.013))
		canvas.draw_colored_polygon(points,Color(.18,.07,.03,.054-.005*i))

static func paint(canvas:CanvasItem,id:String,rect:Rect2)->void:
	if id=="candle":
		paint_candle(canvas,rect,false)
		return
	if id=="seal":_foot(canvas,rect)
	else:canvas.draw_texture_rect(art(id),Rect2(rect.position+Vector2(-3,5),rect.size),false,Color("2b100d55"))
	canvas.draw_texture_rect(art(id),rect,false)

func _draw()->void:
	for id:String in AREAS:paint(self,id,AREAS[id])


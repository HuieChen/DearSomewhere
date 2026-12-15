extends Node2D

const Art = preload("res://modules/letter_office/seaside_art.gd")

static func art(id:String)->Texture2D:
	return Art.get_art(id)

# Objects use the seated work surface coordinates.
const AREAS := {
	"beads": Rect2(1056,340,119,66),
	"spoon": Rect2(1183,348,197,59.71),
	"candle": Rect2(1265,178,94,147.41),
	"seal": Rect2(1111,182,53,139),
	"tape": Rect2(1038,610,98,52.06),
	"knife": Rect2(1172,675,185,27.75)
}
const WICK_SOURCE:=Vector2(58,66)
static var candle_glow:GradientTexture2D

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
	var texture:=art("candle")
	var scale:=rect.size.x/146.0
	var body:=Rect2(rect.position+Vector2(-10,64)*scale,Vector2(169,165)*scale)
	_foot(canvas,rect)
	var wick:=rect.position+WICK_SOURCE*scale
	if lit:
		# Keep the light pool still. Only the flame changes from frame to frame.
		if candle_glow==null:
			candle_glow=GradientTexture2D.new()
			candle_glow.width=256
			candle_glow.height=256
			candle_glow.fill=GradientTexture2D.FILL_RADIAL
			candle_glow.fill_from=Vector2(.5,.5)
			candle_glow.fill_to=Vector2(1,.5)
			var falloff:=Gradient.new()
			falloff.offsets=PackedFloat32Array([0,.27,1])
			falloff.colors=PackedColorArray([Color("ffc153a0"),Color("ffad3845"),Color("ffa33000")])
			candle_glow.gradient=falloff
		canvas.draw_texture_rect(candle_glow,Rect2(wick-Vector2(163,184)*scale,Vector2.ONE*326*scale),false)
	canvas.draw_texture_rect(texture,body,false)
	if lit:paint_flame(canvas,wick,scale,clock,cover,ignition)
	else:canvas.draw_line(wick+Vector2.DOWN*4*scale,wick-Vector2.DOWN*3*scale,Color("614535"),maxf(1,2.5*scale),true)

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
	else:
		for i in [2,4,6]:
			canvas.draw_texture_rect(art(id),Rect2(rect.position+Vector2(i*.5,i),rect.size),false,Color(.23,.12,.07,.09))
	canvas.draw_texture_rect(art(id),rect,false)

func _draw()->void:
	for id:String in AREAS:paint(self,id,AREAS[id])


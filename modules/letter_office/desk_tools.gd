extends Node2D

const ART := {
	"beads": preload("res://modules/letter_office/wax_pellets.png"),
	"spoon": preload("res://modules/letter_office/wax_spoon.png"),
	"candle": preload("res://modules/letter_office/tarot_candle.png"),
	"seal": preload("res://modules/letter_office/wax_stamp.png"),
	"tape": preload("res://modules/letter_office/desk_tape.png"),
	"knife": preload("res://modules/letter_office/craft_knife.png")
}
# Objects use the seated work surface coordinates.
const AREAS := {
	"beads": Rect2(1056,355,119,50.23),
	"spoon": Rect2(1183,348,197,59.71),
	"candle": Rect2(1265,178,94,147.41),
	"seal": Rect2(1104,188,67,123.42),
	"tape": Rect2(1038,610,98,52.06),
	"knife": Rect2(1172,675,185,27.75)
}
const WICK_SOURCE:=Vector2(58,66)
const CANDLE_BODY:=Rect2(0,66,146,163)
static var candle_glow:GradientTexture2D

# Deform the upper part of the painted flame. Its lower edge stays on the wick.
static func paint_flame(canvas:CanvasItem,wick:Vector2,scale:float,clock:float,cover:=0.0,ignition:=1.0)->void:
	var tex:Texture2D=ART.candle
	var lean:=(5.7*sin(clock*4.3)+2.6*sin(clock*7.7+.5)+3.0*cover)*scale
	var height:=66.0*scale*(.72+.07*sin(clock*5.0)+.035*sin(clock*8.7))*(1.0-.27*cover)*ignition
	var left:=wick.x-WICK_SOURCE.x*scale
	var right:=left+tex.get_width()*scale
	var bottom:=wick.y
	var strip:=PackedVector2Array([Vector2(left+lean,bottom-height),Vector2(right+lean,bottom-height),Vector2(right,bottom),Vector2(left,bottom)])
	var uv_bottom:=WICK_SOURCE.y/tex.get_height()
	canvas.draw_polygon(strip,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2(1,uv_bottom),Vector2(0,uv_bottom)]),tex)

static func paint_candle(canvas:CanvasItem,rect:Rect2,lit:bool,clock:=0.0,cover:=0.0,ignition:=1.0)->void:
	var texture:Texture2D=ART.candle
	var scale:=rect.size.x/texture.get_width()
	var body:=Rect2(rect.position+CANDLE_BODY.position*scale,CANDLE_BODY.size*scale)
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
	canvas.draw_texture_rect_region(texture,body,CANDLE_BODY)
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
			canvas.draw_texture_rect(ART[id],Rect2(rect.position+Vector2(i*.5,i),rect.size),false,Color(.23,.12,.07,.09))
	canvas.draw_texture_rect(ART[id],rect,false)

func _draw()->void:
	for id:String in AREAS:paint(self,id,AREAS[id])


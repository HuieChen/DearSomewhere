extends Node2D
const Marks = preload("res://modules/restaurant/world/seasoning_marks.gd")

var definition: Dictionary = {}
var dispense_mode: = "squeeze"
var liquid_state: Dictionary = {}
var overhead := false

# The wet footprint and the spatula's contact outline share the same area.
# A thin liquid wets a wider area than a thicker sauce of the same volume.
func footprint() -> PackedVector2Array:
	var ml := maxf(0.0,float(liquid_state.get("volume_ml",0.0)))
	var radius := clampf(sqrt(ml)*13.0,2.5,42.0)
	if dispense_mode == "powder": radius = clampf(sqrt(ml)*24.0,4,36)
	elif dispense_mode == "squeeze": radius *= .68
	var rim := PackedVector2Array()
	for i in 28:
		var theta := TAU*i/28.0
		var edge := 1.0 + .09*sin(theta*3.0) + .045*cos(theta*5.0)
		rim.append(Vector2(cos(theta),.78*sin(theta))*radius*edge)
	return rim

func _draw_overhead(color:Color, volume:float) -> void:
	var rim := footprint()
	var id := str(definition.get("id",""))
	var r := rim[0].length()
	if dispense_mode == "powder":
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.78))
		Marks.dust(self,id,Vector2.ZERO,volume,color,0,r*.85)
		draw_set_transform(Vector2.ZERO)
		return
	if dispense_mode=="squeeze" or id in ["honey","yogurt"]:
		draw_colored_polygon(rim,color.darkened(.21))
		draw_set_transform(Vector2(0,-r*.12),0,Vector2(.97,.90))
		draw_colored_polygon(rim,color)
		Marks.finish(self,id,Vector2.ZERO,r*.82,color,.8)
		draw_set_transform(Vector2.ZERO)
		return
	var oil := str(definition.get("id","")) in ["oil","sesame_oil"]
	draw_colored_polygon(rim,Color(color,.48 if oil else .86))
	draw_polyline(rim.slice(15,21),Color(color.lightened(.45),.72),1.4,true)
	draw_polyline(rim.slice(1,9),Color(color.darkened(.18),.58),1.0,true)
	draw_line(rim[18]*.65,rim[20]*.65,Color(1,.96,.77,.63),1.6,true)

func _draw() -> void :
	var color: = Color.from_string(str(definition.get("color", "d96143")), Color("d96143"))
	var volume: = maxf(0.0, float(liquid_state.get("volume_ml", 3.0)))
	if volume<=0.00001: return
	if overhead:
		_draw_overhead(color,volume)
		return
	var fullness: = clampf(sqrt(volume / 3.0), 0.55, 2.25)
	var mixedness: = clampf(float(liquid_state.get("mixedness", 0.0)), 0.0, 1.0)
	var layered: = bool(liquid_state.get("layered", false))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(fullness, 0.72 + fullness * 0.28))
	var id := str(definition.get("id",""))
	if dispense_mode=="powder":
		Marks.dust(self,id,Vector2.ZERO,volume,color,0,10.8)
	elif dispense_mode=="squeeze" or id in ["honey","yogurt"]:
		_polygon([Vector2(-12,3),Vector2(-10,-4),Vector2(-3,-6),Vector2(0,-10),Vector2(4,-5),Vector2(11,-3),Vector2(12,4),Vector2(6,8),Vector2(-7,8)],color)
		Marks.finish(self,id,Vector2.ZERO,10.0,color,.8)
	else:
		Marks.pool(self,id,Vector2.ZERO,10.4,color,0.0)
	if layered:
		draw_arc(Vector2(0, 2), 7, 0.1, PI - 0.1, 18, color.lightened(0.28), 2.0, true)
	elif mixedness > 0.05:
		draw_circle(Vector2(3, -1), 2.0 + mixedness * 1.5, color.lightened(0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _polygon(points: Array, color: Color) -> void :
	# Closed quadratic smoothing keeps thick pools from looking like rigid shards.
	var outline:=PackedVector2Array()
	for i in points.size():
		var a: Vector2=(points[(i-1+points.size())%points.size()]+points[i])*0.5
		var b: Vector2=points[i]
		var c: Vector2=(points[i]+points[(i+1)%points.size()])*0.5
		for j in 5:
			var t:=j/5.0
			outline.append(a*(1-t)*(1-t)+b*2*t*(1-t)+c*t*t)
	draw_colored_polygon(outline,color)

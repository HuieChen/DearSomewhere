extends RefCounted
## Hand-drawn detail over the actual exposed face. No screen-space stickers.
const Behavior = preload("res://modules/restaurant/domain/ingredient_behavior.gd")
const Volume = preload("res://modules/restaurant/domain/cut_volume.gd")

static func section(canvas: CanvasItem, face: Dictionary, profile: Dictionary, textured: bool, sheen: float, cooking: float) -> void:
	var length: float = face.a.distance_to(face.b)
	var depth: float = face.depth
	if depth < 1.3 or length < 4.5: return
	var pattern := str(profile.get("pattern",""))
	var light := Color((profile.flesh as Color).lightened(.46),.8)
	var dark := Color((profile.flesh as Color).darkened(.29),.69)
	var n := clampi(roundi(length/6.0),2,8)
	var width := clampf(depth*.09,.32,1.35)
	if not textured:
		for i in n:
			var u := .19+.62*(float(i)+.5)/n
			var v := .3+.16*float(i%2)
			match pattern:
				"gills","grain","strands","flakes","bands","stems","veins","layers","segments","marbled":
					var dx := .24/n if i%2==0 else -.19/n
					var ink := light if i%3!=0 else dark
					if pattern=="marbled": ink=Color(Color("6c8279"),.74)
					var path := PackedVector2Array([Volume.point(face,u-dx,.06),Volume.point(face,u,.34),Volume.point(face,u+dx*.32,.6)])
					canvas.draw_polyline(path,ink,width*(1.5 if pattern in ["bands","flakes","layers"] else .8),true)
				"holes","pearls","pores","specks","seeds","pith","pulp","kernels":
					var big := pattern in ["holes","pearls","kernels"]
					var at := Vector2(u,.4 if big else v)
					var radius := Vector2((.25 if big else .095)/n,.19 if big else .085)
					var ink := light if pattern in ["seeds","kernels","pith","pulp"] else dark
					canvas.draw_colored_polygon(Volume.oval(face,at,radius),ink)
					if big: canvas.draw_colored_polygon(Volume.oval(face,at-Vector2(.06/n,.06),radius*.38),light)
		if pattern in ["core","yolk"]:
			canvas.draw_colored_polygon(Volume.oval(face,Vector2(.5,.47),Vector2(.245,.29)),Color(profile.inner,.85))
	if sheen>.025 and cooking<.98:
		var wet := clampf(sheen*(1.0-.57*cooking),0,1)
		var a := Volume.point(face,.18,.12)
		var b := Volume.point(face,.62,.14)
		canvas.draw_line(a,b,Color(1,.93,.74,.56*wet),width,true)
		for j in 3:
			var pos := Volume.point(face,.31+.19*j,.42+.22*wet+sin(4.0*j)*.1)
			var radius := minf(depth*.16,length*.08)*wet*(1.0-j*.15)
			if radius < .22: continue
			canvas.draw_circle(pos,radius,Color(dark,.6),true,-1,true)
			canvas.draw_circle(pos-Vector2(.18,.33)*radius,radius*.69,Color(light,.9),true,-1,true)

static func breakdown(s: Dictionary) -> float:
	var f := float(s.get("converted_kg",0.0))/maxf(.000001,float(s.get("initial_kg",.1)))
	return smoothstep(.045,.68 if s.get("phase","")=="puree" else .96,f)

## A portion's own liquid, still carried by this body. The pan only receives
## the water accounted for by drain(), or sauce exchanged with a neighbour.
static func pool(canvas: CanvasItem, s: Dictionary, definition: Dictionary, center: Vector2, radius: Vector2) -> void:
	var initial := maxf(.000001,float(s.get("initial_kg",.1)))
	var retained := clampf(float(s.get("liquid_kg",0.0))/initial,0.0,1.0)
	if retained<=.001: return
	var p := Behavior.for_id(str(definition.get("id","")))
	if p.is_empty(): return
	var phase := str(s.get("phase",""))
	var dissolved := breakdown(s)
	var browning := maxf(float(s.brown[0]),float(s.brown[1]))
	var scorch := maxf(float(s.char[0]),float(s.char[1]))
	var colour := (p.flesh as Color).lerp(Color("a3582b"),browning*.54).lerp(Color("43261d"),scorch)
	var spread := float(s.get("spread",0.0))
	var size := radius * (.62+.34*sqrt(retained)+.04*spread)
	var edge := PackedVector2Array()
	for i in 32:
		var a := i*TAU/32.0
		var lobe := .94+.037*sin(a*3.0+spread)+.021*cos(a*5.0-spread*2.4)
		edge.append(center+Vector2.from_angle(a)*size*lobe)
	canvas.draw_colored_polygon(edge,Color(colour,.9*smoothstep(.001,.09,retained)))
	if dissolved < .025: return
	var ink := Color(colour.lightened(.45),.62*dissolved)
	var shade := Color(colour.darkened(.29),.8*dissolved)
	# Vary the broken strands with mixing, while keeping them still off heat.
	var strands: bool = phase=="puree" and p.pattern not in ["paste","core"]
	for j in (9 if strands else 5):
		var pos := center+Vector2.from_angle(j*2.4)*size*(.26+.077*(j%5))
		var t := float(j)*1.6+spread*2.0
		var dir := Vector2(cos(t),.5*sin(t))*size
		if strands or phase=="cheese":
			var d := dir*(.18+.065*(j%3))
			var bend := Vector2(-dir.y,dir.x*.24)*.19
			var line := PackedVector2Array([pos-d,pos+bend,pos+d*.54+bend*.5,pos+d])
			var width := clampf(size.y*.11,.44,1.9)
			canvas.draw_polyline(line,shade if j%3==0 else ink,width,true)
			if p.pattern=="pulp" and j%3==2:
				canvas.draw_circle(pos,width*.86,Color(Color("ffc878"),dissolved*.89),true,-1,true)
		elif phase=="fat":
			var r := clampf(radius.y*.075,.28,1.42)
			if browning>.15:
				canvas.draw_circle(pos,r,shade,true,-1,true)
			else:
				canvas.draw_arc(pos,r*(1+.42*sin(j+float(s.dose)*3)),0.0,TAU,12,ink,.48,true)
		else:
			canvas.draw_line(pos,pos+dir*.17,ink,.75,true)
	var shine := PackedVector2Array()
	for i in 10:
		shine.append(center+Vector2.from_angle(3.56+i*.116)*size*.78)
	canvas.draw_polyline(shine,ink,clampf(size.y*.087,.33,1.55),true)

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
	# Use broad flakes for fish, short staggered fibres for meat and holes in
	# the centre of a root. Keep the detail legible on the smaller pan copy.
	var pitch := 10. if pattern in ["holes","bands","flakes","segments","pith"] else 6.
	var n := clampi(roundi(length/pitch),2,8)
	var width := clampf(depth*.09,.32,1.35)
	if not textured:
		for i in n:
			var u := .19+.62*(float(i)+.5)/n
			var v := .3+.16*float(i%2)
			match pattern:
				"flakes","bands","layers","segments":
					var dx := .23/n
					var curve := PackedVector2Array()
					for j in 6:
						var t := j*.2
						var bend := dx*sin(t*PI)
						if pattern=="segments": bend=(.5-u)*t*.56
						elif pattern=="layers": bend=dx*(t*t*1.5-.6)
						elif pattern=="flakes": bend=dx*(1.-absf(2.*t-1.))
						curve.append(Volume.point(face,u+bend,.06+.61*t))
					canvas.draw_polyline(curve,light,width*1.17,true)
				"gills","grain","strands","stems","veins","marbled":
					var dx := .24/n if i%2==0 else -.19/n
					var ink := light if i%3!=0 else dark
					if pattern=="marbled": ink=Color(Color("6c8279"),.74)
					var path := PackedVector2Array([Volume.point(face,u-dx,.09+.08*(i%3)),Volume.point(face,u,.35),Volume.point(face,u+dx*.42,.49+.19*(i%2))])
					canvas.draw_polyline(path,ink,width*.77,true)
					if pattern in ["veins","stems","marbled"]:
						canvas.draw_line(path[1],Volume.point(face,u-dx*.85,.60),ink,width*.58,true)
				"holes","pearls","pores","specks","seeds","pith","pulp","kernels":
					var big := pattern in ["holes","pearls","kernels"]
					var at := Vector2(u,.4 if big else v)
					if pattern in ["pores","pulp","specks","seeds"]:
						at += Vector2(.072*sin(i*3.1+length)/n,.115*cos(i*4.+length))
					var radius := Vector2((.25 if big else .095)/n,.19 if big else .085)
					var ink := light if pattern in ["seeds","kernels","pith","pulp"] else dark
					canvas.draw_colored_polygon(Volume.oval(face,at,radius),ink)
					if big: canvas.draw_colored_polygon(Volume.oval(face,at-Vector2(.06/n,.06),radius*.38),light)
		if pattern in ["core","yolk"]:
			canvas.draw_colored_polygon(Volume.oval(face,Vector2(.5,.47),Vector2(.245,.29)),Color(profile.inner,.85))
			if pattern=="core":
				for j in 4:
					var t := .33+.114*j
					canvas.draw_line(Volume.point(face,t,.36),Volume.point(face,t+.012,.53+.12*sin(j*2.3)),dark,width*.7,true)
		elif pattern in ["cream","paste"]:
			canvas.draw_polyline(PackedVector2Array([Volume.point(face,.22,.35),Volume.point(face,.42,.26),Volume.point(face,.57,.38)]),light,width,true)
	if sheen>.025 and cooking<.98:
		var wet := clampf(sheen*(1.0-.57*cooking),0,1)
		var gloss := PackedVector2Array([Volume.point(face,.21,.16),Volume.point(face,.255,.11),Volume.point(face,.34,.14)])
		canvas.draw_polyline(gloss,Color(1,.93,.74,.58*wet),width,true)
		for j in 3:
			var u := .48 + .19*sin(2.2*j+length)
			var pos := Volume.point(face,u,.26+.31*wet+cos(4.0*j)*.19)
			var radius := minf(depth*.13,length*.06)*wet*(1.0-j*.22)
			if radius < .22: continue
			canvas.draw_circle(pos,radius,Color(dark,.6),true,-1,true)
			canvas.draw_circle(pos-Vector2(.18,.33)*radius,radius*.69,Color(light,.9),true,-1,true)

static func breakdown(s: Dictionary) -> float:
	var f := float(s.get("converted_kg",0.0))/maxf(.000001,float(s.get("initial_kg",.1)))
	return smoothstep(.012,.62 if s.get("phase","")=="puree" else .89,f)

## Sample the real cut footprint once. Any sauce left with a portion stays
## within its support, including narrow ends of a second diagonal cut.
static func boundary(polygon: PackedVector2Array, center: Vector2) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in 32:
		var ray := Vector2.from_angle(i*TAU/32.)*1024.
		for j in polygon.size():
			var hit = Geometry2D.segment_intersects_segment(center,center+ray,polygon[j-1],polygon[j])
			if hit is Vector2:
				ring.append(hit-center)
				break
	if ring.size()!=32: return PackedVector2Array()
	return ring

## A portion's own liquid, still carried by this body. The pan only receives
## the water accounted for by drain(), or sauce exchanged with a neighbour.
static func pool(canvas: CanvasItem, s: Dictionary, definition: Dictionary, center: Vector2, radius: Vector2, rim := PackedVector2Array()) -> void:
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
	var fill := smoothstep(.001,.10,retained)
	var seed := float(abs(str(definition.id).hash())%89)*.29
	var edge := silhouette(center,radius,rim,spread,fill,seed)
	var bottom := Transform2D(0.,Vector2(0,minf(radius.y*.074,1.1)))*edge
	canvas.draw_colored_polygon(bottom,Color(colour.darkened(.29),.78*fill))
	canvas.draw_colored_polygon(edge,Color(colour,.97*fill))
	var ink := Color(colour.lightened(.48),.74*fill)
	var shade := Color(colour.darkened(.25),.7*fill)
	var fruit: bool = p.pattern in ["pulp","seeds","grain","layers"] and phase=="puree"
	# Soft pulp still carries strips of the skin and pockets of translucent flesh.
	if fruit:
		for j in 4:
			var i := (int(seed)+8*j)%32
			var pos := center.lerp(edge[i],.69)
			var a := center.lerp(edge[(i+29)%32],.47)
			var b := center.lerp(edge[(i+2)%32],.54)
			var wedge := PackedVector2Array([a,center.lerp(edge[(i+30)%32],.8),pos,b,center.lerp(pos,.49)])
			var pulp := colour.lerp(Color("e89940"),.25) if p.pattern=="pulp" else colour
			canvas.draw_colored_polygon(wedge,Color(pulp.lightened(.12+.04*(j%2)),.83*fill))
			var peel := Color(str(definition.get("color","b65b30"))).darkened(.29)
			var path := PackedVector2Array([center.lerp(edge[(i+30)%32],.84),center.lerp(edge[i],.86),center.lerp(edge[(i+1)%32],.78)])
			canvas.draw_polyline(path,Color(peel,.79*fill),clampf(radius.y*.115,.45,1.75),true)
	if dissolved<.012: return
	var strands := fruit or phase=="cheese"
	for j in (9 if strands else 5):
		var i := (j*13+int(seed))%32
		var pos := center.lerp(edge[i],.23+.096*(j%5))
		var width := clampf(radius.y*.085,.37,1.4)
		if strands:
			var d := (edge[(i+5)%32]-edge[(i+29)%32])*(.10+.04*(j%3))
			var bend := (center-pos)*(.13+.18*sin(j*3.+spread*4.))
			var line := PackedVector2Array([pos-d,pos-d*.34+bend,pos+d*.54+bend*.5,pos+d])
			canvas.draw_polyline(line,shade if j%3==0 else ink,width,true)
			if p.pattern in ["pulp","seeds"] and j%3==2:
				canvas.draw_line(pos-d*.20,pos+d*.17,Color(Color("ffd283"),fill*.95),width*1.45,true)
		elif phase=="fat":
			if browning>.15:canvas.draw_circle(pos,width*.74,shade,true,-1,true)
			else:canvas.draw_arc(pos,width*(1+.42*sin(j+float(s.dose)*3)),0.0,TAU,12,ink,.48,true)
		else:
			canvas.draw_line(pos,pos.lerp(edge[(i+4)%32],.19),ink,width,true)
	var shine := PackedVector2Array()
	for i in range(19,24): shine.append(center.lerp(edge[i],.85))
	canvas.draw_polyline(shine,ink,clampf(radius.y*.075,.33,1.40),true)

static func silhouette(center: Vector2, radius: Vector2, rim: PackedVector2Array, spread: float, fill: float, seed: float) -> PackedVector2Array:
	var edge := PackedVector2Array()
	var spread_factor := .68+.24*fill+.08*spread
	for i in 32:
		var a := i*TAU/32.0
		var radial := Vector2.from_angle(a)*radius
		if not rim.is_empty():
			radial = rim[i]*.60+(rim[(i+31)%32]+rim[(i+1)%32])*.20
		var lobe := .91+.058*sin(a*3.0+spread+seed)+.029*cos(a*5.0-spread*2.4)
		var offset := radial*lobe*spread_factor
		edge.append(center+offset)
	return edge

static func contains(point: Vector2, s: Dictionary, id: String, center: Vector2, radius: Vector2, rim := PackedVector2Array()) -> bool:
	var liquid := float(s.get("liquid_kg",0.))/maxf(.000001,float(s.get("initial_kg",.1)))
	if liquid<.01: return false
	var edge := silhouette(center,radius,rim,float(s.get("spread",0.)),smoothstep(.001,.10,liquid),float(abs(id.hash())%89)*.29)
	return Geometry2D.is_point_in_polygon(point,edge)

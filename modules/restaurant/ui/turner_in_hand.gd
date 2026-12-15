extends RefCounted
## Local 3D camera for the illustrated overhead skillet. Positive Y points
## towards the cook and positive Z towards the eye. Units match the backdrop.
const LENGTH := 1.90
const WIDTH := 2.55
const FOCAL := 706.0
const LIP := Vector2(-37,0)
const TIP := 230.0
const NECK := 45.0
const DARK := Color("77604c")
const LIGHT := Color("f3e6d1")
const RING_STEPS := 16
const CAST := Vector2(.38,-.19)
var origin := Vector2.ZERO
var axes: Basis
var height := 0.0
var focus := Vector2.ZERO

func _init(yaw:float,pitch:float,roll:float,at:Vector2) -> void:
	axes = Basis(Vector3.BACK,yaw)*Basis(Vector3.UP,-pitch)*Basis(Vector3.RIGHT,roll)
	height = maxf(0.0,-LIP.x*LENGTH*axes.x.z)+absf(axes.y.z)*WIDTH*24.0
	origin = at
	# Frame the whole tool on the towel. Shift attention to the working
	# edge as it rises, so the end cannot swing across the controls.
	var aim := lerpf(253.0,LIP.x*LENGTH,smoothstep(.40,.91,axes.x.z))
	focus = Vector2(axes.x.x,axes.x.y)*aim

func project(local:Vector3) -> Vector2:
	var p := axes*local
	return origin+focus+(Vector2(p.x,p.y)-focus)*(FOCAL/(FOCAL-height-p.z))

func face(at:Vector2,depth := 0.0) -> Vector2:
	return project(Vector3(at.x*LENGTH,at.y*WIDTH,depth))

func ground(local:Vector3) -> Vector2:
	var p := axes*local
	return origin+Vector2(p.x,p.y)+CAST*maxf(0,height+p.z)

func end_height() -> float:
	return height+axes.x.z*LENGTH*TIP

func _ring(x:float,radius:float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in RING_STEPS:
		var a := TAU*i/RING_STEPS
		points.append(project(Vector3(x*LENGTH,cos(a)*radius,sin(a)*radius)))
	return points

func _shaft(layer:Node2D) -> void:
	# The ferrule, rounded grip and end face are actual cross-sections
	# of the same shaft. Draw from the blade towards the raised end.
	var rings := [Vector2(NECK-6,14.5),Vector2(110,14.0),Vector2(113,17.0),
		Vector2(120,17.0),Vector2(124,19.0),Vector2(217,22.0),
		Vector2(222,22.0),Vector2(227,20.5),Vector2(TIP,17.5)]
	var colors := [Color("c6baaa"),DARK,Color("a3896e"),Color("e3d5bf"),
		Color("c2b29f"),Color("c2b29f"),Color("bdab94"),Color("ecdfc8")]
	var near := _ring(rings[0].x,rings[0].y)
	# Light comes across the folded towel. Hide the far half of the tube.
	var light := Vector3(-.76,-.39,.52).normalized()
	for j in range(1,rings.size()):
		var far := near
		var section:Vector2 = rings[j]
		near = _ring(section.x,section.y)
		for i in RING_STEPS:
			var k := (i+1)%RING_STEPS
			var normal := (near[i]-far[i]).cross(far[k]-far[i])
			if normal>=-.0001: continue
			var a := TAU*(i+.5)/RING_STEPS
			var side := axes*Vector3(0,cos(a),sin(a))
			var shade := light.dot(side)
			var paint:Color = colors[j-1]
			if shade<-.05: paint = paint.lerp(DARK,.52)
			elif shade>.64: paint = paint.lerp(LIGHT,.77)
			elif shade>.26: paint = paint.lerp(LIGHT,.27)
			# These four corners already define a quad. A grazing face
			# can be subpixel thin, so avoid re-triangulating its outline.
			var corners := PackedVector2Array([far[i],far[k],near[k],near[i]])
			layer.draw_primitive(corners,PackedColorArray([paint,paint,paint,paint]),PackedVector2Array())
	if axes.x.z>.08:
		layer.draw_colored_polygon(near,Color("f2e5cf"))
		layer.draw_colored_polygon(_ring(TIP+.14,13.2),Color("cfbda4"))
		layer.draw_colored_polygon(_ring(TIP+.20,8.2),Color("a48d72"))
		layer.draw_colored_polygon(_ring(TIP+.35,6.4),Color("80674f"))

func _blade_points(depth:float,shadow:bool) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for x:Vector2 in [Vector2(-40,-31.5),Vector2(NECK,-31.5),Vector2(NECK,31.5),Vector2(-40,31.5)]:
		var local := Vector3(x.x*LENGTH,x.y*WIDTH,depth)
		corners.append(ground(local) if shadow else project(local))
	return corners

func _blade(layer:Node2D,texture:Texture2D,depth:float,shade:Color,shadow:=false) -> void:
	var uv := (40.0+NECK)/texture.get_width()
	layer.draw_polygon(_blade_points(depth,shadow),PackedColorArray([shade]),
		PackedVector2Array([Vector2.ZERO,Vector2(uv,0),Vector2(uv,1),Vector2.DOWN]),texture)

func paint_shadow(layer:Node2D,texture:Texture2D,above:float) -> void:
	var offset := Vector2(3,4)+CAST*above
	var shade := Color(.13,.08,.045,.29)
	layer.draw_set_transform(offset,0.0)
	_blade(layer,texture,0.0,shade,true)
	# Cast the circular grip and its end bevel onto the pan. The farther
	# the grip is from the surface, the softer and fainter its silhouette.
	var air := clampf((end_height()+above)/430.0,0.0,1.0)
	var root := ground(Vector3(NECK*LENGTH,0,0))
	var tip := ground(Vector3(219.0*LENGTH,0,0))
	var cross := (tip-root).normalized().orthogonal()
	for spread:float in [1.0,.5,0.0]:
		var blur := spread*(2.0+air*13.0)
		var half_span := cross*(13.0+blur*.12)
		var outline := PackedVector2Array([root+half_span,root-half_span])
		for i in RING_STEPS:
			var a := TAU*i/RING_STEPS
			var offset3 := Vector3(0,cos(a),sin(a))
			var rim := ground(Vector3(219.0*LENGTH,0,0)+offset3*22.0)
			var penumbra := (rim-tip).normalized()*blur
			outline.append(rim+penumbra)
			outline.append(ground(Vector3(TIP*LENGTH,0,0)+offset3*17.5)+penumbra)
		var hull := Geometry2D.convex_hull(outline)
		hull.resize(hull.size()-1)
		var opacity := lerpf(.105,.065,air)*(1.0-.55*spread)
		layer.draw_colored_polygon(hull,Color(.11,.075,.045,opacity))
	layer.draw_set_transform(Vector2.ZERO,0.0)

func paint(layer:Node2D,texture:Texture2D,blade:bool,shaft:bool) -> void:
	if blade:
		# Carry the authored slots all the way through the metal thickness.
		for i in range(8,0,-1):
			_blade(layer,texture,-float(i),Color(.55,.49,.43))
		_blade(layer,texture,0.0,Color.WHITE.lerp(Color(.83,.78,.71),axes.x.z*.69))
		var left := face(Vector2(-39,-28))
		var right := face(Vector2(-39,28))
		layer.draw_line(left,right,LIGHT,2.6,true)
	if shaft: _shaft(layer)

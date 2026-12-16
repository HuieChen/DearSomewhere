extends RefCounted
## Local 3D camera for the illustrated overhead skillet. Positive Y points
## towards the cook and positive Z towards the eye. Units match the backdrop.
# Match the original utensil drawing on the towel and in the cook's hand.
# Frame the entire projection, including the blade's swept contact area.
const SCALE := .92
const LENGTH := 1.90
const WIDTH := 2.55
const FLAT_SIZE := Vector2(LENGTH,WIDTH)*SCALE
const FOCAL := 706.0
const PROFILE_PERSPECTIVE := .22
const LIP := Vector2(-37,0)
const TIP := 230.0
const NECK := 49.0
const BLADE_PITCH_RATIO := .91
const EDGE_DEPTH := 5
const CAST := Vector2(.26,-.13)
var origin := Vector2.ZERO
var axes: Basis
var height := 0.0
var focus := Vector2.ZERO
var _blade_reach := Vector2.ZERO

func _init(yaw:float,pitch:float,roll:float,at:Vector2) -> void:
	axes = Basis(Vector3.BACK,yaw)*Basis(Vector3.UP,-pitch)*Basis(Vector3.RIGHT,roll)
	height = maxf(0.0,-LIP.x*LENGTH*axes.x.z)+absf(axes.y.z)*WIDTH*24.0
	origin = at
	# The blade sits a little flatter than the raised grip. Only its
	# length along the pan changes. Both lie flush when resting.
	_blade_reach = Vector2.RIGHT.rotated(yaw)*(cos(pitch*BLADE_PITCH_RATIO)-cos(pitch))
	# Frame the whole tool on the towel. Shift attention to the working
	# edge as it rises, so the end cannot swing across the controls.
	var aim := lerpf(253.0,LIP.x*LENGTH,smoothstep(.40,.91,axes.x.z))
	focus = Vector2(axes.x.x,axes.x.y)*aim
	# The near end of a long utensil can balloon halfway through a rotation.
	# Shift the lens centre along the tool, keeping one projection for the
	# handle, its neck and the contact geometry, with no scale jump on pickup.
	if axes.x.z > .001:
		var cap := (TIP-LIP.x)*LENGTH*(1.0+.115*smoothstep(0.0,1.2,pitch))
		var near := FOCAL/(FOCAL-height-TIP*LENGTH*axes.x.z)
		var far := FOCAL/(FOCAL-height-LIP.x*LENGTH*axes.x.z)
		var span := cos(pitch)*LENGTH*(TIP*near-LIP.x*far) + _blade_offset(LIP.x*LENGTH).length()
		var shift := (span-cap)/(near-far)
		focus = Vector2.RIGHT.rotated(yaw)*maxf(aim*cos(pitch),shift)

# Apply the same correction about the neck to the painting, contact
# polygon and cast shadow. Points on the shaft keep their original pose.
func _blade_offset(x:float) -> Vector2:
	return _blade_reach*minf(x-NECK*LENGTH,0.0)

func project(local:Vector3) -> Vector2:
	# Keep the wrist's reach and the contact line. Use a near-parallel
	# projection across the width, like the other painted utensils.
	var axis := axes.x*local.x
	var cross_section := axes*Vector3(0,local.y,local.z)
	var distance := FOCAL-height-axis.z
	var center := focus+(Vector2(axis.x,axis.y)-focus)*(FOCAL/distance)
	var point := axis+cross_section
	var full := focus+(Vector2(point.x,point.y)-focus)*(FOCAL/(distance-cross_section.z))
	var flat := center+Vector2(cross_section.x,cross_section.y)
	return origin+(flat.lerp(full,PROFILE_PERSPECTIVE)+_blade_offset(local.x))*SCALE

func face(at:Vector2,depth := 0.0) -> Vector2:
	return project(Vector3(at.x*LENGTH,at.y*WIDTH,depth))

func ground(local:Vector3) -> Vector2:
	var p := axes*local
	return origin+(Vector2(p.x,p.y)+CAST*maxf(0,height+p.z)+_blade_offset(local.x))*SCALE

func end_height() -> float:
	return height+axes.x.z*LENGTH*TIP

# The two strips use the original painting, including its rounded handle.
# Split at the neck so the lip can slide underneath the food independently.
func _strip(layer:Node2D,texture:Texture2D,start:float,stop:float,depth:float,shade:Color,shadow:=false) -> void:
	# Split along the painted centre line. A single diagonal across all
	# the transparent space either side of the handle kinks its outline.
	var half_span := 31.5 if start<NECK else 10.5
	var a := Vector3(start*LENGTH,0,depth)
	var b := Vector3(stop*LENGTH,0,depth)
	var mid_a := ground(a) if shadow else project(a)
	var mid_b := ground(b) if shadow else project(b)
	var size := texture.get_size()
	var u := Vector2(start+40,31.5)/size
	var v := Vector2(stop+40,31.5)/size
	var colors := PackedColorArray([shade])
	for side in 2:
		var y := -half_span if side==0 else half_span
		a.y = y*WIDTH
		b.y = a.y
		var edge_a := ground(a) if shadow else project(a)
		var edge_b := ground(b) if shadow else project(b)
		var row := (31.5+y)/size.y
		var uv := PackedVector2Array([u,v,Vector2(v.x,row),Vector2(u.x,row)])
		layer.draw_polygon(PackedVector2Array([mid_a,mid_b,edge_b,edge_a]),colors,uv,texture)

func paint_shadow(layer:Node2D,texture:Texture2D,above:float) -> void:
	layer.draw_set_transform(Vector2(2,3)+CAST*above,0.0)
	var air := clampf((end_height()+above)/430.0,0.0,1.0)
	_strip(layer,texture,-40.0,NECK,0.0,Color(.17,.10,.06,.21),true)
	_strip(layer,texture,NECK,TIP,0.0,Color(.17,.10,.06,lerpf(.19,.065,air)),true)
	layer.draw_set_transform(Vector2.ZERO,0.0)

func paint(layer:Node2D,texture:Texture2D,blade:bool,shaft:bool,seam:=NECK) -> void:
	for i in range(EDGE_DEPTH,-1,-1):
		var shade := Color.WHITE if i==0 else Color(.73,.68,.63)
		if blade: _strip(layer,texture,-40.0,NECK,-float(i),shade)
		var tone := Color(1.06,1.04,1.01) if i==0 else shade
		if blade and seam>NECK: _strip(layer,texture,NECK,seam,-float(i),tone)
		if shaft and seam<TIP: _strip(layer,texture,seam,TIP,-float(i),tone)

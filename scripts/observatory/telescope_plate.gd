extends Control
## Fixed, sparse sky. Projection uses the original non-coplanar star positions.
const FONT=preload("res://assets/fonts/DearRounded.tres")
var image:Texture2D
var nebula:=true
var zoom:=1.0
var pan:=Vector2.ZERO
var points:=PackedVector2Array()
var pattern:Dictionary={}
var lines_strength:=0.0
var reveal:=0.0
var stars:=PackedVector3Array()
const FIELD:=Rect2(0,0,1200,590)

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true
	var rng:=RandomNumberGenerator.new();rng.seed=1207
	for i in 72:stars.append(Vector3(rng.randf_range(18,1182),rng.randf_range(18,572),rng.randf_range(.6,1.5)))

func image_rect()->Rect2:
	if image==null:return Rect2()
	var dims:=image.get_size()
	var fitted:=dims*minf(FIELD.size.x/dims.x,FIELD.size.y/dims.y)*zoom
	var limit:=(fitted-FIELD.size).max(Vector2.ZERO)*.5
	pan=pan.clamp(-limit,limit)
	return Rect2((FIELD.size-fitted)*.5+pan,fitted)

func _draw()->void:
	draw_rect(FIELD,Color("202e38"))
	if nebula:
		if image!=null:draw_texture_rect(image,image_rect(),false,Color(.90,.90,.90,1))
		return
	for star in stars:draw_circle(Vector2(star.x,star.y),star.z,Color(.71,.76,.76,.42))
	var pairs:Array=pattern.get("lines",[])
	var count:=int(ceil(pairs.size()*reveal))
	for i in mini(count,pairs.size()):
		var a:=int(pairs[i][0]);var b:=int(pairs[i][1])
		if a<points.size() and b<points.size():draw_line(points[a],points[b],Color(.83,.78,.60,.7*lines_strength),1.5,true)
	for i in points.size():
		var main:bool=i in pattern.get("main_stars",[])
		var radius:=3.8 if main else 2.5
		draw_circle(points[i],radius+3,Color(.84,.80,.64,.08+.08*lines_strength))
		draw_circle(points[i],radius,Color("eee4c9"))

static func projected(data:Dictionary,offset:Vector2i)->PackedVector2Array:
	var reference:=Vector2(data.reference_angles[0],data.reference_angles[1])
	var solution:=Vector2(data.solution[0],data.solution[1])
	var angles:=reference+(Vector2(offset)-solution)*.04
	var basis:=Basis.from_euler(Vector3(angles.y,angles.x,0))
	var inverse:=Transform3D(basis,basis*Vector3(0,0,14)).affine_inverse()
	var result:=PackedVector2Array()
	for raw:Array in data.positions:
		var point:Vector3=inverse*Vector3(raw[0],raw[1],raw[2])
		if point.z>=-.01:return PackedVector2Array()
		result.append(FIELD.size*.5+Vector2(point.x,-point.y)/-point.z*FIELD.size.y/(2*tan(deg_to_rad(27.5))))
	return result

static func normalized(points_to_normalize:PackedVector2Array)->PackedVector2Array:
	var center:=Vector2.ZERO
	for point in points_to_normalize:center+=point
	center/=maxi(points_to_normalize.size(),1)
	var radius:=0.0
	for point in points_to_normalize:radius+=point.distance_squared_to(center)
	radius=sqrt(radius/maxi(points_to_normalize.size(),1))
	var result:=PackedVector2Array()
	for point in points_to_normalize:result.append((point-center)/maxf(radius,.0001))
	return result

static func projection_error(data:Dictionary,projected_points:PackedVector2Array)->float:
	if projected_points.size()!=data.template.size() or projected_points.size()<3:return INF
	var target:=PackedVector2Array()
	for raw:Array in data.template:target.append(Vector2(raw[0],raw[1]))
	for point in projected_points:
		if not FIELD.has_point(point):return INF
	var a:=normalized(projected_points);var b:=normalized(target);var result:=0.0
	for i in a.size():result+=a[i].distance_to(b[i])
	return result/a.size()

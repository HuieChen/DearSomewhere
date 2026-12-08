extends Node3D
## Image-based 3D cloud reconstruction; source photographs are immutable.
## Depth is a presentation choice, not measured astronomical tomography.
var camera:Camera3D
var model:Node3D
var components:Array[MeshInstance3D]=[]
var vertices:=0
var bounds:=AABB()
var panorama:ShaderMaterial
var loaded_id:=""
const MIN_FOV:=26.0
const MAX_FOV:=85.0
const SKY_ROTATION:=Vector3(.45,.4,.2)
func _ready()->void:
	camera=Camera3D.new();camera.near=.1;camera.far=1500;camera.fov=50;add_child(camera)
	var environment:=WorldEnvironment.new();var env:=Environment.new()
	var sky_image:=Image.load_from_file("res://assets/observatory_20261207/starmap_8k.jpg")
	sky_image.generate_mipmaps()
	panorama=ShaderMaterial.new();panorama.shader=preload("res://scripts/observatory/panoramic_sky.gdshader")
	panorama.set_shader_parameter("star_map",ImageTexture.create_from_image(sky_image))
	var sky:=Sky.new();sky.sky_material=panorama;sky.radiance_size=Sky.RADIANCE_SIZE_32
	env.background_mode=Environment.BG_SKY;env.sky=sky
	env.sky_rotation=SKY_ROTATION
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("b1b7d0");env.ambient_light_energy=.7
	environment.environment=env;add_child(environment)
# Each selected image has its own continuous surrounding sky.
# Apparent size and reconstructed depth are an artistic layout.
const HEADINGS=[Vector2(0,0),Vector2(1.3,.20),Vector2(2.55,-.18),Vector2(-2.3,.12),Vector2(-1.10,-.24),
	Vector2(.55,.78),Vector2(1.8,.83),Vector2(3.05,.72),Vector2(-1.95,.85),Vector2(-.65,.80),
	Vector2(.5,-.78),Vector2(1.76,-.78),Vector2(3.02,-.84),Vector2(-2.,-.83),Vector2(-.7,-.85),
	Vector2(0,1.30),Vector2(2.1,1.30),Vector2(-2.1,1.30),Vector2(.9,-1.34),Vector2(-2.25,-1.34)]
func build(entry:Dictionary)->void:
	if loaded_id==str(entry.id):return
	loaded_id=str(entry.id)
	if is_instance_valid(model):remove_child(model);model.queue_free()
	components.clear();vertices=0;model=Node3D.new();add_child(model)
	var entries=preload("res://scripts/observatory/telescope_catalog.gd").entries()
	for i in entries.size():
		if entries[i].id!=entry.id:continue
		var image:=Image.load_from_file("res://assets/observatory_20261207/"+str(entries[i].get("image",str(entries[i].id)+".jpg")))
		image.generate_mipmaps()
		var texture:=ImageTexture.create_from_image(image)
		panorama.set_shader_parameter("nebula_image",texture)
		var sheet:=MeshInstance3D.new();var grid:=PlaneMesh.new()
		grid.orientation=PlaneMesh.FACE_Z
		var aspect:=image.get_width()/float(image.get_height())
		grid.size=Vector2(150,150/aspect)
		grid.subdivide_width=128;grid.subdivide_depth=128
		var data:=grid.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
		var depth_image:Image=image.duplicate();depth_image.resize(128,128,Image.INTERPOLATE_LANCZOS)
		for vertex in points.size():
			var uv:Vector2=uvs[vertex]
			var c:Color=depth_image.get_pixel(clampi(int(uv.x*127),0,127),clampi(int(uv.y*127),0,127))
			var l:float=c.r*.2126+c.g*.7152+c.b*.0722
			var depth:float=(l-.35)*12+sin(uv.x*5.1)*cos(uv.y*4.7)*3
			points[vertex]=Vector3(points[vertex].x*(120-depth)/120,points[vertex].y*(120-depth)/120,depth)
		data[Mesh.ARRAY_VERTEX]=points
		var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data);sheet.mesh=mesh
		var material:=ShaderMaterial.new();material.shader=preload("res://scripts/observatory/nebula_depth.gdshader")
		material.set_shader_parameter("source_image",texture);sheet.material_override=material
		var anchor:=Node3D.new();anchor.rotation=Vector3(HEADINGS[i].y,-HEADINGS[i].x,0);model.add_child(anchor)
		anchor.add_child(sheet);sheet.position.z=-120
		
		components.append(sheet);vertices+=points.size()
	bounds=AABB(Vector3(-180,-180,-180),Vector3(360,360,360))
func heading(index:int)->Vector2:return HEADINGS[index]
func pose(yaw:float,pitch:float,zoom:float,travel:=Vector3.ZERO)->void:
	camera.position=travel+Vector3(sin(yaw)*3,sin(pitch)*2,cos(yaw)*3-3)
	panorama.set_shader_parameter("cloud_origin",Basis.from_euler(SKY_ROTATION).inverse()*travel/240.0)
	camera.fov=clampf(zoom,MIN_FOV,MAX_FOV)
	camera.look_at(camera.position+Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)),Vector3.UP)

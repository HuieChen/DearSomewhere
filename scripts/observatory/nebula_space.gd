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
var target_frame:=Basis.IDENTITY
var dust_view:SubViewport
var dust_ink:ShaderMaterial
var dust_screen:MeshInstance3D
var starfield:MultiMeshInstance3D
static var grain:ImageTexture3D
const FIELD_PERIOD:=512.0
const RETREAT:=-18.0

# World axes for the target's corridor. Unlike a camera-relative effect this
# frame stays put when the observer turns to look across or behind it.
func route_local(station:float)->Vector3:
	var entrance:=smoothstep(0.0,14.0,station)
	var angle:=TAU*fposmod(station,FIELD_PERIOD)/FIELD_PERIOD
	return Vector3(5.5*sin(3.0*angle)*entrance,2.8*sin(5.0*angle)*entrance,station)

func route_position(station:float)->Vector3:
	return target_frame*route_local(station)

func closest_station(offset:Vector3)->float:
	var local:=target_frame.inverse()*offset
	return maxf(local.z,RETREAT)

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
	_make_volume()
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
		var aim:=heading(i)
		var rotation:=Basis.from_euler(Vector3(aim.y,-aim.x,0))
		target_frame=Basis(rotation.x,rotation.y,-rotation.z)
		dust_ink.set_shader_parameter("survey",texture)
		var aspect:=image.get_width()/float(image.get_height())
		# Reuse a small level of the uploaded photograph for the palette and relief.
		var level:=maxi(0,image.get_mipmap_count()-8)
		var depth_image:=Image.create_from_data(maxi(1,image.get_width()>>level),maxi(1,image.get_height()>>level),true,image.get_format(),image.get_data().slice(image.get_mipmap_offset(level)))
		image=null
		var palette:Image=depth_image.duplicate()
		palette.resize(8,8,Image.INTERPOLATE_LANCZOS)
		var hue:=Color.BLACK
		for y in 8:
			for x in 8:hue+=palette.get_pixel(x,y)
		var peak:=maxf(.001,maxf(hue.r,maxf(hue.g,hue.b)))
		var pigment:=Vector3(hue.r,hue.g,hue.b)/peak
		dust_ink.set_shader_parameter("cool_ink",Vector3(.15,.32,.53).lerp(pigment*.29,.22))
		dust_ink.set_shader_parameter("warm_ink",Vector3(.61,.31,.17).lerp(pigment*.54,.44))
		dust_ink.set_shader_parameter("phase",.19+float(i)*.371)
		_make_stars(i)
		var sheet:=MeshInstance3D.new();var grid:=PlaneMesh.new()
		grid.orientation=PlaneMesh.FACE_Z
		grid.size=Vector2(181,181/aspect)
		grid.subdivide_width=128;grid.subdivide_depth=128
		var data:=grid.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
		depth_image.resize(128,128,Image.INTERPOLATE_LANCZOS)
		for vertex in points.size():
			var uv:Vector2=uvs[vertex]
			var c:Color=depth_image.get_pixel(clampi(int(uv.x*127),0,127),clampi(int(uv.y*127),0,127))
			var l:float=c.r*.2126+c.g*.7152+c.b*.0722
			var depth:float=(l-.35)*12+sin(uv.x*5.1)*cos(uv.y*4.7)*3
			points[vertex]=Vector3(points[vertex].x*(184-depth)/184,points[vertex].y*(184-depth)/184,depth)
		data[Mesh.ARRAY_VERTEX]=points
		var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data);sheet.mesh=mesh
		var material:=ShaderMaterial.new();material.shader=preload("res://scripts/observatory/nebula_depth.gdshader")
		material.set_shader_parameter("source_image",texture);sheet.material_override=material
		var anchor:=Node3D.new();anchor.rotation=Vector3(aim.y,-aim.x,0);model.add_child(anchor)
		anchor.add_child(sheet);sheet.position.z=-184
		components.append(sheet);vertices+=points.size()
	bounds=AABB(Vector3(-180,-180,-180),Vector3(360,360,360))
func heading(index:int)->Vector2:
	if index<HEADINGS.size():return HEADINGS[index]
	# Keep the saved headings of the original twenty. Distribute additional
	# observation routes across the surrounding sphere.
	return Vector2(wrapf(index*2.39996323,-PI,PI),asin(1.8*fposmod(index*.75487767,1.0)-.9))
func _make_volume()->void:
	if not grain:
		var noise:=FastNoiseLite.new()
		noise.seed=16391
		noise.frequency=.090
		noise.fractal_octaves=3
		noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		var slices:=noise.get_seamless_image_3d(64,64,64,false,.18)
		grain=ImageTexture3D.new()
		grain.create(slices[0].get_format(),64,64,64,false,slices)
	dust_view=SubViewport.new()
	dust_view.name="DustRadiance"
	dust_view.size=Vector2i(768,432)
	dust_view.disable_3d=true
	dust_view.transparent_bg=true
	dust_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(dust_view)
	var field:=ColorRect.new()
	dust_ink=ShaderMaterial.new()
	dust_ink.shader=preload("res://scripts/observatory/dust_passage.gdshader")
	dust_ink.set_shader_parameter("grain",grain)
	field.material=dust_ink
	field.size=Vector2(dust_view.size)
	dust_view.add_child(field)
	dust_screen=MeshInstance3D.new()
	dust_screen.name="InterstellarDust"
	var quad:=QuadMesh.new()
	quad.size=Vector2(2,2)
	dust_screen.mesh=quad
	dust_screen.custom_aabb=AABB(Vector3(-1000,-1000,-1000),Vector3.ONE*2000)
	dust_screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://scripts/observatory/passage_composite.gdshader")
	pigment.set_shader_parameter("clouds",dust_view.get_texture())
	pigment.render_priority=2
	dust_screen.material_override=pigment
	add_child(dust_screen)

func _make_stars(index:int)->void:
	# Sparse knots of light sit at real depths in the banks, never in the eye.
	# The survey stars on the celestial sphere have no translation parallax.
	var random:=RandomNumberGenerator.new()
	random.seed=73133+index*971
	starfield=MultiMeshInstance3D.new()
	starfield.name="DustLights"
	var stars:=MultiMesh.new()
	stars.transform_format=MultiMesh.TRANSFORM_3D
	stars.use_colors=true
	var dot:=QuadMesh.new()
	dot.size=Vector2.ONE
	stars.mesh=dot
	stars.instance_count=2100
	for i in stars.instance_count:
		var z:=random.randf_range(0,FIELD_PERIOD)
		var theta:=random.randf_range(0.0,TAU)
		var radius:=random.randf_range(6.2,33.0)
		var spot:=route_local(z)+Vector3(cos(theta)*radius,sin(theta)*radius*.82,0)
		var width:=random.randf_range(.034,.139)
		stars.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*width),target_frame*spot))
		var tone:=Color("c5d9ee").lerp(Color("ffe0bd"),random.randf())
		tone.a=random.randf_range(.42,.90)
		stars.set_instance_color(i,tone)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://scripts/observatory/passage_stars.gdshader")
	ink.set_shader_parameter("route_axis",target_frame.z)
	ink.set_shader_parameter("period",FIELD_PERIOD)
	ink.render_priority=3
	starfield.custom_aabb=AABB(Vector3.ONE*-640,Vector3.ONE*1280)
	starfield.material_override=ink
	starfield.multimesh=stars
	starfield.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(starfield)

func flow(seconds:float)->void:
	dust_ink.set_shader_parameter("flow_angle",TAU*fposmod(seconds,180.0)/180.0)
	dust_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func pose(yaw:float,pitch:float,zoom:float,station:float,offset:Vector3)->void:
	var local_eye:=route_local(station)
	local_eye.z=wrapf(station,-128.0,FIELD_PERIOD-128.0)
	camera.position=target_frame*local_eye+offset
	var photo:=components[0]
	photo.visible=station<172
	if photo.visible:
		photo.material_override.set_shader_parameter("approach_alpha",1.0-smoothstep(115,172,station))
	dust_ink.set_shader_parameter("entrance_z",clampf(station,-128,160))

	camera.fov=clampf(zoom,MIN_FOV,MAX_FOV)
	camera.look_at(camera.position+Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)),Vector3.UP)
	var local:=target_frame.inverse()
	dust_ink.set_shader_parameter("eye",local*camera.position)
	dust_ink.set_shader_parameter("view_right",local*camera.basis.x)
	dust_ink.set_shader_parameter("view_up",local*camera.basis.y)
	dust_ink.set_shader_parameter("view_forward",local*(-camera.basis.z))
	dust_ink.set_shader_parameter("lens",tan(deg_to_rad(camera.fov)*.5))
	dust_ink.set_shader_parameter("aspect",float(dust_view.size.x)/dust_view.size.y)
	dust_view.render_target_update_mode=SubViewport.UPDATE_ONCE

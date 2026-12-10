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
var structure:Node3D
var structure_materials:Array[ShaderMaterial]=[]
var structure_source:= ""
static var grain:ImageTexture3D
const FIELD_PERIOD:=512.0
const RETREAT:=-18.0
const STRUCTURE_START:=126.0
const INTERIOR_START:=168.0
const SCATTER=preload("res://scripts/observatory/cloud_scatter.gdshader")
const SCIENCE_MODELS:={
	"pillars": ["https://science.nasa.gov/3d-resources/pillars-of-creation/",Color("bc8372"),83.0],
	"crab": ["https://www.si.edu/object/dpo_3d_200117",Color("88bcea"),99.0],
}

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
	components.clear();structure_materials.clear();structure_source="";structure=null
	vertices=0;model=Node3D.new();add_child(model)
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
		if loaded_id in SCIENCE_MODELS:
			_build_science_model(texture)
		elif loaded_id=="eta_carinae":
			_build_cliffs(texture,depth_image)
	bounds=AABB(Vector3(-180,-180,-180),Vector3(360,360,360))
func _build_science_model(texture:Texture2D)->void:
	var definition:Array=SCIENCE_MODELS[loaded_id]
	var source_path:="res://assets/observatory_20261207/"+loaded_id+"_science_mesh.json"
	var dataset:Variant=JSON.parse_string(FileAccess.get_file_as_string(source_path))
	if not dataset is Dictionary:return
	structure_source=definition[0]
	structure=Node3D.new()
	structure.name="SurveyStructure"
	structure.transform=Transform3D(target_frame,target_frame*Vector3(0,0,204))
	model.add_child(structure)
	var span:float=definition[2]
	for part:Dictionary in dataset.parts:
		var cloud_data:=Marshalls.base64_to_raw(part.vertices).to_float32_array()
		var points:=PackedVector3Array()
		var normals:=PackedVector3Array()
		for i in range(0,cloud_data.size(),6):
			points.append(Vector3(cloud_data[i],cloud_data[i+1],cloud_data[i+2])*span)
			normals.append(Vector3(cloud_data[i+3],cloud_data[i+4],cloud_data[i+5]))
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_INDEX]=Marshalls.base64_to_raw(part.triangles).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var surface:=MeshInstance3D.new()
		surface.name=str(part.name).validate_node_name()
		surface.mesh=mesh
		surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint:=ShaderMaterial.new()
		paint.shader=SCATTER
		var tone:Color=definition[1]
		if loaded_id=="crab" and str(part.name).begins_with("Jet"):tone=Color("b9d9ff")
		paint.set_shader_parameter("pigment",Vector3(tone.r,tone.g,tone.b))
		paint.set_shader_parameter("grain",grain)
		paint.set_shader_parameter("survey",texture)
		paint.set_shader_parameter("extent",span)
		paint.render_priority=1
		paint.set_shader_parameter("gain",0.0)
		surface.material_override=paint
		structure.add_child(surface)
		structure_materials.append(paint)

func _build_cliffs(texture:Texture2D,relief:Image)->void:
	# One continuous erosion front follows the warm/cool boundary of the
	# original Gum 31 image. Depth is a visual interpretation of the Webb
	# image and STScI's published flythrough, not a measured 3D dataset.
	structure_source="https://svs.gsfc.nasa.gov/31348/"
	structure=Node3D.new()
	structure.name="ContinuousCosmicCliffs"
	structure.transform=Transform3D(target_frame,target_frame*Vector3(0,0,157))
	model.add_child(structure)
	var crest:=PackedFloat32Array()
	for x in 128:
		var edge:=.49
		for y in range(20,113):
			var pigment:=relief.get_pixel(x,y)
			var below:=relief.get_pixel(x,y+6)
			if (pigment.r-pigment.b)+(below.r-below.b)>.23 and below.r>.34:
				edge=float(y)/127.0
				break
		crest.append(edge)
	var terrain:Image=relief.duplicate()
	terrain.resize(32,32,Image.INTERPOLATE_LANCZOS)
	var grid:=PlaneMesh.new()
	grid.size=Vector2.ONE
	grid.subdivide_width=126
	grid.subdivide_depth=78
	var data:=grid.surface_get_arrays(0)
	var uvs:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var points:=PackedVector3Array()
	for i in uvs.size():
		var p:=uvs[i]
		var x:=roundi(p.x*127)
		var edge:=0.0
		for dx in range(-10,11):
			edge+=crest[clampi(x+dx,0,127)]*float(11-absi(dx))/121.0
		var uv:=Vector2(p.x,lerpf(edge,.995,p.y))
		var position:=uv*31.0
		var lower:=Vector2i(position.floor())
		var upper:=Vector2i(position.ceil())
		var fraction:=position-Vector2(lower)
		var ink:Color=terrain.get_pixelv(lower).lerp(terrain.get_pixel(upper.x,lower.y),fraction.x).lerp(
			terrain.get_pixel(lower.x,upper.y).lerp(terrain.get_pixelv(upper),fraction.x),fraction.y)
		var flank:=7.0*pow(absf(2.0*p.x-1.0),1.5)
		var elevation:float=(.53-edge)*46.0+(ink.get_luminance()-.35)*24.0+flank-14.0
		points.append(Vector3((p.x-.5)*116.0,elevation,p.y*117.0))
		uvs[i]=uv
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_TEX_UV]=uvs
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var surface:=MeshInstance3D.new()
	surface.name="CliffSurface"
	surface.mesh=mesh
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://scripts/observatory/nebula_depth.gdshader")
	paint.set_shader_parameter("source_image",texture)
	paint.set_shader_parameter("crest_surface",true)
	paint.render_priority=1
	surface.material_override=paint
	structure.add_child(surface)
	structure_materials.append(paint)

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
	var reveal:=smoothstep(STRUCTURE_START,INTERIOR_START,station)
	photo.visible=reveal<1.0
	if photo.visible:
		photo.material_override.set_shader_parameter("approach_alpha",1.0-reveal)
	if structure:
		structure.visible=reveal>0.0 and station<360.0
		for paint:ShaderMaterial in structure_materials:
			paint.set_shader_parameter("gain" if loaded_id in SCIENCE_MODELS else "approach_alpha",reveal)
	# Atmosphere is secondary to the real survey and, where available, its
	# reconstructed structure. Never obscure the approach with the old tunnel.
	dust_screen.material_override.set_shader_parameter("veil",lerpf(.055,.20,reveal))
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

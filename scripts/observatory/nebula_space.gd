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
const SHAPE_FILE:="res://data/observatory/flight_shapes.json"
const FAMILIES:=["pillar","cliff","web","veil","shell","ring","bubble","wings","cluster","dark","fan"]
var profiles:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SHAPE_FILE))
var target_frame:=Basis.IDENTITY
var dust_view:SubViewport
var dust_ink:ShaderMaterial
var dust_screen:MeshInstance3D
var starfield:MultiMeshInstance3D
var structure:Node3D
var structure_materials:Array[ShaderMaterial]=[]
var structure_source:=""
var scientific_density:ImageTexture3D
static var grain:ImageTexture3D
const LIVE_DUST:=Vector2i(896,504)
const PHOTO_DUST:=Vector2i(1536,864)
const FIELD_PERIOD:=512.0
const RETREAT:=-18.0
const STRUCTURE_START:=101.0
const INTERIOR_START:=168.0
const SCIENCE_CENTER:=Vector3(0,0,204)
const SCIENCE_MODELS:={
	"pillars": ["https://science.nasa.gov/3d-resources/pillars-of-creation/",Color("bc8372"),83.0],
	"crab": ["https://www.si.edu/object/dpo_3d_200117",Color("88bcea"),99.0],
}

# World axes for the target's corridor. Unlike a camera-relative effect this
# frame stays put when the observer turns to look across or behind it.
func route_local(station:float)->Vector3:
	# One shallow approach, then a straight sightline. Only the two
	# published volumes need clearance to see their illuminated faces.
	var position:=Vector3(3.0*tanh(station*.024),0.0,station)
	var bank:=smoothstep(42,200,station)*(1.0-smoothstep(230,372,station))
	if loaded_id=="pillars":position.x+=11.0*bank
	if loaded_id=="crab":position+=Vector3(-7,10,0)*bank
	return position

func route_position(station:float)->Vector3:
	return target_frame*route_local(station)

func closest_station(offset:Vector3)->float:
	var local:=target_frame.inverse()*offset
	return maxf(local.z,RETREAT)

const MIN_FOV:=26.0
const MAX_FOV:=85.0
const SKY_ROTATION:=Vector3(.45,.4,.2)
const SKY_FILE:="res://assets/observatory_20261207/starmap_8k.jpg"

# File decoding and mipmaps can overlap Anne's walk or a chart hover.
# Only the main thread creates textures. Bound speculation to one chart.
class Decode:
	var path:String
	var image:Image
	var job:int
	func _init(file:String)->void:
		path=file
		job=WorkerThreadPool.add_task(read_image)
	func read_image()->void:
		image=preload("res://scripts/rebuild/raw_art.gd").read(path)
		image.generate_mipmaps()
	func finish()->Image:
		WorkerThreadPool.wait_for_task_completion(job)
		return image

static var incoming_sky:Decode
static var sky_cache:ImageTexture
var incoming_chart:Decode

static func prepare_sky()->void:
	if not incoming_sky and not sky_cache:
		incoming_sky=Decode.new(SKY_FILE)

static func release_sky()->void:
	if incoming_sky:incoming_sky.finish()
	incoming_sky=null
	sky_cache=null

func chart_file(entry:Dictionary)->String:
	return "res://assets/observatory_20261207/"+str(entry.get("image",str(entry.id)+".jpg"))

func anticipate(entry:Dictionary)->void:
	if loaded_id==str(entry.id):return
	var path:=chart_file(entry)
	if incoming_chart:
		if incoming_chart.path==path or not WorkerThreadPool.is_task_completed(incoming_chart.job):return
		incoming_chart.finish()
	incoming_chart=Decode.new(path)

func _exit_tree()->void:
	if incoming_chart:
		incoming_chart.finish()
		incoming_chart=null

func _ready()->void:
	camera=Camera3D.new();camera.near=.1;camera.far=1500;camera.fov=50;add_child(camera)
	var environment:=WorldEnvironment.new();var env:=Environment.new()
	if not sky_cache:
		prepare_sky()
		sky_cache=ImageTexture.create_from_image(incoming_sky.finish())
		incoming_sky=null
	panorama=ShaderMaterial.new();panorama.shader=preload("res://scripts/observatory/panoramic_sky.gdshader")
	panorama.set_shader_parameter("star_map",sky_cache)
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
	components.clear();structure_materials.clear();structure_source="";structure=null;scientific_density=null
	dust_ink.set_shader_parameter("measured_density",null)
	vertices=0;model=Node3D.new();add_child(model)
	var entries=preload("res://scripts/observatory/telescope_catalog.gd").entries()
	for i in entries.size():
		if entries[i].id!=entry.id:continue
		var path:=chart_file(entry)
		var image:Image
		if incoming_chart and incoming_chart.path==path:
			image=incoming_chart.finish()
			incoming_chart=null
		else:
			image=preload("res://scripts/rebuild/raw_art.gd").read(path)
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
		_configure_field(depth_image,aspect)
		_make_stars(i,depth_image)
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
			var depth:float=(l-.35)*2.1+sin(uv.x*5.1)*cos(uv.y*4.7)*1.15
			points[vertex]=Vector3(points[vertex].x*(184-depth)/184,points[vertex].y*(184-depth)/184,depth)
		data[Mesh.ARRAY_VERTEX]=points
		var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data);sheet.mesh=mesh
		var material:=ShaderMaterial.new();material.shader=preload("res://scripts/observatory/nebula_depth.gdshader")
		material.set_shader_parameter("source_image",texture);sheet.material_override=material
		var anchor:=Node3D.new();anchor.rotation=Vector3(aim.y,-aim.x,0);model.add_child(anchor)
		anchor.add_child(sheet);sheet.position.z=-184
		components.append(sheet);vertices+=points.size()
		if loaded_id in SCIENCE_MODELS:
			_build_science_volume()
		elif loaded_id=="eta_carinae":
			_build_cliffs(texture,depth_image)
	bounds=AABB(Vector3(-180,-180,-180),Vector3(360,360,540))

# The axis, centre in the photograph, minor/major ratio and feature count
# are authored per chart. Find actual contrasting colour regions in its mip
# rather than tinting every cloud blue/orange from a single average.
func _configure_field(image:Image,aspect:float)->void:
	var profile:Array=profiles[loaded_id]
	var angle:=deg_to_rad(float(profile[1]))
	var anchor:=Vector2(profile[2],profile[3])
	var palette:=image.duplicate() as Image
	palette.resize(28,28,Image.INTERPOLATE_LANCZOS)
	var a:=Vector3.ZERO
	var b:=Vector3.ZERO
	var best:=0.0
	for y in range(2,26):
		for x in range(2,26):
			var c:=palette.get_pixel(x,y)
			var score:float=c.s*sqrt(c.v)
			if score>best:
				best=score
				a=Vector3(c.r,c.g,c.b)/maxf(c.v,.01)
	best=0.0
	for y in range(2,26):
		for x in range(2,26):
			var c:=palette.get_pixel(x,y)
			var ink:=Vector3(c.r,c.g,c.b)/maxf(c.v,.01)
			var score:=a.distance_to(ink)*sqrt(c.v)*(.45+c.s)
			if score>best:
				best=score
				b=ink
	# The Hubble Ring has a cyan cavity, a gold-white rim and a red outer
	# shock. A brightest-pixel search favours a single foreground star here.
	if loaded_id=="ring":
		a=Vector3(.98,.35,.28)
		b=Vector3(.11,.78,.98)
	dust_ink.set_shader_parameter("m57",loaded_id=="ring")
	dust_ink.set_shader_parameter("family",FAMILIES.find(profile[0]))
	dust_ink.set_shader_parameter("axis",Vector2.from_angle(angle))
	dust_ink.set_shader_parameter("anchor",anchor)
	dust_ink.set_shader_parameter("flattening",float(profile[4]))
	dust_ink.set_shader_parameter("features",float(profile[5]))
	dust_ink.set_shader_parameter("phase",float(loaded_id.hash()%10007)*TAU/10007.0)
	dust_ink.set_shader_parameter("aspect_photo",aspect)
	dust_ink.set_shader_parameter("mineral",a)
	dust_ink.set_shader_parameter("ion",b)
func _build_science_volume()->void:
	var definition:Array=SCIENCE_MODELS[loaded_id]
	var path:="res://assets/observatory_20261207/"+loaded_id+"_science_volume.json"
	var dataset:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not dataset is Dictionary:return
	var side:int=dataset.size
	var stride:=side*side
	var raw:=Marshalls.base64_to_raw(dataset.density).decompress(stride*side,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=stride*side:return
	var slices:Array[Image]=[]
	for z in side:
		slices.append(Image.create_from_data(side,side,false,Image.FORMAT_R8,raw.slice(z*stride,(z+1)*stride)))
	scientific_density=ImageTexture3D.new()
	if scientific_density.create(Image.FORMAT_R8,side,side,side,false,slices)!=OK:
		scientific_density=null
		return
	structure_source=definition[0]
	var tone:Color=definition[1]
	dust_ink.set_shader_parameter("measured_density",scientific_density)
	dust_ink.set_shader_parameter("volume_center",SCIENCE_CENTER)
	dust_ink.set_shader_parameter("volume_width",float(definition[2])*float(dataset.axis_length))
	dust_ink.set_shader_parameter("volume_pigment",Vector3(tone.r,tone.g,tone.b))
	dust_ink.set_shader_parameter("filament_core",loaded_id=="crab")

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
	data[Mesh.ARRAY_TEX_UV2]=uvs.duplicate()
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
	dust_view.size=LIVE_DUST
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

func _make_stars(index:int,image:Image)->void:
	# Sparse knots of light sit at real depths in the banks, never in the eye.
	# The survey stars on the celestial sphere have no translation parallax.
	var random:=RandomNumberGenerator.new()
	random.seed=73133+index*971
	var seeds:Array[Vector2]=[]
	var colors:Array[Color]=[]
	var profile:Array=profiles[loaded_id]
	var depths:Array[float]=[]
	var knot_sizes:Array[float]=[]
	var cluster_count:=18 if profile[0]=="cluster" else 3+int(profile[5])
	var on_rim:bool=profile[0] in ["ring","bubble","shell"]
	var direction:=Vector2.from_angle(deg_to_rad(float(profile[1])))
	var across:=direction.orthogonal()
	var first_z:=random.randf_range(0.,FIELD_PERIOD)
	var knots:=image.duplicate() as Image
	knots.resize(80,80,Image.INTERPOLATE_LANCZOS)
	# Spread the stars around luminous knots lifted from this chart. Pick
	# bright points in separate neighbourhoods, retaining their apparent hues.
	for j in cluster_count:
		var best:=-1.0
		var point:=Vector2i.ZERO
		for k in 20:
			var candidate:=Vector2i(random.randi_range(9,70),random.randi_range(9,70))
			var value:=knots.get_pixelv(candidate).get_luminance()
			var displacement:=(Vector2(candidate)/79.-Vector2(profile[2],profile[3]))*Vector2(153,-153)
			for prior in seeds:
				value*=smoothstep(3.,20.,prior.distance_to(displacement))
			if value>best:
				point=candidate
				best=value
		var source:=knots.get_pixelv(point)
		var uv:=Vector2(point)/79.0-Vector2(profile[2],profile[3])
		var projected:=uv*Vector2(153,-153)
		if on_rim:
			var theta:=atan2(projected.dot(across)/float(profile[4]),projected.dot(direction))
			projected=(direction*cos(theta)+across*sin(theta)*float(profile[4]))*random.randf_range(34.,71.)
		seeds.append(projected)
		depths.append(fposmod(first_z+(float(j)+random.randf_range(-.32,.32))*FIELD_PERIOD/cluster_count,FIELD_PERIOD))
		knot_sizes.append(random.randf_range(3.5,15.0))
		colors.append(source.lightened(.48))
	starfield=MultiMeshInstance3D.new()
	starfield.name="DustLights"
	var stars:=MultiMesh.new()
	stars.transform_format=MultiMesh.TRANSFORM_3D
	stars.use_colors=true
	var dot:=QuadMesh.new()
	dot.size=Vector2.ONE
	stars.mesh=dot
	stars.instance_count=7600
	for i in stars.instance_count:
		var z:=random.randf_range(0,FIELD_PERIOD)
		var theta:=random.randf_range(0.0,TAU)
		# Uniform area density around the entire chart. A tube attached to
		# the flight path would put the same white knot in every vanishing point.
		var radius:=sqrt(random.randf())*148.0
		var spot:=Vector3(cos(theta)*radius,sin(theta)*radius,z)
		var width:=random.randf_range(.032,.18)
		var tone:=Color("99c8ff").lerp(Color("ffce9b"),random.randf())
		if i<cluster_count*(62 if profile[0]=="cluster" else 28):
			var k:=i%cluster_count
			var core:=seeds[k]
			var spread:=knot_sizes[k]
			var scatter:=direction*random.randfn()+across*random.randfn()*float(profile[4])
			spot=Vector3(core.x+scatter.x*spread,core.y+scatter.y*spread,depths[k]+random.randfn()*spread)
			tone=colors[k].lerp(tone,.46)
			width=random.randf_range(.31,.56) if i<cluster_count else random.randf_range(.019,.116)
		stars.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*width),target_frame*spot))
		tone.a=random.randf_range(.46,.97)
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

func exposure_quality(full:bool)->void:
	dust_view.size=PHOTO_DUST if full else LIVE_DUST
	dust_view.get_child(0).size=Vector2(dust_view.size)
	dust_ink.set_shader_parameter("samples",108 if full else 64)
	dust_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func expose_motion(tangent:Vector3,speed:float)->void:
	var shutter:=.027*smoothstep(1.0,27.0,absf(speed))
	starfield.material_override.set_shader_parameter("exposure_path",tangent*clampf(speed,-34,34)*shutter)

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
			paint.set_shader_parameter("approach_alpha",reveal)
	# Atmosphere is secondary to the real survey and, where available, its
	# reconstructed structure. Never obscure the approach with the old tunnel.
	var measured:=reveal*(1.0-smoothstep(205,290,station)) if scientific_density else 0.0
	dust_ink.set_shader_parameter("measured_gain",measured)
	var veil:=.04+.11*smoothstep(0,108,station)+.72*reveal
	if structure:veil*=1.0-.62*reveal*(1.0-smoothstep(221,286,station))
	dust_screen.material_override.set_shader_parameter("veil",lerpf(veil,1.0,measured))
	# Only the camera rig wraps. The density field always samples the full
	# itinerary. Star instances are recycled outside the visible range.
	var block:=floori((station+128.0)/FIELD_PERIOD)
	starfield.material_override.set_shader_parameter("block_index",float(block))

	camera.fov=clampf(zoom,MIN_FOV,MAX_FOV)
	camera.rotation=Vector3(pitch,-yaw,0.0)
	var local:=target_frame.inverse()
	dust_ink.set_shader_parameter("eye",route_local(station)+local*offset)
	dust_ink.set_shader_parameter("view_right",local*camera.basis.x)
	dust_ink.set_shader_parameter("view_up",local*camera.basis.y)
	dust_ink.set_shader_parameter("view_forward",local*(-camera.basis.z))
	dust_ink.set_shader_parameter("lens",tan(deg_to_rad(camera.fov)*.5))
	dust_ink.set_shader_parameter("aspect",float(dust_view.size.x)/dust_view.size.y)
	dust_view.render_target_update_mode=SubViewport.UPDATE_ONCE

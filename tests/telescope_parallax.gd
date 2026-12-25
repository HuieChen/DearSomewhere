extends SceneTree
## Render the live chart at matched waypoints. Keep flow time fixed to isolate
## translation, including across the old star instance recycling boundary.
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
const SUBJECTS=[0,1,2,3,4,5,6,7,8,13,14,37]
const WAYPOINTS=[0,133,195,336,528,848,1555,3072]
var view:Control
var out:=OS.get_environment("TELESCOPE_QA")
var checks:=0
var failures:Array[String]=[]
var records:Dictionary={}

func _initialize()->void:call_deferred("run")

func verify(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures.append(what)
		print("FAIL ",what)

func press(code:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	root.push_input(e)

func move(frames:int)->void:
	for j in frames:view._glide(1.0/60)

func check_axis(id:String)->void:
	# A short tube of dense stars projects onto the same central patch at
	# every station. Test the physical distribution, not JPEG brightness.
	var stars:MultiMesh=view.space.starfield.multimesh
	var axis:Vector3=view.space.target_frame.z
	var inner:=0
	for n in stars.instance_count:
		var point:=stars.get_instance_transform(n).origin
		if point.slide(axis).length_squared()<22.*22.:inner+=1
	verify(inner<stars.instance_count*.105,id+" no shared central star tube")

func render_at(z:float,label:String="")->Image:
	view.station=z
	view.station_goal=z
	view._camera()
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:Image=view.render.get_texture().get_image()
	if not label.is_empty():frame.save_jpg(out.path_join(label+".jpg"),.94)
	frame.resize(240,135,Image.INTERPOLATE_BILINEAR)
	return frame

func controls()->void:
	view.reset_view()
	var initial:Basis=view.space.camera.basis
	press(KEY_D,true)
	move(65)
	press(KEY_D,false)
	move(60)
	var lateral:Vector3=view.route_offset
	verify(lateral.length()>10.0 and lateral.dot(view.space.target_frame.x)>10.0 and view.station==0,"D moves across the view")
	verify(not view.gliding and view.space.camera.basis.is_equal_approx(initial),"sideways braking, fixed heading")
	view.select_target(3)
	verify(view.route_offset==Vector3.ZERO,"new target starts on its own route")
	view.select_target(5)
	verify(view.route_offset.is_equal_approx(lateral),"saved lateral position")
	press(KEY_A,true)
	press(KEY_W,true)
	move(100)
	verify(view.route_offset.dot(view.space.target_frame.x)<0.0 and view.station>20.0,"W and A together")
	view.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var old:Vector3=view.travel
	move(25)
	verify(not view.left_held and not view.forward_held and view.travel==old,"lost focus")
	view.toggle_mount()
	press(KEY_D,true)
	move(60)
	press(KEY_D,false)
	verify(view.travel==old,"mount blocks strafing")
	view.toggle_mount()
	view.reset_view()
	press(KEY_W,true)
	move(6000)
	press(KEY_W,false)
	move(60)
	verify(view.station>3100.0,"W beyond six old periods")
	var deep:float=view.station
	press(KEY_D,true)
	move(420)
	press(KEY_D,false)
	move(60)
	verify(view.route_offset.length()>80 and view.route_offset.length()<85,"deep flank")
	view.select_target(1)
	view.select_target(5)
	verify(is_equal_approx(view.station,deep) and view.route_offset.length()>80,"deep flank restored")
	press(KEY_S,true)
	move(80)
	press(KEY_S,false)
	move(60)
	verify(view.station<deep-10 and not view.gliding,"back out")
	view.reset_view()

func run()->void:
	root.unfocusable=true
	root.size=Vector2i(1280,720)
	root.position=Vector2i(-14000,-14000)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	view=Viewer.new()
	view.save_state=func(_save:Dictionary):return true
	root.add_child(view)
	view.size=Vector2(1600,900)
	view.set_process(false)
	view.select_target(5)
	controls()
	var sweep:bool="--all-charts" in OS.get_cmdline_user_args()
	var ids:Dictionary={}
	var fingerprints:Dictionary={}
	for i in view.entries.size():
		var id:String=view.entries[i].id
		var profile:Array=view.space.profiles[id]
		verify(profile.size()==6 and profile[0] in view.space.FAMILIES and profile[4]>0 and profile[5]>=2,id+" shape")
		verify(not ids.has(str(profile)),id+" distinct profile")
		ids[str(profile)]=true
		if i not in SUBJECTS and not sweep:continue
		view.select_target(i)
		view.reset_view()
		check_axis(id)
		if i in SUBJECTS:
			for z in WAYPOINTS:await render_at(z,id+"-"+str(z))
		var reference:=await render_at(528,id+"-528" if i not in SUBJECTS else "")
		var pixels:=reference.get_data().hex_encode().sha256_text()
		verify(not fingerprints.has(pixels),id+" independent interior")
		fingerprints[pixels]=true
		var next:=await render_at(1040)
		var change:float=next.compute_image_metrics(reference,false).mean
		verify(change>1.25,id+" different after 512")
		var here:=await render_at(528)
		verify(here.get_data()==reference.get_data(),id+" retraces position")
		view.route_offset=view.space.target_frame.x*22.0
		var flank:=await render_at(528,id+"-right" if i in SUBJECTS else "")
		var side:float=flank.compute_image_metrics(reference,false).mean
		verify(side>1.25,id+" transverse parallax")
		view.route_offset=Vector3.ZERO
		records[id]={"512":change,"strafe":side}
		if i in SUBJECTS:
			var before:=await render_at(895.97)
			var after:=await render_at(896.03)
			verify(before.compute_image_metrics(after,false).mean<change*.3,id+" continuous at 896")
	FileAccess.open(out.path_join("depth.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"records":records},"\t"))
	print("PARALLAX ",checks," failures=",failures)
	quit(0 if failures.is_empty() else 1)

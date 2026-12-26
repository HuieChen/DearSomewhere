extends SceneTree
## Compare uncommanded movement using the same timed input in a native window.
## No cutscene, simulated camera transforms or edited user save required.
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
var view:Control
var out:=OS.get_environment("TELESCOPE_QA")
var report:Dictionary={}
var failures:Array[String]=[]

func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	call_deferred("run")

func key(code:Key,down:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	root.push_input(event)

func mouse(code:MouseButton,down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.position=Vector2(670,380)
	event.global_position=event.position
	event.button_index=code
	event.pressed=down
	root.push_input(event)

func shot(label:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:Image=root.get_texture().get_image()
	frame.save_jpg(out.path_join(label+".jpg"),.95)

# Read two neighbouring renders around each landmark. The mean absolute
# RGB difference in sampled display codes is a comparison, not a comfort score.
const MARKS=[24,87,112,140,155,166,190,204,235,285,355,384,405]
func sample_sky()->PackedByteArray:
	await process_frame
	await RenderingServer.frame_post_draw
	var image:Image=view.render.get_texture().get_image()
	image.resize(160,90,Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RGB8)
	return image.get_data()

func frame_change(a:PackedByteArray,b:PackedByteArray)->float:
	var change:=0
	for k in a.size():
		change+=absi(a[k]-b[k])
	return float(change)/a.size()

func run()->void:
	root.unfocusable=true
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(out)
	view=Viewer.new()
	view.save_state=func(_d:Dictionary):return true
	root.add_child(view)
	view.size=Vector2(1600,900)
	view.set_process(false)
	var updated:=view.has_method("toggle_mount")
	for i in [0,1,2,4]:
		view.select_target(i)
		view.reset_view()
		var name:String=view.entries[i].id
		var aim:Basis=view.space.camera.basis
		var angle:=0.0
		var cap:=0.0
		var near_speed:=0.0
		var at_subject:=0.0
		var fov:float=view.space.camera.fov
		var last_frame:=PackedByteArray()
		var differences:Dictionary={}
		var mark:=0
		key(KEY_W,true)
		var step:=0
		while view.station<419 and step<2400:
			var start:float=view.station
			view._glide(1.0/60)
			view._flight_light(1.0/60)
			if start<74 and view.station>=74:
				if view.streak_age<=0:failures.append(name+" no first crossing")
				if i==0:
					if view.travel_hint.modulate.a>.12:failures.append(name+" no space for the sky")
					await shot(name+"-passing")
			if start<250 and view.station>=250:
				if view.streak_age<=0:failures.append(name+" no return pair")
				if i==0:await shot(name+"-out")
			step+=1
			angle=maxf(angle,rad_to_deg(aim.z.angle_to(view.space.camera.basis.z)))
			cap=maxf(cap,view.station_velocity)
			if start<150 and view.station>=150:
				near_speed=view.station_velocity
				at_subject=step/60.0
			if not last_frame.is_empty():
				var next_frame:=await sample_sky()
				differences[str(MARKS[mark])]=frame_change(last_frame,next_frame)
				last_frame=PackedByteArray()
				mark+=1
			elif mark<MARKS.size() and view.station+view.station_velocity/60.0>=MARKS[mark]:
				last_frame=await sample_sky()
			if updated:
				if view.space.camera.fov!=fov or not view.space.camera.basis.is_equal_approx(aim):
					failures.append(name+" involuntary rotation or zoom")
					break
				if start<190 and view.station>=190:await shot(name+"-inside")
				if i==0:
					for z in [24,87,112,140,166,235,285,355,405]:
						if start<z and view.station>=z:await shot(name+"-"+str(z))
		key(KEY_W,false)
		var end:float=view.station
		for j in 60:
			view._glide(1.0/60)
			view._flight_light(1.0/60)
		if view.streak_age>=0.0 or view.travel_hint.modulate.a<.99:failures.append(name+" controls did not return")
		var coast:float=view.station-end
		if mark!=MARKS.size():failures.append(name+" incomplete sampled route")
		if updated and float(differences.get("384",100.0))>4.0:failures.append(name+" sky discontinuity at origin wrap")
		report[name]={"frame_difference":differences,"max_deg":angle,"top_speed":cap,"at_150_s":at_subject,"near_speed":near_speed,"coast":coast}
		if updated and (step>=2400 or cap<33 or cap>34.05 or near_speed<14.8 or near_speed>15.2 or coast>1.6 or coast<0 or view.gliding):
			failures.append(name+" speed profile or coast")
	# Move the same distance through three lenses. Compare the projected
	# position of a point near the centre with the actual pointer distance.
	report.drag_degrees={}
	view.select_target(0)
	for lens:float in [26.0,49.0,85.0]:
		view.reset_view()
		view.distance=lens
		view._camera()
		var initial:float=view.yaw
		view.pan(Vector2(100,0))
		var angle:=angle_difference(view.yaw,initial)
		report.drag_degrees[str(int(lens))]=rad_to_deg(angle)
		var displacement:=tan(angle)*450.0/tan(deg_to_rad(lens)*.5)
		if updated and absf(displacement-100.0)>2.0:failures.append("pan projection at "+str(lens))
		view.pan(Vector2(-100,0))
		if absf(angle_difference(view.yaw,initial))>.0001:failures.append("return to aim")
	view.select_target(4)
	if updated:
		view.reset_view()
		for j in 45:mouse(MOUSE_BUTTON_WHEEL_UP,true);mouse(MOUSE_BUTTON_WHEEL_UP,false)
		for j in 60:view._glide(1.0/60)
		report.wheel_burst=view.station
		if view.station<5.95 or view.station>6.01 or view.gliding:failures.append("wheel backlog")
		key(KEY_W,true)
		for j in 180:view._glide(1.0/60)
		var before:float=view.station
		view._glide(.25)
		report.late_step=view.station-before
		if view.station-before>1.17:failures.append("late frame catch-up")
		view.toggle_mount()
		key(KEY_W,false)
		var locked:Transform3D=view.space.camera.transform
		var wind:float=view.flow_seconds
		view.set_process(true)
		mouse(MOUSE_BUTTON_LEFT,true)
		key(KEY_S,true)
		await create_timer(.68).timeout
		key(KEY_S,false)
		mouse(MOUSE_BUTTON_LEFT,false)
		var previous_lens:float=view.distance
		mouse(MOUSE_BUTTON_WHEEL_DOWN,true)
		mouse(MOUSE_BUTTON_WHEEL_DOWN,false)
		await create_timer(.22).timeout
		if view.space.camera.transform!=locked or view.flow_seconds!=wind or view.gliding:
			failures.append("anchored view moved")
		if view.distance<=previous_lens:failures.append("fixed mount wheel did not widen field")
		await shot("held-zh")
		view.refresh_language("en")
		await shot("held-en")
		view.pan(Vector2(52,-13))
		if view.space.camera.basis==locked.basis or view.space.camera.position!=locked.origin:failures.append("anchored pan")
		view.toggle_mount()
		view.set_process(false)
		view.reset_view()
		var point:=Vector3(-8,4,12)
		view.state.orbits[view.entries[4].id]={"station":172,"travel":[point.x,point.y,point.z],"route_offset":[0,0,0]}
		view._load_target()
		if view.travel.distance_to(point)>.001:failures.append("legacy station")
		view.dirty=true
		view.persist()
		view._load_target()
		if view.travel.distance_to(point)>.001:failures.append("station migrated twice")
	report.failures=failures
	FileAccess.open(out.path_join("comfort.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("COMFORT ",JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)

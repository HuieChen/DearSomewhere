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
		key(KEY_W,true)
		var step:=0
		while view.station<419 and step<2400:
			var start:float=view.station
			view._glide(1.0/60)
			step+=1
			angle=maxf(angle,rad_to_deg(aim.z.angle_to(view.space.camera.basis.z)))
			cap=maxf(cap,view.station_velocity)
			if start<150 and view.station>=150:
				near_speed=view.station_velocity
				at_subject=step/60.0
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
		for j in 60:view._glide(1.0/60)
		var coast:float=view.station-end
		report[name]={"max_deg":angle,"top_speed":cap,"at_150_s":at_subject,"near_speed":near_speed,"coast":coast}
		if updated and (step>=2400 or cap>21.05 or near_speed<8 or near_speed>9 or coast>1.6 or coast<0 or view.gliding):
			failures.append(name+" speed profile or coast")
	if updated:
		view.reset_view()
		for j in 45:mouse(MOUSE_BUTTON_WHEEL_UP,true);mouse(MOUSE_BUTTON_WHEEL_UP,false)
		for j in 60:view._glide(1.0/60)
		report.wheel_burst=view.station
		if view.station>3.01 or view.gliding:failures.append("wheel backlog")
		key(KEY_W,true)
		for j in 180:view._glide(1.0/60)
		var before:float=view.station
		view._glide(.25)
		report.late_step=view.station-before
		if view.station-before>1.06:failures.append("late frame catch-up")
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
		mouse(MOUSE_BUTTON_WHEEL_DOWN,true)
		mouse(MOUSE_BUTTON_WHEEL_DOWN,false)
		await create_timer(.22).timeout
		if view.space.camera.transform!=locked or view.flow_seconds!=wind or view.gliding:
			failures.append("anchored view moved")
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

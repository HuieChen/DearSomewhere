extends SceneTree
## Wall-clock frames on a native renderer. Run without --fixed-fps or
## --headless. Read back images only after all four timed paths.
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
var view:Control
var out:=OS.get_environment("TELESCOPE_QA")
var report:Dictionary={}
var failures:Array[String]=[]

func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	call_deferred("run")

func aim(z:float,speed:float,heading:float=0.0)->void:
	view.station=z
	view.station_goal=z
	view.station_velocity=speed
	view.yaw=heading
	view.flow_seconds=z/52.0
	view.space.flow(view.flow_seconds)
	view._camera()

func preview_speed(z:float)->float:
	if z==0.0:return 0.0
	return Viewer.CLOSE_SPEED if z>=135.0 and z<165.0 else Viewer.CRUISE_SPEED

# Sample the current flight profile. The same station keeps the same dust phase across versions.
func measure(label:String,z:float,speed:float)->void:
	var elapsed:Array[float]=[]
	var start:=Time.get_ticks_usec()
	for i in range(-12,120):
		await process_frame
		aim(z+i*speed/60.0,speed,.6*sin(i*.032) if speed==0.0 else 0.0)
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>=0:elapsed.append((now-start)/1000.0)
		start=now
	elapsed.sort()
	report[label]={"p50":elapsed[59],"p95":elapsed[113],"max":elapsed.back(),"mean":elapsed.reduce(func(a,b):return a+b)/elapsed.size()}

func run()->void:
	DirAccess.make_dir_recursive_absolute(out)
	root.unfocusable=true
	root.size=Vector2i(1920,1080)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	await process_frame
	var start:=Time.get_ticks_usec()
	view=Viewer.new()
	view.save_state=func(_d:Dictionary):return true
	root.add_child(view)
	view.size=Vector2(1600,900)
	view.set_process(false)
	await RenderingServer.frame_post_draw
	report.open_ms=(Time.get_ticks_usec()-start)/1000.0
	report.preview=str(view.render.size)
	report.window=str(root.size)
	report.gpu=RenderingServer.get_video_adapter_name()
	await measure("turn",0,0)
	await measure("approach",12,Viewer.CRUISE_SPEED)
	await measure("interior",164,Viewer.CLOSE_SPEED)
	await measure("cruise",390,Viewer.CRUISE_SPEED)
	for z in [0,56,145,195,284,405,478,535]:
		await process_frame
		aim(z,preview_speed(z))
		await RenderingServer.frame_post_draw
		var image:Image=view.render.get_texture().get_image()
		image.resize(1152,648,Image.INTERPOLATE_BILINEAR)
		image.save_jpg(out.path_join("flight-%d.jpg"%z),.95)
	view.reset_view()
	view.toggle_selector()
	await process_frame
	await RenderingServer.frame_post_draw
	var choice:Button=view.selector.find_child("ChooseNebula_casa",true,false)
	choice.mouse_entered.emit()
	await create_timer(.45).timeout
	start=Time.get_ticks_usec()
	choice.pressed.emit()
	await RenderingServer.frame_post_draw
	report.selection_ms=(Time.get_ticks_usec()-start)/1000.0
	await create_timer(.68).timeout
	if view.selected!=4:failures.append("chart selection")
	for z in [0,112,197,292]:
		await process_frame
		aim(z,preview_speed(z),view.space.heading(4).x)
		await RenderingServer.frame_post_draw
		var image:Image=view.render.get_texture().get_image()
		image.resize(1152,648,Image.INTERPOLATE_BILINEAR)
		image.save_jpg(out.path_join("casa-%d.jpg"%z),.95)
	view.reset_view()
	var stations:Array[float]=[]
	for fps in [30,60,120]:
		view.reset_view()
		view.forward_held=true
		for i in fps*4:view._glide(1.0/fps)
		stations.append(view.station)
		view.forward_held=false
		for i in fps:view._glide(1.0/fps)
		if view.gliding or view.station-stations.back()>3.2:failures.append("brake "+str(fps))
	var frame:Image=await view.capture_image()
	if frame.get_size()!=Vector2i(3840,2160):failures.append("4K exposure")
	await process_frame
	await RenderingServer.frame_post_draw
	if str(view.render.size)!=report.preview:failures.append("restore viewport")
	if view.space.has_method("expose_motion"):
		if stations.min()<104 or stations.max()>105 or stations.max()-stations.min()>.02:failures.append("gentle cruise distance")
		view.reset_view()
		var press:=InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT
		press.position=Vector2(540,320)
		press.pressed=true
		var drag:=InputEventMouseMotion.new()
		drag.relative=Vector2(46,7)
		drag.position=press.position+drag.relative
		drag.button_mask=MOUSE_BUTTON_MASK_LEFT
		var release:=press.duplicate() as InputEventMouseButton
		release.pressed=false
		var start_angle:float=view.yaw
		root.push_input(press)
		root.push_input(drag)
		for i in 60:view._glide(1.0/60)
		if view.station!=0.0 or view.yaw==start_angle:failures.append("look without drive")
		root.push_input(release)
		root.push_input(press)
		for i in 150:view._glide(1.0/60)
		root.push_input(drag)
		for i in 25:view._glide(1.0/60)
		if view.station_velocity<32.0 or view.station_velocity>34.1:failures.append("steer during cruise")
		root.push_input(release)
		for i in 60:view._glide(1.0/60)
		var path:Vector3=view.space.starfield.material_override.get_shader_parameter("exposure_path")
		if path!=Vector3.ZERO or view.gliding:failures.append("trail at rest")
		view.reset_view()
		var cancel:=InputEventMouseButton.new()
		cancel.position=Vector2(540,320)
		cancel.button_index=MOUSE_BUTTON_RIGHT
		cancel.pressed=true
		root.push_input(press)
		# Reach the same 30-unit brake marker after the gentler launch.
		for i in 162:view._glide(1.0/60)
		root.push_input(cancel)
		root.push_input(release)
		var stopped:float=view.station
		for i in 60:view._glide(1.0/60)
		report.hard_stop=[stopped,view.station]
		if stopped<30 or view.station!=stopped:failures.append("right-click brake")
		view.reset_view()
		for action in [view.hide_interface,view.toggle_selector,view.toggle_explanation]:
			action.call()
			root.push_input(cancel)
			var up:=cancel.duplicate() as InputEventMouseButton
			up.pressed=false
			root.push_input(up)
			if view.ui_hidden or is_instance_valid(view.selector) or is_instance_valid(view.explanation):
				failures.append("mouse recovery "+str(action))
		root.size=Vector2i(960,540)
		view.set_process(true)
		for language in ["zh","en"]:
			view.refresh_language(language)
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("controls-"+language+".jpg"),.95)
			view.toggle_explanation()
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("note-"+language+".jpg"),.95)
			var note:=view.find_child("NebulaProvenance",true,false) as RichTextLabel
			if not str(view.entries[4].credit) in note.text:failures.append("missing credit "+language)
			view.request_close()
			if is_instance_valid(view.explanation):failures.append("close note")
		if view.render.size!=Vector2i(1152,648):failures.append("small preview")
	report.stations=stations
	report.failures=failures
	FileAccess.open(out.path_join("flight.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("FLIGHT ",JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
var view:Control
var checks:=0
var failures:Array=[]
var out:=OS.get_environment("TELESCOPE_QA")
func _initialize()->void:call_deferred("run")
func verify(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);print("FAIL ",label)
func wheel(up:bool)->void:
	var event:=InputEventMouseButton.new()
	event.position=Vector2(640,350);event.global_position=event.position
	event.button_index=MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	event.pressed=true;root.push_input(event)
	event=event.duplicate();event.pressed=false;root.push_input(event)
func settle()->void:
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
func run()->void:
	root.unfocusable=true;root.size=Vector2i(1600,900);root.position=Vector2i(-15000,-15000)
	root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(out)
	view=Viewer.new();view.save_state=func(_d:Dictionary):return true
	root.add_child(view);view.size=Vector2(1600,900);await settle()
	for _i in 25:wheel(false)
	await settle()
	var wide:float=view.space.camera.fov
	verify(is_equal_approx(wide,85),"wheel reaches wide optical limit")
	wheel(true);await settle()
	verify(view.space.camera.fov<wide,"first inward wheel immediately changes view after wide limit")
	for _i in 25:wheel(true)
	await settle()
	var tight:float=view.space.camera.fov
	verify(is_equal_approx(tight,26),"wheel reaches close optical limit")
	wheel(false);await settle()
	verify(view.space.camera.fov>tight,"first outward wheel immediately changes view after close limit")
	for old_zoom in [24.0,100.0]:
		view.state.orbits[view.entries[view.selected].id]={"distance":old_zoom}
		view._load_target();await settle()
		verify(is_equal_approx(view.distance,view.space.camera.fov),"old saved zoom matches optical range "+str(old_zoom))
		var old_fov:float=view.space.camera.fov
		wheel(old_zoom>85);await settle()
		verify(not is_equal_approx(view.space.camera.fov,old_fov),"first wheel after old-save restore responds "+str(old_zoom))
	view.reset_view();await settle()
	var before:Image=await view.capture_image();await settle()
	verify(before.get_size()==Vector2i(3840,2160),"initial native 4K capture")
	await create_timer(.3).timeout
	verify(before.get_data()==view.render.get_texture().get_image().get_data(),"stationary pixels retained unchanged")
	# Probe the actual retained pixels, since UPDATE_ONCE's server-side reset is
	# not reflected by SubViewport's stored property on every renderer.
	view.space.camera.fov=35;await settle()
	verify(before.get_data()==view.render.get_texture().get_image().get_data(),"idle scene waits for an explicit refresh")
	view.pan(Vector2(240,40));await settle()
	var moved:Image=view.render.get_texture().get_image()
	verify(before.get_data()!=moved.get_data(),"pan refreshes displayed sky without requiring shutter")
	view.pan(Vector2(150,-20))
	var shutter:Image=await view.capture_image()
	verify(shutter.get_size()==Vector2i(3840,2160),"immediate shutter retains native 4K")
	verify(shutter.get_data()!=moved.get_data(),"immediate shutter captures latest angle")
	view.select_target(5);await settle()
	verify(shutter.get_data()!=view.render.get_texture().get_image().get_data(),"target selection displays new image without shutter")
	view.render.size=Vector2i(320,180);await settle()
	var resized:Image=await view.capture_image()
	verify(resized.get_size()==Vector2i(3840,2160),"resize recovers native 4K")
	verify(resized.get_pixel(1920,1080).get_luminance()>.01,"resize redraw does not leave blank frame")
	view.hide_interface();await create_timer(4).timeout
	view.pan(Vector2(150,0));await settle()
	verify(resized.get_data()!=view.render.get_texture().get_image().get_data(),"hidden interface still refreshes drag")
	view.restore_interface();view.toggle_explanation();await settle()
	verify(is_instance_valid(view.explanation) and view.explanation.visible,"notes remain live over retained sky")
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("TELESCOPE_RENDER ",checks," failures=",failures);quit(0 if failures.is_empty() else 1)

extends SceneTree
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
var view:Control
var checks:=0
var failures:Array=[]
var out:=OS.get_environment("TELESCOPE_QA")
func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	call_deferred("run")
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
func signature(picture:Image)->PackedByteArray:
	picture.resize(480,270,Image.INTERPOLATE_BILINEAR)
	return picture.get_data()

func travel_key(code:Key,down:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code;event.keycode=code;event.pressed=down
	root.push_input(event)

func check_depth()->void:
	view.reset_view();await settle()
	var home:Vector3=view.space.camera.position
	var direction:Vector3=-view.space.camera.basis.z
	var fov:float=view.space.camera.fov
	var initial:Image=view.render.get_texture().get_image()
	initial.resize(768,432,Image.INTERPOLATE_BILINEAR)
	initial.save_jpg(out.path_join("approach-0.jpg"),.9)
	view.refresh_language("en");verify("W / S" in view.travel_hint.text,"English travel keys are visible")
	view.refresh_language("zh");verify("长按前行" in view.travel_hint.text,"Chinese travel keys are visible")
	await settle();root.get_texture().get_image().save_jpg(out.path_join("controls-zh.jpg"),.9)
	travel_key(KEY_W,true)
	for i in range(1,9):
		await create_timer(.18).timeout;await settle()
		var frame:Image=view.render.get_texture().get_image()
		frame.resize(768,432,Image.INTERPOLATE_BILINEAR)
		frame.save_jpg(out.path_join("approach-%d.jpg"%i),.9)
		if i==8:verify(frame.get_data()!=initial.get_data(),"forward travel changes rendered nebula")
	travel_key(KEY_W,false)
	var near_position:Vector3=view.space.camera.position
	var displacement:=near_position-home
	verify(displacement.dot(direction)>15.0 and displacement.normalized().dot(direction)>.94 and absf(displacement.x)>1.0,"W progresses around the first bend")
	verify(is_equal_approx(view.space.camera.fov,fov),"depth travel retains lens field of view")
	await create_timer(.10).timeout
	var coast:float=view.space.camera.position.distance_to(near_position)
	verify(coast>0 and coast<3.2,"release glides a short distance: "+str(coast))
	await create_timer(1.1).timeout
	near_position=view.space.camera.position
	await create_timer(.16).timeout
	verify(view.space.camera.position.is_equal_approx(near_position) and not view.gliding,"released lens settles and stays still")
	var offset:Vector3=view.travel
	var meta:Dictionary=view.photo_metadata()
	verify(meta.travel==[offset.x,offset.y,offset.z] and is_equal_approx(meta.distance,fov),"photo records translation separately from optics")
	view.select_target(1);verify(view.travel==Vector3.ZERO,"unvisited target starts at its original station")
	view.select_target(0);verify(view.travel.is_equal_approx(offset),"return restores this nebula's position")
	view.pan(Vector2(-420,90))
	var waypoint:float=view.station
	travel_key(KEY_S,true);await create_timer(.45).timeout;travel_key(KEY_S,false)
	verify(view.station<waypoint and view.travel.is_equal_approx(view.space.route_position(view.station)),"looking sideways still reverses along the same route")
	travel_key(KEY_W,true);view.toggle_explanation()
	offset=view.travel;await create_timer(.22).timeout;travel_key(KEY_W,true);travel_key(KEY_W,false)
	verify(view.travel==offset and not view.forward_held,"reading stops travel and ignores held keys")
	view.request_close();view.hide_interface()
	travel_key(KEY_W,true);travel_key(KEY_W,false)
	verify(view.travel==offset,"a tap never teleports the lens on the key event")
	await create_timer(.15).timeout
	verify(view.travel!=offset and not view.travel_hint.is_visible_in_tree(),"brief tap moves with the interface hidden")
	view.restore_interface();travel_key(KEY_S,true)
	view.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);offset=view.travel
	await create_timer(.20).timeout
	verify(not view.back_held and view.travel==offset,"focus loss releases the travel control")
	view.state.orbits[str(view.entries[0].id)]={"distance":45}
	view._load_target();verify(view.travel==Vector3.ZERO and view.distance==45,"old observation keeps its aim and lens at the original station")
	view.set_process(false)
	travel_key(KEY_W,true)
	for i in 120:view._glide(1.0/60)
	var cruising:float=absf(view.station_velocity)
	for i in 275:view._glide(1.0/60)
	verify(cruising>30 and cruising<34.1 and view.station>148 and view.station<160,"cruise reaches the enlarged survey without a hard stop")
	verify(view.station_velocity>14.8 and view.station_velocity<15.2,"eases through the enlarged subject")
	for i in 1800:view._glide(1.0/60)
	verify(view.station>630 and view.station_velocity>14,"passes a full floating-origin interval")
	var deep:float=view.station
	view._stop_travel();view._load_target()
	verify(is_equal_approx(view.station,deep),"deep observation restores after reopening")
	var deep_frame:Image=await view.capture_image()
	deep_frame.resize(640,360,Image.INTERPOLATE_BILINEAR)
	deep_frame.save_jpg(out.path_join("deep.jpg"),.94)
	var seam:Array[Image]=[]
	for z:float in [383.96,384.04,410.0]:
		view.station=z;view.station_goal=z;view._camera()
		var image:Image=await view.capture_image()
		image.resize(320,180,Image.INTERPOLATE_BILINEAR)
		seam.append(image)
	var crossing:float=seam[0].compute_image_metrics(seam[1],false).mean
	var onward:float=seam[1].compute_image_metrics(seam[2],false).mean
	verify(crossing<onward*.25 and onward>.003,"origin shift is visually continuous and travel beyond it changes the clouds")
	view.station=deep;view.station_goal=deep;view._camera()
	travel_key(KEY_W,false)
	for i in 60:view._glide(1.0/60)
	var edge:float=view.station
	travel_key(KEY_S,true);travel_key(KEY_S,false)
	for i in 20:view._glide(1.0/60)
	verify(view.station<edge-.2,"first back tap leaves the near limit")
	view.reset_view()
	travel_key(KEY_W,true)
	for i in 45:view._glide(1.0/60)
	travel_key(KEY_W,false);travel_key(KEY_S,true)
	view._glide(1.0/60)
	verify(view.station_velocity>0,"changing direction first sheds forward speed")
	for i in 12:view._glide(1.0/60)
	verify(view.station_velocity<0,"reversal then builds backward speed")
	view.reset_view();verify(view.travel==Vector3.ZERO,"reset returns to original station")
	var samples:Array[Vector3]=[]
	for fps in [30,60,120]:
		view.reset_view();travel_key(KEY_W,true)
		for i in fps:view._glide(1.0/fps)
		travel_key(KEY_W,false)
		for i in fps:view._glide(1.0/fps)
		samples.append(view.travel)
	verify(samples[0].distance_to(samples[2])<.02,"same one-second hold at 30 and 120 fps reaches the same point")
	view.reset_view();view.set_process(true)

func check_science_structure()->void:
	for i in 3:
		view.select_target(i)
		view.station=85.0
		view.station_goal=view.station
		view._camera()
		var shape:Node3D=view.space.structure
		verify(view.space.components[0].visible and view.space.dust_ink.get_shader_parameter("measured_gain")==0.0,"survey stays clear before the depth transition")
		view.station=195.0
		view.station_goal=view.station
		view._camera()
		verify(not view.space.components[0].visible,"enter a connected target-specific structure")
		if i==1:
			verify(shape!=null and shape.visible and shape.get_child_count()==1,"one continuous cliff relief")
		else:
			verify(view.space.scientific_density is Texture3D and view.space.dust_ink.get_shader_parameter("measured_gain")>0.95,"published structure rendered as connected dust volume")
		verify(not str(view.photo_metadata().get("structure_source","")).is_empty(),"photograph records the science source")
		var frame:Image=await view.capture_image()
		frame.resize(960,540,Image.INTERPOLATE_BILINEAR)
		frame.save_jpg(out.path_join("structure-"+str(i)+".jpg"),.95)
	view.select_target(0)
	view.reset_view()
	await settle()

func run()->void:
	root.unfocusable=true;root.size=Vector2i(1600,900);root.position=Vector2i(-15000,-15000)
	if "--visible-depth-review" in OS.get_cmdline_user_args():
		root.title="Dear Somewhere · 星云纵深";root.unfocusable=false;root.position=Vector2i(60,60)
	root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(out)
	view=Viewer.new();view.save_state=func(_d:Dictionary):return true
	root.add_child(view);view.size=Vector2(1600,900);await settle()
	await check_depth()
	await check_science_structure()
	view.set_process(false)
	var lens:float=view.distance
	wheel(true)
	verify(view.station==0 and view.station_goal>0,"wheel retargets without an immediate jump")
	for i in 90:view._glide(1.0/60)
	var first_station:float=view.station
	wheel(false)
	for i in 90:view._glide(1.0/60)
	verify(first_station>1 and view.station<first_station-1 and view.distance==lens,"wheel travels both ways at a fixed lens")
	for old_zoom in [24.0,100.0]:
		view.state.orbits[view.entries[view.selected].id]={"distance":old_zoom,"travel":[4.0,2.0,-28.0]}
		view._load_target();await settle()
		verify(view.travel.is_equal_approx(Vector3(4,2,-28)),"legacy off-route station preserved exactly")
		verify(is_equal_approx(view.distance,view.space.camera.fov),"old saved optical range preserved")
		wheel(true)
		for i in 90:view._glide(1.0/60)
		verify(view.travel.distance_to(Vector3(4,2,-28))>2.0,"old view can enter the passage")
	view.reset_view()
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true
	view._sky_input(press)
	for i in 15:view._glide(1.0/60)
	verify(view.station==0,"short click leaves the view still")
	for i in 40:view._glide(1.0/60)
	verify(view.station>1,"holding the sky starts a smooth advance")
	press.pressed=false;view._sky_input(press)
	view.set_process(true)
	view.reset_view();await settle()
	var before:Image=await view.capture_image();await settle()
	verify(before.get_size()==Vector2i(3840,2160),"initial native 4K capture")
	var before_pixels:=signature(before)
	await create_timer(.3).timeout
	verify(before_pixels!=signature(view.render.get_texture().get_image()),"gas flows with a stationary lens")
	verify(view.station==0,"ambient motion leaves the photographer in place")
	view.pan(Vector2(240,40));await settle()
	var moved:Image=view.render.get_texture().get_image()
	var moved_pixels:=signature(moved)
	verify(before_pixels!=moved_pixels,"pan refreshes displayed sky without requiring shutter")
	view.pan(Vector2(150,-20))
	var shutter:Image=await view.capture_image()
	verify(shutter.get_size()==Vector2i(3840,2160),"immediate shutter retains native 4K")
	var shutter_pixels:=signature(shutter)
	verify(shutter_pixels!=moved_pixels,"immediate shutter captures latest angle")
	view.select_target(5);await settle()
	verify(shutter_pixels!=signature(view.render.get_texture().get_image()),"target selection displays new image without shutter")
	view.render.size=Vector2i(320,180);await settle()
	var resized:Image=await view.capture_image()
	verify(resized.get_size()==Vector2i(3840,2160),"resize recovers native 4K")
	verify(resized.get_pixel(1920,1080).get_luminance()>.01,"resize redraw does not leave blank frame")
	var resized_pixels:=signature(resized)
	var starting_position:Vector3=view.travel
	var starting_fov:float=view.space.camera.fov
	# Native input on this desktop has supplied a valid logical key together
	# with a mismatched physical Pause code. Exercise the same event fields.
	var forward:=InputEventKey.new();forward.keycode=KEY_W;forward.physical_keycode=KEY_PAUSE;forward.pressed=true
	root.push_input(forward);await create_timer(.2).timeout
	forward=forward.duplicate();forward.pressed=false;root.push_input(forward);await settle()
	verify(view.travel.distance_to(starting_position)>.1,"logical W moves despite mismatched physical code")
	verify(resized_pixels!=signature(view.render.get_texture().get_image()),"forward travel redraws retained sky without shutter")
	verify(is_equal_approx(view.space.camera.fov,starting_fov),"forward travel preserves optical zoom")
	await create_timer(1.1).timeout
	var released_position:Vector3=view.travel;await create_timer(.2).timeout
	verify(view.travel.is_equal_approx(released_position),"logical key release settles at rest")
	var backward:=InputEventKey.new();backward.keycode=KEY_S;backward.physical_keycode=KEY_PAUSE;backward.pressed=true
	root.push_input(backward);backward=backward.duplicate();backward.pressed=false;root.push_input(backward);await create_timer(.15).timeout
	verify(view.travel.distance_to(starting_position)<released_position.distance_to(starting_position),"logical S retraces the view direction")
	view.hide_interface();await create_timer(4).timeout
	view.pan(Vector2(150,0));await settle()
	verify(resized_pixels!=signature(view.render.get_texture().get_image()),"hidden interface still refreshes drag")
	view.restore_interface();view.toggle_explanation();await settle()
	verify(is_instance_valid(view.explanation) and view.explanation.visible,"notes remain live over retained sky")
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("TELESCOPE_RENDER ",checks," failures=",failures);quit(0 if failures.is_empty() else 1)

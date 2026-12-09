extends SceneTree
## Regression for transparent-next-pose pigment leaking into an opaque contour.
const Walker=preload("res://scripts/rebuild/final_walker.gd")
var out:="user://qa/walk-transition-alpha"
var checks:=0
var failures:Array[String]=[]
var worst_delta:=0.0
func _initialize():
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures.append(message);push_error(message)
func capture()->Image:
	await process_frame;await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func swatch(start:int, pigment:Color, coverage:float=1.0)->ImageTexture:
	var pixels:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	pixels.fill(Color.TRANSPARENT)
	pixels.fill_rect(Rect2i(start,4,60-start,56),Color(pigment.r*coverage,pigment.g*coverage,pigment.b*coverage,coverage))
	return ImageTexture.create_from_image(pixels)
func run():
	root.unfocusable=true;root.size=Vector2i(256,256);root.content_scale_size=root.size
	DirAccess.make_dir_recursive_absolute(out)
	var bg:=ColorRect.new();bg.size=Vector2(256,256);root.add_child(bg)
	var item:=Walker.new()
	root.add_child(item)
	item.configure(null,Rect2(0,0,256,256),Vector2(128,256))
	item.set_process(false)
	item.actor_height=256
	item._turn_position=0.0
	item._was_in_motion=true
	item._head_offsets.fill(Vector2.ZERO)
	var first_key:String=item._walk_keys[0]
	var next_key:String=item._walk_keys[1]
	for key:String in [first_key,next_key]:
		item._frame_geometry[key]={"reference_height_px":64,"foot_anchor_px":[32,64]}
	item._poses[first_key]=swatch(4,Color(.8,.7,.5))
	var duration:float=item._frame_ends[0]
	for tint:Color in [Color.WHITE,Color(.62,.66,.82)]:
		item.modulate=tint
		for background:Color in [Color("f7f0df"),Color("84c8e3")]:
			bg.color=background
			item._walk_time=0.0;item.queue_redraw()
			var reference:Image=await capture()
			for coverage:float in [1.0,.2]:
				item._poses[next_key]=swatch(20,Color(.3,.55,.7),coverage)
				for fraction:float in [.25,.5,.95]:
					item._walk_time=duration*fraction;item.queue_redraw()
					var frame:Image=await capture()
					var error:=0.0
					for y in range(20,128,4):
						for x in range(20,192,4):
								var a:=reference.get_pixel(x,y);var b:=frame.get_pixel(x,y)
								error=maxf(error,maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))))
					worst_delta=maxf(worst_delta,error)
					check(error<.012,"Current pigment and contour hold until the next source pose: "+str([tint,background,coverage,fraction,error]))
					if tint==Color.WHITE and background==Color("f7f0df") and coverage==1.0 and fraction==.95:frame.save_png(out+"/transparent-next.png")
	item.modulate=Color.WHITE
	item._poses[next_key]=swatch(20,Color(.3,.55,.7))
	item._walk_time=0.0;item.queue_redraw()
	var first:Image=await capture()
	item._walk_time=duration;item.queue_redraw()
	var second:Image=await capture()
	check(absf(first.get_pixel(128,40).r-second.get_pixel(128,40).r)>.1,"Next painting appears at its own frame boundary")
	check(second.get_pixel(32,40)==second.get_pixel(0,0),"Next painting exposes the background along its own silhouette")
	item.queue_free();bg.queue_free();await process_frame
	# Inspect the actual movie's twelve intermediate poses on a light and dark scene.
	root.size=Vector2i(1200,1200);root.content_scale_size=root.size
	bg=ColorRect.new();bg.size=Vector2(1200,1200);root.add_child(bg)
	var actors:Array[Control]=[]
	for i in range(12):
		var w:=Walker.new();root.add_child(w)
		w.configure(null,Rect2(0,0,1200,1200),Vector2(150+(i%4)*300,390+(i/4)*400))
		w.set_process(false);w.actor_height=340;w._turn_position=0.0
		w._walk_time=(float(i)+.75)/6.0;w._was_in_motion=true;actors.append(w)
	for facing:float in [-1.0,1.0]:
		for colour:Color in [Color("f7f0df"),Color("34556b")]:
			bg.color=colour
			for w:Control in actors:w._facing=facing;w.queue_redraw()
			var frame:Image=await capture()
			frame.save_png(out+"/real_mid_"+str(int(facing))+"_"+colour.to_html(false)+".png")
	FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"worst_transparent_contour_delta":worst_delta,"method":"Actual production shader on GPU; known premultiplied swatches and original twelve walk poses between frames; no gait/source edits"},"  "))
	print("WALK_TRANSITION_ALPHA ",checks," checks / ",failures.size()," failures; worst=",worst_delta)
	quit(0 if failures.is_empty() else 1)

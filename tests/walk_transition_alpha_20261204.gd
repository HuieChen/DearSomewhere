extends SceneTree
## Regression for transparent-next-pose pigment leaking into an opaque contour.
const Walker=preload("res://scripts/rebuild/final_walker.gd")
const WalkShader=preload("res://scripts/rebuild/courier_walk.gdshader")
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
func swatch(start:int,coverage:float=1.0)->ImageTexture:
	var pixels:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	pixels.fill(Color.TRANSPARENT)
	pixels.fill_rect(Rect2i(start,4,60-start,56),Color(.8*coverage,.7*coverage,.5*coverage,coverage))
	return ImageTexture.create_from_image(pixels)
func run():
	root.unfocusable=true;root.size=Vector2i(256,256);root.content_scale_size=root.size
	DirAccess.make_dir_recursive_absolute(out)
	var bg:=ColorRect.new();bg.size=Vector2(256,256);root.add_child(bg)
	var item:=TextureRect.new();item.texture=swatch(4);item.size=Vector2(256,256)
	item.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;root.add_child(item)
	var surface:=ShaderMaterial.new();surface.shader=WalkShader;item.material=surface
	for tint:Color in [Color.WHITE,Color(.62,.66,.82)]:
		item.modulate=tint
		for background:Color in [Color("f7f0df"),Color("84c8e3")]:
			bg.color=background;surface.set_shader_parameter("pose_blend",0.0)
			surface.set_shader_parameter("next_frame",item.texture)
			var reference:Image=await capture()
			for coverage:float in [1.0,.2]:
				surface.set_shader_parameter("next_frame",swatch(20,coverage))
				for blend:float in [.25,.5,.95]:
					surface.set_shader_parameter("pose_blend",blend)
					var frame:Image=await capture()
					var error:=0.0
					for y in range(20,128,4):
						for x in range(20,72,4):
							var a:=reference.get_pixel(x,y);var b:=frame.get_pixel(x,y)
							error=maxf(error,maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))))
					worst_delta=maxf(worst_delta,error)
					check(error<.012,"Transparent next pose cannot darken current contour: "+str([tint,background,coverage,blend,error]))
					if tint==Color.WHITE and background==Color("f7f0df") and coverage==1.0 and blend==.95:frame.save_png(out+"/transparent-next.png")
	# A real next painting must still contribute where both poses are opaque.
	bg.color=Color("f7f0df");item.modulate=Color.WHITE
	var contrasting:=Image.create(64,64,false,Image.FORMAT_RGBA8);contrasting.fill(Color(.3,.55,.7,1.0))
	surface.set_shader_parameter("next_frame",ImageTexture.create_from_image(contrasting))
	surface.set_shader_parameter("pose_blend",0.0);var first:Image=await capture()
	surface.set_shader_parameter("pose_blend",.8);var second:Image=await capture()
	check(absf(first.get_pixel(128,40).r-second.get_pixel(128,40).r)>.1,"Opaque next painting still smooths upper-body pigment")
	check(first.get_pixel(128,232)==second.get_pixel(128,232),"Transition leaves planted lower-body pixels unchanged")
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

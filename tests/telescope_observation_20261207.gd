extends SceneTree
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
var view:Control
var checks:=0
var failures:Array=[]
var permit:=true
var stored:Dictionary={}
var out:=OS.get_environment("TELESCOPE_QA")
func _initialize()->void:call_deferred("run")
func verify(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);print("FAIL ",label)
func run()->void:
	root.unfocusable=true;root.size=Vector2i(1600,900);root.position=Vector2i(-15000,-15000)
	root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(out)
	view=Viewer.new();view.save_state=func(d:Dictionary):
		if permit:stored=d.duplicate(true)
		return permit
	root.add_child(view);view.size=Vector2(1600,900)
	await create_timer(.3).timeout
	for i in 5:
		view.select_target(i);await create_timer(.2).timeout
		verify(view.space.vertices>1000,"real mesh "+str(i))
		verify(view.space.components[i].mesh.get_aabb().size.z>1,"has physical depth "+str(i))
		var pixels:Image=await view.capture_image()
		verify(pixels.get_size()==Vector2i(3840,2160),"native 4K "+str(i))
		pixels.save_png(out.path_join("nebula-%s-front.png"%i))
		view.pan(Vector2(PI/.003,0));await create_timer(.15).timeout
		var back:Image=await view.capture_image();back.save_png(out.path_join("nebula-%s-back.png"%i))
		verify(pixels.get_data()!=back.get_data(),"half-turn reveals a different part of the sky "+str(i))
		view.pan(Vector2(PI/.003,0));verify(absf(angle_difference(view.yaw,view.space.heading(i).x))<.001,"full circle returns without edge lock")
	verify(view.find_child("StarsMode",true,false)==null,"sparse constellation mode removed")
	view.pan(Vector2(70,20));permit=false
	verify(not view.persist() and view.dirty,"save failure preserves orbit")
	permit=true;verify(view.persist() and not stored.orbits.is_empty(),"retry saves same orbit")
	view.toggle_selector();verify(is_instance_valid(view.selector),"selector opens")
	view.request_close();verify(not is_instance_valid(view.selector),"Esc closes selector first")
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("TELESCOPE_3D ",checks," failures=",failures);quit(0 if failures.is_empty() else 1)

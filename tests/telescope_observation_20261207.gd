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
	verify(view.entries.size()==100,"one hundred selectable observations")
	for i in view.entries.size():
		view.select_target(i);await create_timer(.2).timeout
		verify(view.space.vertices>1000,"real mesh "+str(i))
		verify(view.space.components[0].mesh.get_aabb().size.z>1,"has physical depth "+str(i))
		var pixels:Image=await view.capture_image()
		verify(pixels.get_size()==Vector2i(3840,2160),"native 4K "+str(i))
		pixels.resize(384,216,Image.INTERPOLATE_LANCZOS)
		pixels.save_jpg(out.path_join("nebula-%s-front.jpg"%i),.92)
		view.pan(Vector2(PI/view.radians_per_pixel(),0));await create_timer(.15).timeout
		var back:Image=await view.capture_image()
		back.resize(384,216,Image.INTERPOLATE_LANCZOS)
		verify(pixels.get_data()!=back.get_data(),"half-turn reveals a different part of the sky "+str(i))
		view.pan(Vector2(PI/view.radians_per_pixel(),0));verify(absf(angle_difference(view.yaw,view.space.heading(i).x))<.001,"full circle returns without edge lock")
		verify(view.photo_metadata().object==view.entries[i].id,"selected source retained in every direction "+str(i))
		for language in ["zh","en"]:
			view.refresh_language(language);view.toggle_explanation();await process_frame;await process_frame
			var story:RichTextLabel=view.find_child("NebulaStory",true,false)
			verify(story!=null and str(view.entries[i]["fact_"+language]) in story.text and str(view.entries[i]["poem_"+language]) in story.text and not str(view.entries[i]["poem_"+language]).is_empty(),"optional explanation "+str(i)+language)
			verify(story.get_content_height()<=story.size.y,"full explanation fits "+str(i)+language)
			var provenance:RichTextLabel=view.find_child("NebulaProvenance",true,false)
			verify(provenance.get_content_height()<=provenance.size.y,"complete credit fits "+str(i)+language)
			verify(view.find_child("NebulaSourceLink",true,false).uri==view.entries[i].source,"correct official source "+str(i)+language)
			if i in [4,11] and language=="en":
				await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join("explanation-%s-%s.png"%[i,language]))
			view.request_close();verify(not is_instance_valid(view.explanation),"dismiss explanation keeps telescope")
	for direction in [Vector2(0,1.48),Vector2(1.8,-1.48),Vector2(.65,.38),Vector2(1.95,.36),Vector2(-2.95,-.37),Vector2(-1.65,-.5)]:
		view.yaw=direction.x;view.pitch=direction.y;view._camera();await create_timer(.2).timeout
		var sky:Image=await view.capture_image()
		sky.save_jpg(out.path_join("direction-%s-%s.jpg"%[direction.x,direction.y]),.9)
		sky.resize(80,45,Image.INTERPOLATE_LANCZOS)
		var lit:=0
		for x in 80:
			for y in 45:
				var c:=sky.get_pixel(x,y)
				if maxf(c.r,maxf(c.g,c.b))>.04:lit+=1
		verify(lit>3000,"continuous non-black panorama "+str(direction))
	view.refresh_language("zh");view.toggle_selector()
	verify(view.catalog_page==19 and view.find_child("ChooseNebula_"+str(view.entries[99].id),true,false)!=null,"last page includes the hundredth observation")
	var pages:OptionButton=view.find_child("StarChartPage",true,false)
	verify(pages.item_count==20,"every range is directly selectable")
	pages.item_selected.emit(0);verify(view.find_child("ChooseNebula_pillars",true,false)!=null,"first page remains accessible")
	view._catalog_turn(3);verify(view.find_child("ChooseNebula_s106",true,false)!=null,"twentieth target has real button")
	view._fold_selector();view.hide_interface()
	verify(view.ui_hidden and not view.chrome.visible and view.restore_hint.visible,"hiding removes all local UI with temporary hint")
	await create_timer(4).timeout
	verify(not view.restore_hint.visible,"restore hint leaves clean sky")
	var hidden_angle:float=view.yaw;view.pan(Vector2(50,0))
	verify(view.yaw!=hidden_angle,"sky can rotate with hidden interface")
	view.restore_interface();verify(not view.ui_hidden and view.chrome.visible,"restore interface")
	verify(view.find_child("StarsMode",true,false)==null,"sparse constellation mode removed")
	view.pan(Vector2(70,20));permit=false
	verify(not view.persist() and view.dirty,"save failure preserves orbit")
	permit=true;verify(view.persist() and not stored.orbits.is_empty(),"retry saves same orbit")
	view.toggle_selector();verify(is_instance_valid(view.selector),"selector opens")
	view.request_close();verify(not is_instance_valid(view.selector),"Esc closes selector first")
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("TELESCOPE_3D ",checks," failures=",failures);quit(0 if failures.is_empty() else 1)

extends SceneTree
const Viewer=preload("res://scripts/observatory/telescope_view.gd")
var view:Control
var checks:=0
var failures:Array=[]
var persisted:Dictionary={}
var permit:=true
var closed_count:=0
var photos:Array=[]
var out:=OS.get_environment("TELESCOPE_QA")
func _initialize()->void:call_deferred("run")
func verify(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);print("FAIL ",label)
func tick(seconds:=.06)->void:await create_timer(seconds).timeout
func key(code:int)->void:
	var e:=InputEventKey.new();e.keycode=code;e.pressed=true;root.push_input(e,true)
	await process_frame;e.pressed=false;root.push_input(e,true);await tick()
func click(id:String)->void:
	var b:Control=view.find_child(id,true,false)
	verify(is_instance_valid(b),"control exists: "+id)
	if not is_instance_valid(b):return
	var at:=b.get_global_rect().get_center()
	var m:=InputEventMouseMotion.new();m.position=at;root.push_input(m,true)
	var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;root.push_input(e,true)
	await process_frame;e.pressed=false;root.push_input(e,true);await tick()
func shot(id:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))
func mount(lang:String,loaded:Dictionary={})->void:
	view=Viewer.new();view.locale=lang;view.state=loaded
	view.save_directory=out.path_join("photos")
	view.save_state=func(value:Dictionary)->bool:
		if permit:persisted=value.duplicate(true)
		return permit
	view.closed.connect(func():closed_count+=1)
	view.photo_saved.connect(func(path:String):photos.append(path))
	root.add_child(view);view.size=Vector2(1600,900);await tick(.2)
func run()->void:
	if out.is_empty():out="user://qa/telescope"
	DirAccess.make_dir_recursive_absolute(out)
	root.unfocusable=true;root.size=Vector2i(1600,900);root.position=Vector2i(-15000,-15000)
	root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for lang:String in ["zh","en"]:
		await mount(lang)
		verify(view.entries.size()==5 and view.patterns.size()==2,lang+" both restored catalogues")
		for i in 5:
			verify(view.plate.image!=null and view.plate.image.get_width()>100,lang+" original photo "+str(i))
			verify(not view.print_credit.text.is_empty(),"visible source credit")
			await click("SkyZoomIn");verify(view.plate.zoom>1,"zoom click")
			for x in 14:await key(KEY_RIGHT)
			var fitted:Rect2=view.plate.image_rect();verify(fitted.position.x<=0 or is_zero_approx(view.plate.pan.x),"pan clamped to photo")
			await click("SkyReset");verify(view.plate.zoom==1 and view.plate.pan==Vector2.ZERO,"reset photo")
			await click("NextSky")
		verify(view.selected==0,"catalogue wraps")
		await click("SkyNotes");verify(is_instance_valid(view.notes),"notes opens")
		await key(KEY_ESCAPE);verify(not is_instance_valid(view.notes) and closed_count==0,"Esc closes notes only")
		await shot(lang+"-nebula")
		await key(KEY_C);await tick(.2)
		verify(photos.size()==1,"one capture for C")
		if photos.size()==1:
			var meta:Dictionary=Viewer.Metadata.read(photos[0]+".json")
			verify(meta.telescope and meta.location_id=="lookout" and not meta.credit.is_empty(),"photo sidecar preserves origin")
			verify(FileAccess.file_exists(photos[0]),"photo bytes exist before success")
		var blocked:=out.path_join("blocked-"+lang)
		FileAccess.open(blocked,FileAccess.WRITE).store_string("blocking file")
		view.save_directory=blocked
		await key(KEY_C);await tick(.2)
		verify(view.pending!=null and photos.size()==1,"failure retains image without success")
		await key(KEY_ESCAPE);verify(closed_count==0 and view.pending!=null,"Esc does not lose unsaved image")
		verify(not view.checkpoint_for_quit(),"OS close guards unsaved capture")
		await click("NextSky");verify(view.selected==0,"pending capture cannot be overwritten")
		view.save_directory=out.path_join("photos");await click("KeepStarlight")
		verify(view.pending==null and photos.size()==2,"retry saves the same capture")
		await click("StarsMode")
		verify(view.mode=="stars" and view.capture.disabled,"star mode starts unsolved")
		for i in 2:
			verify(view.error>.008,"misalignment cannot immediately solve")
			await tick(1.5);verify(not view.state.found.has(view._key()),"waiting on wrong angle does not solve")
			var solution:Vector2i=Vector2i(view.patterns[i].solution[0],view.patterns[i].solution[1])
			for x in absi(solution.x):await key(KEY_LEFT if solution.x<0 else KEY_RIGHT)
			for y in absi(solution.y):await key(KEY_UP if solution.y<0 else KEY_DOWN)
			verify(view.error<.008,"original 3D projection aligns through keyboard")
			verify(not view.state.found.has(view._key()),"alignment still requires hold")
			await tick(3.2)
			verify(view.state.found.get(view._key(),false) and not view.capture.disabled,"hold reveals connected constellation")
			await shot(lang+"-"+view._key())
			await click("KeepStarlight");await tick(.15)
			verify(photos.size()==3+i,"solved constellation can be kept")
			await click("NextSky")
		permit=false;await click("CloseTelescope")
		verify(closed_count==0 and not view.closing,"failed checkpoint leaves viewer open")
		permit=true;await click("CloseTelescope");await tick(.3)
		verify(closed_count==1 and persisted.found.size()==2,"close persists both discoveries")
		view.queue_free();await process_frame
		await mount(lang,persisted)
		verify(view.mode=="stars" and view.state.found.size()==2,"reopen restores mode and discoveries")
		await click("NebulaMode");await click("NextSky");await click("SkyZoomIn")
		var zoom:float=view.plate.zoom
		await click("NextSky");await click("PreviousSky");verify(view.plate.zoom==zoom,"each photo keeps its own view")
		view.queue_free();await process_frame;photos.clear();persisted.clear();closed_count=0
	var receipt:={"checks":checks,"failures":failures}
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(receipt,"\t"))
	print("TELESCOPE_QA ",JSON.stringify(receipt));quit(0 if failures.is_empty() else 1)

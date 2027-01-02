extends "res://tests/camera_composition_20261109.gd"
## Run graphically with -- --final-save=user://qa/retake/game.json --qa-out=...
const Field=preload("res://scripts/ui/field_camera.gd")
const Retake=preload("res://scripts/ui/photo_retake.gd")
const Arrival=preload("res://scripts/rebuild/street_arrival.gd")

func _tap(name:String)->bool:
	var b:=game.modal.find_child(name,true,false) as Button
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
		check(false,"available button "+name)
		return false
	var at:=b.get_global_rect().get_center()
	await move(at,Vector2.ZERO)
	await mouse(at,true)
	await mouse(at,false)
	await create_timer(.22).timeout
	return true

func _shutter(camera:Control)->String:
	var count:int=camera.gallery_paths.size()
	await key(KEY_C,true)
	await key(KEY_C,false)
	var until:=Time.get_ticks_msec()+6000
	while camera.capture_busy and Time.get_ticks_msec()<until:await process_frame
	check(camera.gallery_paths.size()==count+1,"one published exposure")
	if camera.gallery_paths.size()!=count+1:return ""
	return camera.last_photo_path

func _rules()->void:
	check(Retake.POINTS.size()==13,"all street stops represented")
	for place:String in Retake.POINTS:
		var sx:=float(Arrival.SOURCE_X.get(place,0))
		var center:=sx*1.5-180.0
		if place=="post_office":center=6037.0*1.5*.376
		if place=="food_truck":center=12100
		var p:=Retake.points(place,{"x":-maxf(0,center-650),"y":0,"zoom":1})
		check(p.size()==2 and Retake.SAFE.has_point(p[0]) and Retake.SAFE.has_point(p[1]) and p[0].distance_to(p[1])>120,place+" two fixed features")
		for v in Retake.POINTS[place].slice(1,3):check(v.y*1.5<514,place+" above resident layer")

func _exercise()->void:
	game.core.new_game()
	game.core.state.location="post_office"
	game._world("bookstore")
	await create_timer(.55).timeout
	var foot:Vector2=game.walker.foot
	var street:Control=game._street_road.world
	var home:=street.position
	game._camera()
	await create_timer(.3).timeout
	var camera:Control=game.modal
	var compare:Control=camera._retake
	if compare==null:check(false,"street camera");return
	check(not compare.visible and not compare.start_button.visible,"ordinary finder is unchanged")
	check(compare.exposure(Vector2i(1600,900),true).is_empty(),"no registration for portraits")
	check(compare.exposure(Vector2i(900,900),false).is_empty(),"no registration for square prints")
	if not await _tap("CameraActor"):return
	var older:=await _shutter(camera)
	if older=="":return
	var old_meta:=Field.photo_metadata(older)
	if not old_meta.has("street_frame"):check(false,"a landscape view of the bookshop");return
	var original:=FileAccess.get_sha256(older)
	var sidecar:=FileAccess.get_sha256(older+".json")
	if not await _tap("LastPhoto"):return
	check(compare.start_button.is_visible_in_tree(),"eligible rephoto")
	for invalid in [{},{"location_id":"tarot_shop","street_frame":old_meta.street_frame},{"location_id":"bookstore","telescope":true,"street_frame":old_meta.street_frame}]:
		compare.offer(older,camera._review_paper.image,invalid)
		check(not compare.start_button.visible,"ignore unrelated and legacy photographs")
	for field:String in ["x","zoom","light","street"]:
		var bad:=old_meta.duplicate(true)
		bad.street_frame[field]=-8 if field!="x" else "unavailable"
		compare.offer(older,camera._review_paper.image,bad)
		check(not compare.start_button.visible,"ignore invalid "+field)
	compare.offer(older,camera._review_paper.image,old_meta)
	if not await _tap("RetakePhoto"):return
	check(compare.visible and not camera._review.visible and compare.aligned(old_meta.street_frame),"register the selected photograph")
	var before:=street.position
	await mouse(Vector2(640,440),true)
	await move(Vector2(782,440),Vector2(142,0))
	await mouse(Vector2(782,440),false)
	check(street.position.x>before.x+60 and not compare.exposure(Vector2i(1600,900),false).has("retake_of"),"free drag does not snap or link the wrong frame")
	await _tap("PrintGuides")
	var original_density:int=compare._density
	await _tap("PrintOpacity")
	check(compare._density!=original_density and compare._guide.button_pressed,"optional marks and transparency")
	await key(KEY_Q,true)
	await key(KEY_Q,false)
	check(compare._angle==-1 and compare._trace.rotation_degrees<0,"tilt on the print")
	await _tap("ZoomIn")
	check(street.scale.x>1.0,"camera zoom remains available")
	await frame("offset")
	await _tap("ResetComposition")
	check(street.position.is_equal_approx(home) and compare._angle==0 and compare.aligned(old_meta.street_frame),"reset framing and tilt")
	await frame("matched")
	var newer:=await _shutter(camera)
	if newer=="":return
	check(Field.photo_metadata(newer).get("retake_of","")==older.get_file(),"one local relation after alignment")
	check(FileAccess.get_sha256(older)==original and FileAccess.get_sha256(older+".json")==sidecar,"first print and notes untouched")
	await key(KEY_ESCAPE,true)
	await key(KEY_ESCAPE,false)
	check(is_instance_valid(camera) and not compare.visible,"escape puts away the print first")
	camera.request_close()
	await create_timer(.4).timeout
	check(game.walker.foot==foot and street.position.is_equal_approx(home),"no changes to the walked position")
	game._bag_photo_album(newer)
	await create_timer(.4).timeout
	camera=game.modal
	check(camera.gallery_only and camera._retake==null,"no scene controls in the mailbag")
	if not await _tap("OtherExposure"):return
	check(camera.gallery_paths[camera._review_index]==older,"back to original in the album")
	if not await _tap("OtherExposure"):return
	check(camera.gallery_paths[camera._review_index]==newer,"back to the selected retake")

func run()->void:
	root.unfocusable=true
	if out.is_empty():quit(1);return
	DirAccess.make_dir_recursive_absolute(out)
	_rules()
	view=SubViewport.new()
	view.size=Vector2i(1600,900)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=load("res://scripts/rebuild/final_playable.gd").new()
	game.allow_display_changes=false
	view.add_child(game)
	game.size=Vector2(1600,900)
	await create_timer(.4).timeout
	game.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
	if game.core.save_path.contains("/qa/"):await _exercise()
	else:check(false,"refusing a non-isolated photo directory")
	if is_instance_valid(game._street_road) and is_instance_valid(game._street_road.field_sound):game._street_road.field_sound.shutdown()
	game.sound.shutdown()
	var until:=Time.get_ticks_msec()+1200
	while game.sound.has_pending_playbacks() and Time.get_ticks_msec()<until:await process_frame
	game.queue_free()
	await process_frame
	view.queue_free()
	await process_frame
	print("PHOTO_RETAKE ",checks," failures=",failures)
	quit(int(not failures.is_empty()))

extends "res://tests/letter_office_folio_input.gd"
## Run with a fresh letter-office-qa profile and -- --qa-out=<directory>.
## Only the input and capture helpers are shared with the older folio test.

func pointer(at:Vector2,mode:String)->void:
	var e:InputEventMouse
	if mode in ["move","lost"]:
		e=InputEventMouseMotion.new()
	else:
		var edge:=InputEventMouseButton.new()
		edge.button_index=MOUSE_BUTTON_LEFT
		edge.pressed=mode=="down"
		edge.canceled=mode=="cancel"
		e=edge
	e.position=root.get_final_transform()*(at*(1600.0/1440.0))
	e.global_position=e.position
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if mode in ["down","move"] else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

func press_action(d,id:String,key:String)->bool:
	var action:=d.find_child(id,true,false) as Control
	var ok:=is_instance_valid(action) and action.is_visible_in_tree()
	check(ok,key+" visible "+id)
	if ok:await click(action.get_global_rect().get_center())
	return ok

func personal(d,key:String,detail:bool)->void:
	var book=d.folio
	d.editor.insert_text_at_caret("To the shore\n给海边")
	await click(Vector2(267,359))
	await create_timer(.28).timeout
	var end:=Time.get_ticks_msec()+4000
	while book.tiles.is_empty() and Time.get_ticks_msec()<end:await process_frame
	check(not book.closed and not book.tiles.is_empty(),key+" material folio opens")
	if book.tiles.is_empty():return
	var tile:Dictionary={}
	var uv:=Vector2(.69,.43)
	# Use a solid print for this grip test. Cutouts may be transparent at
	# both the intended grab and the centre used for the next layer move.
	for candidate in book.tiles:
		if book.catalogue[candidate.id].has("mask"):continue
		if book.hit(candidate.pose*(candidate.area.position+uv*candidate.area.size))==candidate.id:
			tile=candidate
			break
	check(not tile.is_empty(),key+" printed paper visible at the intended grip")
	if tile.is_empty():return
	var grab:Vector2=book.get_transform()*tile.pose*(tile.area.position+uv*tile.area.size)
	var target:Vector2=d.PAGE.get_center()+Vector2(12,8)
	var image_uv:Vector2=(tile.source.position+uv*tile.source.size)/tile.tex.get_size()
	var dims:Vector2=book.clipping_size(tile.id,tile.tex)
	var expected:Vector2=target-dims*(image_uv-Vector2(.5,.5))
	if detail:
		for mode:String in ["lost","focus","cancel","escape"]:
			await pointer(grab,"down")
			await pointer(target,"move")
			check(book.held==tile.id and is_instance_valid(book.lifted),key+" lifts before "+mode)
			match mode:
				"focus":d.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
				"escape":host.request_close()
				_:await pointer(target,mode)
			await pointer(target,"up")
			check(book.held=="" and not is_instance_valid(book.lifted) and d.leaf().layers.is_empty(),key+" no late paste after "+mode)
	await pointer(grab,"down")
	await pointer(target,"move")
	if is_instance_valid(book.lifted):
		check(book.lifted.size.distance_to(dims)<.1 and book.lifted.get_rect().get_center().distance_to(expected)<2.5,key+" thumbnail crop and grip preserved")
		check(book.lifted.z_index>book.z_index and book.lifted.mouse_filter==Control.MOUSE_FILTER_IGNORE,key+" only print above sheet")
		if detail:await shot(key+"-personal-lift")
	else:check(false,key+" visible personal print")
	await pointer(target,"up")
	check(d.leaf().layers.size()==1 and not is_instance_valid(book.lifted),key+" drop once")
	if d.leaf().layers.size()!=1:return
	var first:Dictionary=d.leaf().layers[0]
	check(first.id==tile.id and d.front.vec(first.at).distance_to(expected-d.PAGE.position)<2.5 and d.front.vec(first.dims).distance_to(dims)<.1,key+" committed print matches preview")
	check(d.editor.text=="To the shore\n给海边" and d.leaf().text==d.editor.text,key+" text intact")
	var start:Vector2=d.PAGE.position+d.front.vec(first.at)
	await pointer(start,"down")
	await pointer(start+Vector2(26,23),"move")
	check(d.front.active and d.back.active,key+" moving on sheet")
	await pointer(start+Vector2(26,23),"lost")
	await pointer(start+Vector2(26,23),"up")
	check(not d.front.active and not d.back.active and d.front.vec(first.at).distance_to(start-d.PAGE.position)<.01,key+" lost release cancels both planes")
	await pointer(grab,"down")
	await pointer(target,"up")
	check(d.leaf().layers.size()==2,key+" no-motion paste")
	if d.leaf().layers.size()==2:
		d.front.change("back")
		check(d.front.pick(start-d.PAGE.position)==0,key+" exposed print takes precedence over newer behind-text print")
		await pointer(start,"down")
		await pointer(start+Vector2(31,17),"up")
		check(d.front.vec(first.at).distance_to(start-d.PAGE.position+Vector2(31,17))<2,key+" no-motion sheet drag")
	if detail:await shot(key+"-personal-placed")

func commission(d,key:String,detail:bool)->void:
	if not await press_action(d,"ResidentLetters",key):return
	await create_timer(.22).timeout
	if not await press_action(d,"TakeLetter",key):return
	check(d.is_story_job() and is_instance_valid(d.composer),key+" commission loaded")
	if not d.is_story_job():return
	var printed:Control=d.ui.get_node("PrintedStock")
	await click(printed.get_global_transform()*printed.region_rect(0).get_center())
	check(d.composer.fragments.size()==1,key+" cut one original")
	if d.composer.fragments.size()!=1:return
	var piece=d.composer.fragments[0]
	var original:Dictionary=piece.data.duplicate(true)
	# Exercise the grip on a saved, resized, rotated clipping.
	piece.rotation=.27
	piece.scale=Vector2(1.18,1.24)
	var from:Vector2=piece.get_global_transform()*piece.pivot_offset
	var drawer:Control=d.ui.get_node("SavedScraps")
	var tab:=drawer.get_global_rect().get_center()
	var prior:Transform2D=piece.get_global_transform()
	await pointer(from,"down")
	await pointer(tab,"move")
	check(piece.in_hand() and piece.z_index>drawer.z_index,key+" lifted above tab")
	check(d.composer.serialize()[0].position==[piece.held_position.x,piece.held_position.y],key+" autosave ignores provisional move")
	piece.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await pointer(tab,"up")
	check(piece.get_global_transform().is_equal_approx(prior) and d._kept_scraps().is_empty(),key+" loss of focus restores pose")
	await pointer(from,"down")
	await pointer(tab,"up")
	check(d.composer.fragments.is_empty() and d._kept_scraps().size()==1,key+" fast release stores exactly once")
	if d._kept_scraps().size()!=1:return
	await click(tab)
	var pocket:=d.find_child("KeptScrap0",true,false) as Button
	check(is_instance_valid(pocket),key+" drawer open")
	if not is_instance_valid(pocket):return
	var target:Vector2=d.composer.get_global_transform()*d.Composer.PAGE.get_center()-Vector2(51,12)
	var start:=pocket.get_global_rect().get_center()
	if detail:
		for mode:String in ["lost","focus","cancel","escape"]:
			await pointer(start,"down")
			await pointer(target,"move")
			check(is_instance_valid(d.lifted_scrap),key+" drawer lift "+mode)
			match mode:
				"focus":d.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				"escape":host.request_close()
				_:await pointer(target,mode)
			await pointer(target,"up")
			check(d.pressed_scrap<0 and not is_instance_valid(d.lifted_scrap) and d.covered_stock.is_empty() and d._kept_scraps().size()==1 and d.composer.fragments.is_empty(),key+" cancelled drawer drag "+mode)
			if not is_instance_valid(pocket):return
	# This pocket lies over the letter. The topmost destination wins.
	await pointer(start,"down")
	await pointer(Vector2(895,429),"up")
	check(d._kept_scraps().size()==1 and d._kept_scraps()[0].cell==2,key+" tray wins over page on fast release")
	pocket=d.find_child("KeptScrap0",true,false) as Button
	if not is_instance_valid(pocket):return
	var sample:=pocket.get_child(0) as Control
	var grip:=sample.size*Vector2(.68,.43)
	start=sample.get_global_transform()*grip
	await pointer(start,"down")
	await pointer(target,"move")
	check(is_instance_valid(d.lifted_scrap) and not sample.visible,key+" sample hidden while held")
	if not is_instance_valid(d.lifted_scrap):
		await pointer(target,"up")
		return
	var preview:Transform2D=d.lifted_scrap.get_global_transform()
	check((preview*grip).distance_to(target)<2.5,key+" drawer grip preserved")
	if detail:await shot(key+"-drawer-lift")
	await pointer(target,"up")
	check(d._kept_scraps().is_empty() and d.composer.fragments.size()==1 and not is_instance_valid(d.modal),key+" returned once")
	if d.composer.fragments.size()!=1:return
	var placed=d.composer.fragments[0]
	check(placed.data==original and (placed.get_global_transform()*grip).distance_to(preview*grip)<.2,key+" settled clipping matches held image")
	if detail:await shot(key+"-drawer-placed")
	await pointer(placed.get_global_transform()*grip,"down")
	await pointer(tab,"up")
	await click(tab)
	pocket=d.find_child("KeptScrap0",true,false) as Button
	if not is_instance_valid(pocket):
		check(false,key+" drawer reopens")
		return
	await pointer(pocket.get_global_rect().get_center(),"down")
	await pointer(target,"up")
	check(d.composer.placed().size()==1 and d._kept_scraps().is_empty(),key+" no-motion drawer to page")
	if not await press_action(d,"PersonalLetter",key):return
	check(not d.is_story_job() and d.leaf().text=="To the shore\n给海边" and d.leaf().layers.size()==2,key+" own text and layers survive switching")

func run()->void:
	var path:="user://postal_writing_desk.json"
	if FileAccess.file_exists(path):
		push_error("Expected an empty isolated desk profile")
		quit(2)
		return
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for locale:String in ["zh","en"]:
		root.size=Vector2i(1280,720) if locale=="zh" else Vector2i(960,540)
		for day:int in range(1,6):
			host=Host.new()
			root.add_child(host)
			host.size=Vector2(1600,900)
			host.open("seated",locale,day)
			await create_timer(.33).timeout
			var key:=locale+"-"+str(day)
			await personal(host.desk,key,day in [1,5])
			if errors.is_empty():await commission(host.desk,key,day in [1,5])
			await host.desk.shutdown_audio_for_quit()
			host.queue_free()
			await process_frame
			await process_frame
			if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
			print("GRIP ",key," ",checks," / ",errors.size())
			if not errors.is_empty():break
		if not errors.is_empty():break
	var receipt:=FileAccess.open(out.path_join("grip.json"),FileAccess.WRITE)
	receipt.store_string(JSON.stringify({"checks":checks,"errors":errors}))
	receipt.close()
	print("LETTER_OFFICE_GRIP ",checks," / ",errors.size())
	quit(0 if errors.is_empty() else 1)

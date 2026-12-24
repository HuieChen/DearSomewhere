extends "res://tests/letter_office_grip_input.gd"
## Use in a new letter-office-qa profile. Input goes through the scaled workshop.

func check_credit(book,key:String)->void:
	await click(Vector2(267,359))
	await create_timer(.28).timeout
	var end:=Time.get_ticks_msec()+4000
	while not book.waiting.is_empty() and Time.get_ticks_msec()<end:await process_frame
	var picked:Dictionary={}
	for tile:Dictionary in book.tiles:
		if book.hit(tile.pose.origin)!=tile.id:continue
		if picked.is_empty() or book.catalogue[tile.id].title.length()>book.catalogue[picked.id].title.length():
			picked=tile
	check(not picked.is_empty(),key+" a printed picture")
	if picked.is_empty():return
	var location:Vector2=book.get_global_transform()*picked.pose.origin
	await pointer(location,"lost")
	await create_timer(.66).timeout
	await shot(key+"-source")
	var label:=book.get_node_or_null("MaterialCredit") as Label
	check(book.tooltip_text.is_empty(),key+" no popup across the letter")
	check(label!=null and label.is_visible_in_tree() and book.catalogue[picked.id].title in label.text,key+" full credit available")
	if label!=null:
		print("CREDIT ",key," ",label.get_global_rect()," ",label.get_line_count(),"/",label.get_visible_line_count()," ",label.get_theme_font_size("font_size"))
		var rect:=label.get_global_rect()
		check(rect.position.x>=78 and rect.end.x<575 and rect.end.y<728,key+" clear of ribbons, writing area and lower controls")
		check(label.get_line_count()==label.get_visible_line_count(),key+" complete credit")
		await pointer(location,"down")
		check(not label.visible,key+" hide on pickup")
		await pointer(location,"cancel")
	await pointer(Vector2(708,210),"lost")
	if label!=null:
		check(not label.visible,key+" hide on exit")
		for id:String in ["cma_143665","met_45434","cut_w_146627879"]:
			if not book.catalogue.has(id):continue
			book._credit(id)
			await create_timer(.35).timeout
			print("CREDIT ",id," ",label.get_global_rect()," ",label.get_line_count(),"/",label.get_visible_line_count()," ",label.get_theme_font_size("font_size"))
			check(label.visible and book.catalogue[id].title in label.text and label.get_line_count()==label.get_visible_line_count() and label.get_global_rect().end.y<733,key+" source fits "+id)
			book._credit("")
		var clipped:Array[String]=[]
		for id:String in book.catalogue:
			book._credit(id)
			if label.get_line_count()>label.get_visible_line_count():clipped.append(id)
		book._credit("")
		print("CATALOGUE ",key," ",book.catalogue.size()," clipped=",clipped.size())
		check(clipped.is_empty(),key+" clipped credits "+str(clipped.slice(0,4)))

func disk_matches(d)->bool:
	var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(d.SAVE))
	var draft:Dictionary=disk.draft
	return (draft.pieces==JSON.parse_string(JSON.stringify(d.composer.serialize()))
		and draft.get("cuts",{})==JSON.parse_string(JSON.stringify(d.draft().get("cuts",{}))))

func try_drop(d,key:String,day:int)->void:
	if not await press_action(d,"ResidentLetters",key):return
	await create_timer(.22).timeout
	if not await press_action(d,"TakeLetter",key):return
	var stock:Control=d.ui.get_node("PrintedStock")
	if day==1:
		for i in 5:
			if stock.data.id=="receipt":break
			if not await press_action(d,"NextMaterial",key):return
		check(stock.data.id=="receipt",key+" original receipt")
	var index:int=stock.visible_indices()[0]
	if stock.data.id=="receipt":
		for i:int in stock.visible_indices():
			if "JUNE 17" in str(stock.data.cuts[i].word).to_upper():index=i
	var grip:=Vector2(.5,.5) if day==1 else Vector2(.63,.44)
	var area:Rect2=stock._paper_rect(index) if stock._book_page() else stock.region_rect(index)
	var from:Vector2=stock.get_global_transform()*(area.position+grip*area.size)
	var page:Rect2=d.Composer.PAGE
	var local:=page.position+Vector2(291,124)
	var end:Vector2=d.composer.get_global_transform()*local
	var before:int=d.composer.fragments.size()
	await pointer(from,"down")
	await pointer(end,"move")
	check(stock.removed.is_empty() and d.composer.serialize().size()==before,key+" no auto placement while held")
	check(d.save_game() and disk_matches(d) and d.draft().pieces.size()==before,key+" save without the held piece")
	if day==1:await shot(key+"-moving")
	await pointer(end,"up")
	await process_frame
	check(d.composer.fragments.size()==before+1 and stock.removed==[index],key+" takes exactly one")
	if d.composer.fragments.size()!=before+1:return
	var piece:Control=d.composer.fragments[-1]
	var actual:=piece.position+grip*piece.size
	print("FIRST_DROP ",key," ",piece.data.word," wanted=",local," actual=",actual)
	check(actual.distance_to(local)<3,key+" first release follows pointer")
	check(disk_matches(d),key+" single committed placement on disk")
	if day in [1,5]:await shot(key+"-position")
	var second:int=stock.visible_indices()[1 if index==0 else 0]
	var origin:Vector2=stock.get_global_transform()*stock.region_rect(second).get_center()
	var expected:Array=d.composer.serialize()
	for mode:String in ["cancel","lost","outside","focus","escape","right"]:
		await pointer(origin,"down")
		await pointer(end,"move")
		match mode:
			"focus":d.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"right":
				var right:=InputEventMouseButton.new()
				right.button_index=MOUSE_BUTTON_RIGHT
				right.pressed=true
				right.position=root.get_final_transform()*(end*(1600.0/1440.0))
				Input.parse_input_event(right)
				Input.flush_buffered_events()
				var release:=right.duplicate() as InputEventMouseButton
				release.pressed=false
				Input.parse_input_event(release)
				Input.flush_buffered_events()
				await process_frame
			"escape":
				var escape:=InputEventKey.new()
				escape.keycode=KEY_ESCAPE
				escape.pressed=true
				Input.parse_input_event(escape)
				Input.flush_buffered_events()
				await process_frame
			"outside":await pointer(Vector2(308,522),"move")
			_:await pointer(end,mode)
		await pointer(Vector2(308,522) if mode=="outside" else end,"up")
		check(stock.removed==[index] and d.composer.serialize()==expected,key+" original left in stock on "+mode)
		check(disk_matches(d),key+" no cancelled changes on disk on "+mode)
		if not errors.is_empty():return
	await pointer(origin,"down")
	var edge:=page.end-Vector2(3,4)
	await pointer(d.composer.get_global_transform()*edge,"up")
	check(d.composer.fragments.size()==before+2 and page.encloses(d.composer.fragments[-1].get_rect()),key+" quick release stays on paper")
	var saved:Array=d.composer.serialize()
	if not await press_action(d,"PersonalLetter",key):return
	if not await press_action(d,"ResidentLetters",key):return
	await create_timer(.22).timeout
	if not d.is_story_job():
		if not await press_action(d,"TakeLetter",key):return
	check(d.composer.serialize()==saved,key+" both pieces stay after leaving")
	check(disk_matches(d),key+" still on disk after switching letters")

func run()->void:
	var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(1280,720) if lang=="en" else Vector2i(960,540)
	var save:="user://postal_writing_desk.json"
	if FileAccess.file_exists(save):quit(2);return
	for day:int in range(1,6):
		host=Host.new()
		root.add_child(host)
		host.size=Vector2(1600,900)
		host.open("seated",lang,day)
		await create_timer(.36).timeout
		var key:=lang+"-"+str(day)
		if day==1:await check_credit(host.desk.folio,key)
		await try_drop(host.desk,key,day)
		await host.desk.shutdown_audio_for_quit()
		host.queue_free()
		await process_frame
		await process_frame
		if FileAccess.file_exists(save):DirAccess.remove_absolute(save)
		if not errors.is_empty():break
	print("FIRST_PLACEMENT checks=",checks," failures=",errors.size()," ",errors)
	quit(int(not errors.is_empty()))

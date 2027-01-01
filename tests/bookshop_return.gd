extends SceneTree
## Run only with a dedicated profile and -- --qa-out=<folder>. Covers both languages.
const Desk=preload("res://scripts/bookshop/desk.gd")
var desk:Desk
var out:=""
var checks:=0
var errors:Array[String]=[]

func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not OS.get_user_data_dir().replace("\\","/").contains("/isolated/") or DisplayServer.get_name()=="headless":
		push_error("Use a graphical session with isolated APPDATA and --qa-out.")
		quit(2)
		return
	run.call_deferred()

func check(value:bool,label:String)->bool:
	checks+=1
	if not value:
		push_error(label)
		errors.append(label)
	return value

func same_place(actual:Dictionary,expected:Dictionary)->bool:
	# JSON reloads integral offsets as floats.
	return JSON.parse_string(JSON.stringify(actual))==JSON.parse_string(JSON.stringify(expected))

func control(id:String)->Control:
	return desk.canvas.get_node_or_null(id) as Control

func pointer(point:Vector2,press:=0,held:=false,canceled:=false)->void:
	var event:InputEventMouse
	if press==0:
		event=InputEventMouseMotion.new()
	else:
		var button:=InputEventMouseButton.new()
		button.button_index=MOUSE_BUTTON_LEFT
		button.pressed=press>0
		button.canceled=canceled
		event=button
	event.position=point
	event.global_position=point
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if held or press>0 else 0
	root.push_input(event,true)

func click(id:String)->bool:
	await RenderingServer.frame_post_draw
	var item:=control(id)
	if not check(is_instance_valid(item) and item.is_visible_in_tree(),"control "+id):return false
	var point:=item.get_global_rect().get_center()
	pointer(point)
	pointer(point,1)
	await process_frame
	pointer(point,-1)
	await process_frame
	await process_frame
	return true

func check_counter()->void:
	var last:=control("ReadingList").get_global_rect()
	for id in ["Resume","CatVolume"]:
		var button:=control(id)
		if button:
			var box:=button.get_global_rect()
			check(last.end.y<=box.position.y and box.end.y<745,"counter separation "+id)
			last=box

func check_put_back()->bool:
	desk.go("indie")
	await RenderingServer.frame_post_draw
	var start:=control("SpineS06").get_global_rect().get_center()
	pointer(start)
	pointer(start,1)
	pointer(start+Vector2(0,70),0,true)
	if not check(desk.drag.get("moved",false),"pulled out"):return false
	pointer(start+Vector2(0,3),0,true)
	pointer(start+Vector2(0,3),-1)
	await create_timer(.2).timeout
	if not check(desk.route.screen=="indie" and desk.drag.is_empty(),"push back cancels pickup"):return false
	check(not desk.lib.data.seen.has("shelf_pull") and control("PullHint").text==desk.w("hint.pull"),"putting back does not dismiss help")
	if not await click("SpineS06"):return false
	if not check(desk.route.screen=="inspect" and desk.route.id=="S06","tap still works"):return false
	desk.request_close()
	desk.request_close()
	return check(desk.route.screen=="counter","back at counter")

func check_rail(prefix:String)->bool:
	var rail:=control("ReadProgress").get_global_rect()
	var far:=Vector2(rail.end.x-4,rail.get_center().y)
	var outside:=far-Vector2(0,66)
	var count:int=desk.route.pages.size()
	var place:Dictionary=desk.route.anchor.duplicate()
	place.offset=1
	if not check(desk.jump(place),"mark inside the current spread"):return false
	await RenderingServer.frame_post_draw
	var old_text:String=control("ReadPageNumber").text
	var signature:String=desk.lib.signature
	for stop in ["outside","escape","canceled","focus","checkpoint"]:
		pointer(far)
		pointer(far,1)
		if not check(desk.drag.has("rail") and desk.route.p==1 and desk.lib.signature==signature,"preview only "+stop):return false
		check(control("ReadPageNumber").text=="%d   /   %d"%[count,count],"preview number")
		if stop=="outside":
			await capture(prefix+"preview")
			pointer(outside,0,true)
		elif stop=="escape":
			for down:bool in [true,false]:
				var key:=InputEventKey.new()
				key.keycode=KEY_ESCAPE
				key.pressed=down
				root.push_input(key,true)
		elif stop=="focus":
			desk.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		elif stop=="checkpoint":
			check(desk.checkpoint_for_quit(),"quit during page preview")
		pointer(outside if stop=="outside" else far,-1,false,stop=="canceled")
		await process_frame
		if not check(desk.route.screen=="reader" and desk.drag.is_empty() and desk.route.p==1,"cancel on "+stop):return false
		check(control("ReadPageNumber").text==old_text and desk.lib.signature==signature and same_place(place,desk.route.anchor),"restore anchor "+stop)
	var here:=Vector2(rail.position.x+3+298.*2/count,far.y)
	pointer(far,1)
	pointer(here,0,true)
	pointer(here,-1)
	check(desk.lib.signature==signature and same_place(place,desk.route.anchor),"back to same spread keeps precise mark")
	pointer(here,1)
	pointer(far,0,true)
	pointer(far,-1)
	await process_frame
	if not check(desk.route.p==count-1,"release selects destination"):return false
	var reloaded:=Desk.Library.new(desk.lib.path)
	check(same_place(reloaded.data.anchors[desk.edition_key("S06")],desk.route.anchor),"released destination persisted")
	pointer(here,1)
	pointer(here,-1)
	await process_frame
	return check(desk.route.p==1,"single-click rail still jumps")

func capture(name:String)->void:
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_jpg(out.path_join(name+".jpg"),.94)==OK,"snapshot "+name)

func search(term:String)->void:
	var box:=control("Query") as LineEdit
	if not check(box!=null,"query present"):return
	box.text=term
	await click("Search")

func reopen(language:bool,path:String)->void:
	if desk:
		desk.queue_free()
		await process_frame
	desk=Desk.new()
	desk.en=language
	desk.lib=Desk.Library.new(path)
	root.add_child(desk)
	desk.size=Vector2(1600,900)
	await process_frame

func exercise(english:bool)->void:
	var prefix:="en-" if english else "zh-"
	var path:="user://book-return-"+Desk.Library.uid()+".json"
	await reopen(english,path)
	check(not control("Resume"),"no title on first visit")
	check_counter()
	if not await check_put_back():return
	desk.go("left")
	var title:="The Republic" if english else "理想国"
	await search(title if english else "  《理想国》 ")
	check(control("Entry011")!=null and desk.route.q==title,"find philosophy from literature")
	await capture(prefix+"shelf")
	if not await click("Entry011"):return
	check(desk.route.screen=="inspect","search opens the right cover")
	desk.request_close()
	check(desk.route.q==title and control("Entry011")!=null,"cover returns to results")
	var other:="How to Bluff a Classic" if english else "如何假装读过一本名著"
	await search(other)
	check(not control("EntryS06"),"local books stay off the left shelf")
	await capture(prefix+"elsewhere")
	if not await click("ToIndex"):return
	check(desk.route.screen=="index" and desk.route.q==other and control("EntryS06")!=null,"carry the query into the index")
	desk.request_close()
	check(desk.route.screen=="left" and desk.route.q==other,"restore shelf and query")
	await click("Reset")
	check(control("Grouplit")!=null and not desk.route.has("group") and not desk.route.has("q"),"clear shelf search")
	desk.request_close()
	desk.go("index",{"group":"loans"})
	await search(other)
	check(not control("EntryS06"),"a search cannot manufacture a loan")
	if not await click("SearchAll"):return
	check(desk.route.group=="all" and control("EntryS06")!=null,"explicitly leave the loan filter")
	await click("Groupread")
	await click("Reset")
	check(control("EntryS06")!=null and not desk.route.has("group") and not desk.route.has("q"),"clear a filter as well as its text")
	if not await click("EntryS06"):return
	if not await click("ReadTab"):return
	if not await click("Next"):return
	await create_timer(.6).timeout
	if not check(desk.route.screen=="reader" and desk.route.p==1,"turn one spread"):return
	if not await check_rail(prefix):return
	var first:Dictionary=desk.route.anchor.duplicate()
	# Simulate an old save before per-language history existed.
	var legacy:Dictionary=desk.lib.data.duplicate(true)
	legacy.erase("last_by_language")
	check(desk.lib.commit(legacy),"legacy profile")
	await reopen(not english,path)
	check(not control("Resume"),"do not offer an unopened translation")
	desk.go("index",{"group":"read","q":"S06"})
	check(not control("EntryS06"),"unopened translation does not appear under Previously opened")
	await click("Groupunread")
	check(control("EntryS06")!=null,"translation appears under Unopened")
	desk.request_close()
	desk.read_book("003")
	if not await click("Next"):return
	await create_timer(.6).timeout
	if not check(desk.route.get("p")==1,"second language, different title"):return
	var next_place:Dictionary=desk.route.anchor.duplicate()
	await reopen(english,path)
	check_counter()
	await capture(prefix+"counter")
	if not await click("Resume"):return
	check(desk.route.id=="S06" and desk.route.p==1 and same_place(desk.route.anchor,first),"legacy title and position survive language change")
	await capture(prefix+"resume")
	desk.request_close()
	desk.read_book("S06",next_place)
	check(desk.route.screen=="counter" and same_place(desk.saved_place("S06"),first),"wrong edition cannot reset the saved page")
	await reopen(not english,path)
	if not await click("Resume"):return
	check(desk.route.id=="003" and same_place(desk.route.anchor,next_place) and desk.route.p==1,"other title and position retained")
	desk.request_close()
	desk.read_book("S06")
	check(desk.route.p==0,"other edition starts at the beginning")
	await reopen(english,path)
	if not await click("Resume"):return
	check(desk.route.id=="S06" and same_place(desk.route.anchor,first),"same title has independent anchors")
	var stale:=Desk.Library.new(path)
	check(desk.lib.store("seen","probe",true),"simulate another writer")
	check(not stale.remember("003",desk.anchor_at("003",0)),"rejected save")
	desk.request_close()
	desk.go("index",{"group":"read","q":"S06"})
	check(control("EntryS06")!=null,"opened copy in reading history")
	await click("Groupunread")
	check(not control("EntryS06"),"opened copy removed from Unopened")
	desk.request_close()
	check(Desk.Library.new(path).last_for("en" if english else "zh")=="S06","failed save keeps the last title")

func at_end(id:String,place:Dictionary)->bool:
	if not check(desk.route.screen=="reader" and desk.route.id==id,"back to "+id):return false
	var count:int=desk.route.pages.size()
	var saved:=Desk.Library.new(desk.lib.path)
	return check(desk.route.p==count-1 and control("Prev")!=null and not control("Next")
		and control("ReadPageNumber").text=="%d   /   %d"%[count,count]
		and same_place(desk.route.anchor,place) and saved.last_for("en" if desk.en else "zh")==id
		and same_place(saved.data.anchors[desk.edition_key(id)],place),"visible and saved end of "+id)

func check_interrupted_turn(id:String,place:Dictionary)->bool:
	await RenderingServer.frame_post_draw
	var before:=desk.lib.signature
	var start:=control("Prev").get_global_rect().get_center()
	var stop:=start+Vector2(320*desk.reading_direction(),-60)
	pointer(start)
	pointer(start,1)
	pointer(stop,0,true)
	if not check(desk.turning!=null and desk.turning.pending.p==desk.route.p-1,"held previous spread "+id):return false
	if not check(desk.checkpoint_for_quit() and desk.turning==null and desk.drag.is_empty(),"quit while holding "+id):return false
	pointer(stop,-1) # A later mouse-up must not commit if the host stays open.
	await process_frame
	if not check(desk.lib.signature==before,"no write on interrupted turn "+id):return false
	if not at_end(id,place):return false
	await reopen(desk.en,desk.lib.path)
	if not await click("Resume"):return false
	if not at_end(id,place):return false
	var penultimate:Dictionary=desk.route.pages[-2].anchor
	pointer(start)
	pointer(start,1)
	pointer(stop,0,true)
	pointer(stop,-1)
	if not check(desk.checkpoint_for_quit() and desk.turning==null,"quit after release "+id):return false
	await reopen(desk.en,desk.lib.path)
	if not await click("Resume"):return false
	return check(desk.route.id==id and desk.route.p==desk.route.pages.size()-2 and same_place(desk.route.anchor,penultimate),"accepted turn survives quit "+id)

func check_returning_reader(english:bool)->void:
	var path:="user://book-end-"+Desk.Library.uid()+".json"
	await reopen(english,path)
	desk.read_book("003")
	if not await click("ReadContents"):return
	if not await click("BookEnd"):return
	var last:Dictionary=desk.route.anchor.duplicate()
	if not at_end("003",last):return
	var original_count:int=desk.route.pages.size()
	var unchanged:=desk.lib.signature
	for tab:String in ["ReadTools","ReadBookmark"]:
		if not await click(tab):return
		check(same_place(desk.route.anchor,last),tab+" retains the exact place")
		desk.request_close()
		check(desk.lib.signature==unchanged,"looking at "+tab+" keeps the saved place")
	for id:String in ["003","S06"]:
		var note:={"kind":"note","id":id,"body":"1","quote":"","anchor":desk.anchor_at(id,0)}
		if not check(desk.lib.store("marks","nested",note),"seed a note in "+id):return
		for item:String in ["ReadTools","ViewNotes","Item0","ReturnToMark"]:
			if not await click(item):return
		if not check(desk.route.id==id and desk.route.p==0,"note opens its own page "+id):return
		if id=="S06":
			if not await click("Larger"):return
		for screen:String in ["note","list","tools"]:
			desk.request_close()
			if not check(desk.route.screen==screen,"back through "+screen):return
		var count:int=desk.history.back().pages.size()
		if id=="S06":
			check(count>original_count and control("PageNumber").placeholder_text=="1–%d"%count,"page field reflects new type size")
			check(desk.lib.last_for("en" if english else "zh")==id,"keep second title until first book is visible")
		desk.request_close()
		if not at_end("003",last):return
		check(count==desk.route.pages.size(),"tools and printed page count agree")
	check(same_place(desk.saved_place("S06"),desk.anchor_at("S06",0)),"second book keeps its own place")
	check(not desk.lib.data.seen.has("turn"),"returning via notes does not teach page turns")
	desk.request_close()
	if not check(desk.route.screen=="counter","put book back after a note"):return
	await reopen(english,path)
	if not await click("Resume"):return
	if not at_end("003",last):return
	await capture(("en-" if english else "zh-")+"last")
	if not await check_interrupted_turn("003",last):return
	# A stale profile must not overwrite a newer visit or trap the reader.
	desk.reader_tools()
	desk.read_book("S06")
	var newer:=Desk.Library.new(path)
	if not check(newer.store("seen","probe",true),"concurrent library change"):return
	desk.request_close()
	desk.request_close()
	check(desk.route.screen=="reader" and is_instance_valid(desk.alert),"failed restore is visible")
	check(Desk.Library.new(path).signature==newer.signature,"newer profile survives")
	desk.request_close()
	check(desk.route.screen=="counter","save failure allows leaving")
	if english:return
	await reopen(false,path)
	desk.read_book("040")
	if not await click("ReadContents"):return
	if not await click("BookEnd"):return
	var leaf:Dictionary=desk.route.anchor.duplicate()
	if not at_end("040",leaf):return
	if not check(control("Imprint64")!=null and not control("Imprint65"),"one remaining leaf on last spread"):return
	await check_interrupted_turn("040",leaf)

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	for english:bool in [false,true]:
		root.size=Vector2i(1280,720) if not english else Vector2i(1600,900)
		await exercise(english)
		if errors.is_empty():await check_returning_reader(english)
		print("RETURN_LANGUAGE ",english," cumulative=",checks," failures=",errors)
		if not errors.is_empty():break
	if desk:desk.queue_free()
	await process_frame
	print("BOOK_RETURN ",checks," failures=",errors)
	quit(0 if errors.is_empty() else 1)

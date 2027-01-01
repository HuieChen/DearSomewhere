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

func click(id:String)->bool:
	await RenderingServer.frame_post_draw
	var item:=control(id)
	if not check(is_instance_valid(item) and item.is_visible_in_tree(),"control "+id):return false
	var point:=item.get_global_rect().get_center()
	var move:=InputEventMouseMotion.new()
	move.position=point
	move.global_position=point
	root.push_input(move,true)
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=point
		event.global_position=point
		event.pressed=down
		event.button_index=MOUSE_BUTTON_LEFT
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)
		await process_frame
	await process_frame
	return true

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

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	for english:bool in [false,true]:
		root.size=Vector2i(1280,720) if not english else Vector2i(1600,900)
		await exercise(english)
		print("RETURN_LANGUAGE ",english," cumulative=",checks," failures=",errors)
		if not errors.is_empty():break
	if desk:desk.queue_free()
	await process_frame
	print("BOOK_RETURN ",checks," failures=",errors)
	quit(0 if errors.is_empty() else 1)

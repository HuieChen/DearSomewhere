extends "res://tests/sharing_desk.gd"
## At the real desk: fast click-through vs. browsing, reopening and packing in reverse.
## Only the morning/next day is staged. The same player's manifest persists across days.
const Hands = preload("res://tests/sharing_gestures.gd")
class Room extends Counter:
	var view := "post_office_room"
	func _tr(zh: String, en: String) -> String:
		return en if preferences.values.language=="en" else zh
	func _clear_save_problem() -> void:
		pass

class Handoff extends "res://scripts/campaign/five_day_campaign.gd":
	# Keep the real dialogue, journal, state and saves; the street isn't mounted here.
	func mount(_spread: bool=false) -> void:
		pass
	func _show_pile(_loupe: bool=false, _letter: String="") -> void:
		pass

var post: Handoff
var reader_route := false
var note_text := ""
var visits := []
var gestures := 0

func _initialize() -> void:
	_walk.call_deferred()

func _shot(tag: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	check(shot.save_jpg(out.path_join(tag+".jpg"), .94)==OK, "snapshot "+tag)

func _hit(id: String) -> bool:
	var b := desk.row.get_node_or_null(id) as Button
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
		check(false,"not reachable "+id)
		return false
	gestures += 1
	var point := b.get_global_transform_with_canvas() * (b.size * .5)
	var before := game.recorded.size()
	await Hands._gesture(self, point, point)
	if game.recorded.size() == before:
		visits.append("quiet "+id)
	return true

func _move_over(point: Vector2) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=point
	event.global_position=point
	event.relative=Vector2(2,1)
	root.push_input(event,true)

func _hover(id: String) -> void:
	var b := desk.row.get_node(id) as Button
	var art := b.get_child(0) as Control
	var fixed := b.get_global_rect()
	for i in 10:
		_move_over(Vector2(50+i,100))
		await process_frame
	var before := art.position
	var highest := before.y
	for i in 12:
		_move_over(fixed.get_center()+Vector2(2*i,i))
		highest=minf(highest,art.position.y)
		await process_frame
	print("HOVER ",before.y," to ",highest," fixed=",b.get_global_rect()==fixed)
	check(highest<before.y-5.0 and b.get_global_rect()==fixed,"hover lifts artwork only")
	for i in 12:
		_move_over(Vector2(38+i,260))
		await process_frame
	check(art.position.is_equal_approx(before),"leaving restores the carton")

func _open() -> void:
	desk=Desk.new()
	Desk.UI.place(desk,game,Rect2(0,0,1600,900))
	desk.setup(game,"office","")
	await process_frame

func _read_back() -> bool:
	var again := State.new()
	again.path=letter.path
	if not again.load_journey():
		check(false,"reopen: "+again.last_error)
		return false
	check(not again.recovered_backup,"no backup needed")
	game.remove_child(desk)
	desk.queue_free()
	letter=again
	game.campaign.journey=again
	post.journey=again
	await _open()
	return true

func _home_check(day: int, expected: String) -> void:
	var goal := post._tray_task(true)
	var line := post._tray_task(false)
	var primary:=desk.row.get_node_or_null("SharingDispatch") as Button
	if expected=="SharingDispatch":
		check("清单" in goal or "list" in goal,"list only after the last box closes")
		check("清单" in line or "list" in line,"review before mailing")
		check(primary!=null,"packing list is on the counter")
	else:
		check(primary==null,"the open boxes do not need a third start button")
		var place:="Sharing tray" if desk.english else "分享周托盘"
		check(goal.begins_with(place+"\n"),"actual location on the slip")
		var remaining:String=expected.trim_prefix("Pack")
		var pending:Array=Week.TASKS[day].filter(func(p):return p not in desk.w.done)
		check(remaining in pending and not line.is_empty(),"only unfinished mail on the slip")
		if pending.size()==1:
			check(goal.get_slice("\n",1) in line,"same remaining object on both slips")
		var routing:=desk.row.find_child("RoutingNote",true,false) as RichTextLabel
		if routing:check(not routing.get_v_scroll_bar().visible,"whole routing slip fits")
		if day==2:
			var wording:=routing.get_parsed_text() if routing else ""
			var sender:="Star South" if desk.english else "南星"
			check(sender in wording and "cici" in wording,"both senders on the slip match the two parcels")
			check("薯条" not in wording and "fries" not in wording,"no unrelated kitchen errand beside the supplies")
	var close := desk.row.get_node("CloseSharing") as Button
	var focus := root.gui_get_focus_owner()
	var name_seen := str(focus.name) if focus else "-"
	print("TRAY ",day," ",expected," actual=",name_seen," slip=",goal.replace("\n"," "))
	check(name_seen==expected,"day %d, next control %s"%[day,expected])
	check(not close.get_theme_stylebox("normal") is StyleBoxEmpty,"visible close tab")
	for id:String in Week.TASKS[day]:
		check("✓" not in desk.row.get_node("Pack"+id).text,"the tied box is the indicator")
	for node in desk.row.get_children():
		if node is Button and not node.text.is_empty():
			var width: float=node.size.x-node.get_theme_stylebox("normal").get_minimum_size().x
			var pixels: float=node.get_theme_font("font").get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
			check(pixels<=width+1,"caption fits "+node.name+" "+node.text)

func _note(enclose: bool, first: bool) -> void:
	await _hit("SharingWrite")
	if first:
		check(desk.typing.text.is_empty(),"new slip is blank")
		desk.typing.insert_text_at_caret(note_text)
	else:
		check(desk.typing.text==note_text,"return to my words")
	await _hit("EncloseNote" if enclose else "CloseSharing")
	var w: Dictionary=letter.state.sharing_week
	check(w.note==note_text and w.post_note==enclose,"only enclose on request")
	var title: String=desk.row.get_node("SharingWrite").text
	print("NOTE ",desk.day," enclosed=",enclose," ",title)
	check(("随箱" in title or "parcel" in title) if enclose else ("草稿" in title or "draft" in title),"draft and attachment look different")
	await _shot("day%d-"%desk.day+("enclosed" if enclose else "draft"))

func _fifth_morning() -> void:
	# A signed lot and a returned lot still qualify. Only a completely
	# unreceived week needs the recovery route.
	var w: Dictionary=letter.state.sharing_week
	letter.state.briefings.erase("5")
	var regular: Array=post._counter_exchange(5)
	check("阅读室" in regular[0].zh and "reading room" in regular[0].en,"public reply")
	w.ledger["1"].returned=true
	check(post._counter_exchange(5)==regular,"one return does not cancel every delivery")
	for lot: Dictionary in w.ledger.values():lot.returned=true
	var withheld: Array=post._counter_exchange(5)
	check("底单" in withheld[0].zh and "receipts" in withheld[0].en,"ask for receipts first")
	check(regular.size()==2 and withheld[1]==regular[1] and "南星" in withheld[1].zh,"separate call retained")
	check(post._finish_briefing(false,true),"remember the actual exchange")
	check(letter.retry_sharing_delivery(),"recover the existing manifest")
	check(post._morning_words(5)==withheld,"no retrospective rewrite after retry")
	check(not letter.sharing_waiting(),"reply now available")

func check_label(slip:Button,code:String)->bool:
	check(slip!=null and slip.get_meta("parcel","")==code,"actual on-round item "+code)
	if slip==null:return false
	var room:=Week.common_room(code)
	check(not room.is_empty() and Week.ROOM_LABELS[room][int(desk.english)] in slip.accessibility_name,"same destination at the counter "+code)
	for tag in slip.find_children("*","Label",true,false):
		check(tag.get_line_count()<=tag.max_lines_visible or tag.max_lines_visible<0,"desk label fits "+tag.text)
	return true

func _play(day: int) -> bool:
	letter.state.day=day
	letter.state.briefings={str(day):true}
	if day==1:
		await _open()
		check(desk.row.has_node("BackToMail") and not desk.row.has_node("SharingDispatch"),"notice before the first delivery")
		check(not desk.w.seen.has("counter_1") and desk.w.offered.is_empty(),"reading is not receiving")
		await _shot("notice")
		var posting := desk.row.find_child("CollectionNotice",true,false) as RichTextLabel
		var copy := posting.get_parsed_text()
		check(("post office" in copy and "Thursday" in copy) if desk.english else ("邮局柜台" in copy and "周四" in copy),"a real place and weekday for drop-off")
		check("food truck" not in copy.to_lower() and "餐车" not in copy and "Day 4" not in copy and "第四天" not in copy,"no food-truck errand or numbered day on the notice")
		check(desk.message.text.is_empty() and not posting.get_v_scroll_bar().visible and posting.get_content_height()<=posting.size.y,"notice has no extra errand and fits at first sight")
		game.remove_child(desk)
		desk.queue_free()
		letter.state.events.mayor.step=letter.event("mayor").steps.size()
		letter.state.events.mayor.done=true
	if day==5:_fifth_morning()
	await _open()
	await _shot("day%d"%day)
	if day==1:
		var notice := desk.row.find_child("CollectionNotice",true,false) as RichTextLabel
		print("NOTICE ",notice.get_content_height()," in ",notice.size.y)
		check(not notice.get_v_scroll_bar().visible,"whole notice fits")
	if day==5:
		check(not desk.row.has_node("SharingDispatch"),"no automatic fifth parcel")
		var credits:=Week.credited(desk.w)
		check(letter.open_sharing_reply(),"reply from received parcels")
		var reply: Dictionary=letter.state.sharing_week.reply.duplicate(true)
		desk.w=letter.state.sharing_week.duplicate(true)
		await _note(false,true)
		check(not desk.row.has_node("SharingDispatch"),"draft alone cannot be sent")
		await _note(true,false)
		check(root.gui_get_focus_owner()==desk.row.get_node("SharingDispatch"),"review after enclosing")
		await _hit("SharingDispatch")
		await _hit("SealSharingParcel")
		await _shot("next-post")
		check(("next" in desk.message.text if desk.english else "下一班" in desk.message.text),"the fifth-day note waits for the next post")
		check(letter.state.sharing_week.reply==reply and Week.credited(desk.w)==credits,"no reply rewritten after fifth-day post")
		return true
	check(desk.row.find_child("OnTheRound",true,false)==null,"no false collection before accepting")
	if reader_route:
		# Try the two parcels a hurried player may leave behind. Previewing
		# or reading the label never accepts somebody else's item.
		if day==2:
			desk.w.seen["later_G18"]=true
			desk._home()
			check(desk.row.find_child("OnTheRound",true,false)==null,"saying later is not a collection")
		else:
			var code:String=["","G03","","G06","G08"][day]
			var site:String=["","market","","record_store","chess_stall"][day]
			check(Week.pick(desk.w,code,site,day),"entrusted "+code)
			var before:=desk.w.duplicate(true)
			desk._home()
			await _shot("kept%d"%day)
			var slip:=desk.row.find_child("OnTheRound",true,false) as Button
			if not check_label(slip,code):return false
			check(before==desk.w and not desk.w.bag.has(code),"showing a parcel does not transfer ownership")
			var middle:=slip.get_global_transform_with_canvas()*(slip.size*.5)
			await Hands._gesture(self,middle,middle)
			check(desk.view=="deposits" and desk.key==code,"the object opens the correct sender's note")
			await _hit("BackToTray")
	var jobs: Array=Week.TASKS[day].duplicate()
	_home_check(day,"Pack"+jobs[0])
	if day==1:
		await _hover("Pick"+jobs[1])
		if "--probe" in OS.get_cmdline_user_args():return false
	if reader_route:
		if day==1:
			await _hit("SharingDeposits")
			await _hit("NextDonation")
			await _hit("BackToTray")
			await _note(false,true)
			if not await _read_back():return false
			check(not desk.w.post_note and desk.w.note==note_text,"reloaded note stays private")
		if day==2:await _note(true,false)
		if day==3:
			await _hit("SharingWrite")
			var n: Label=desk.row.find_child("NoteCount",true,false)
			await _hit("SimpleNote")
			check(n.text==str(desk.typing.text.length())+" / 420","card length updated")
			await _hit("DiscardChanges")
			check(desk.w.note.is_empty(),"discarded sample")
		jobs.reverse()
	var i:=0
	for job: String in jobs:
		if not await _hit(("Pick" if reader_route else "Pack")+job):return false
		check(desk.key==job and desk.view=="packing","opened "+job)
		if desk.view!="packing":return false
		if day==1 and i==0:
			await _hit("SharingReady")
			check(desk.view=="packing" and not desk.w.done.has(job),"early finish keeps the work")
			await _shot("early")
		if reader_route:
			if not await Hands.solve(desk.table, job):
				await _shot("blocked-"+job)
				check(false,"unassisted "+job)
				return false
		else:
			await _hit("SharingHelp")
		await _hit("SharingReady")
		var sealed_by:=Time.get_ticks_msec()+5000
		while desk.sealing and Time.get_ticks_msec()<sealed_by:await process_frame
		if desk.sealing or desk.view!="home" or not desk.w.done.has(job):
			check(false,"unfinished "+job)
			await _shot("unfinished-"+job)
			return false
		i+=1
		if i==1:
			_home_check(day,"Pack"+jobs[1])
			await _shot("half%d"%day)
			if day==1:
				if not await _read_back():return false
				_home_check(day,"Pack"+jobs[1])
	_home_check(day,"SharingDispatch")
	await _shot("tied%d"%day)
	await _hit("SharingDispatch")
	check(desk.view=="confirm" and not desk.w.ledger.has(str(day)),"review before sending")
	if day<=2:
		await _shot("review%d"%day)
		await _hit("CloseSharing")
		check(desk.view=="home" and not desk.w.ledger.has(str(day)),"cancel review")
		await _hit("SharingDispatch")
	var marks:=game.recorded.count("stamp")
	await _hit("SealSharingParcel")
	check(game.recorded.count("stamp")==marks+1,"one stamp after send")
	check(desk.w.ledger[str(day)].note==(note_text if day==2 and reader_route else ""),"only enclosed words leave")
	check(("mail van" in desk.message.text if desk.english else "邮车" in desk.message.text) and desk.row.find_child("PostalManifest",true,false)!=null,"collection slip before recipient confirmation")
	check(not desk.w.ledger[str(day)].get("delivered_at",0),"the van has it, the recipient has not signed")
	if day==1 or day==3:await _shot("posted%d"%day)
	check(Week.receive(letter.state.sharing_week,day) and letter.save(),"next morning receipt")
	return true

func _walk() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if not out.is_absolute_path() or out.contains("://") or AudioServer.get_driver_name()!="Dummy" or FileAccess.file_exists(out.path_join("desk.json")):
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720) if "--wide" in args else Vector2i(960,540)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	reader_route="--browse" in args
	letter=State.new()
	letter.path=out.path_join("desk.json")
	check(letter.new_journey(),"start")
	game=Room.new()
	post=Handoff.new()
	post.host=game
	post.journey=letter
	post.process_mode=Node.PROCESS_MODE_DISABLED
	game.add_child(post)
	root.add_child(game)
	game.sound=game
	game.size=Vector2(1600,900)
	game.campaign={"journey":letter}
	if "--english" in args:game.preferences.values.language="en"
	note_text="The corner of page six was folded when I got it." if "--english" in args else "我拿到书的时候，第六页就折了个角。"
	for day in range(1,6):
		if not await _play(day):break
		game.remove_child(desk)
		desk.queue_free()
		await process_frame
	print("GESTURES ",gestures," QUIET ",visits," SOUNDS ",game.recorded.slice(0,20))
	print("TRAY_RUN ",passed,"/",errors)
	game.queue_free()
	await process_frame
	quit(int(errors>0))

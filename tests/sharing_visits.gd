extends SceneTree
## Exercises the real visit menu in a temporary scene, with an in-memory
## campaign and a deliberately failing commit. No user files or native input.
const Week = preload("res://scripts/sharing/week.gd")
const Visits = preload("res://scripts/sharing/visits.gd")

class Journey:
	extends RefCounted
	var state := {"day":1, "minute":540, "briefings":{}, "sharing_week":Week.fresh(),
		"events":{"food_application":{"step":3}}}
	var reject := false
	var writes := 0
	var step := {}

	func current_step() -> Dictionary:
		return step

	func token() -> String:
		return "courier:1"

	func commit_sharing(draft: Dictionary) -> bool:
		if reject:
			return false
		state.sharing_week = draft
		writes += 1
		return true

class Walker:
	extends Control
	var walking := false
	var velocity := Vector2.ZERO

class Reader:
	extends Control
	var route := {"screen":"browse","id":"book-a"}
	var lib := {"data":{"last":"book-a"}}
	var canvas := Control.new()

	func _ready() -> void:
		name = "SolmereBooks"
		add_child(canvas)
		var page := Label.new()
		page.name = "ReadPageNumber"
		canvas.add_child(page)

class Line:
	extends Control
	var failed := false
	var completed := false

	func set_line_immediately(_speaker: String, _text: String) -> void:
		failed = true

	func finish() -> void:
		completed = true

class Preferences:
	extends RefCounted
	var values := {"language":"zh"}

	func text_rate() -> float:
		return 40.0

class SilentBus:
	extends Node
	var muted := true

	func dialogue_feedback(_kind: String) -> void:
		pass

class Host:
	extends Control
	var stage := Control.new()
	var walker := Walker.new()
	var modal: Control
	var view := "world"
	var busy := false
	var _modal_dismissing_id := 0
	var preferences := Preferences.new()
	var sound := SilentBus.new()
	var warning := ""

	func _ready() -> void:
		size = Vector2(1600,900)
		add_child(sound)
		add_child(stage)
		stage.size = size
		stage.add_child(walker)

	func _overlay(_block: bool, _dim: float, _keep: bool) -> Control:
		modal = Control.new()
		add_child(modal)
		modal.size = size
		return modal

	func _close() -> void:
		if modal:
			remove_child(modal)
			modal.queue_free()
		modal = null

	func _dismiss_modal(_animate: bool) -> void:
		_close()

	func _hide_courier_for_closeup() -> void:
		walker.walking = false

	func _show_save_problem(text: String) -> void:
		warning = text

	func _clear_save_problem() -> void:
		warning = ""

	func _tr(zh: String, en: String) -> String:
		return en if preferences.values.language == "en" else zh

	func resident_portrait(_key: String, _actor: String) -> Control:
		return walker

class Controller:
	extends Node
	const EN_SPEAKERS := {"咸鱼":"Saltfish","夏透明":"Xia"}
	const ACTORS := {}
	var host := Host.new()
	var journey := Journey.new()
	var stop := "statue"
	var got_book := ""
	var visitors := []
	var open_for_business := true
	var checkout := false
	var stall := false
	var theo_x := 3370.0

	func _ready() -> void:
		add_child(host)

	func active() -> bool:
		return true

	func at(place: String) -> bool:
		return place == stop

	func _wednesday_stall() -> bool:
		return stall

	func _artist_unknown() -> bool:
		return false

	func chess_guest() -> String:
		return ""

	func resident_present(person: String) -> bool:
		return person in visitors

	func shop_open(_place: String) -> bool:
		return open_for_business

	func theo_at_counter() -> bool:
		return checkout

	func _anchor(_place: String) -> float:
		return 3360.0

	func resident_foot(_actor: String) -> Vector2:
		return Vector2(theo_x,850.0)

	func open_sharing_book(key: String) -> void:
		got_book = key

	func _dialogue_pages(turns: Array, lang: String) -> Array:
		var flow := preload("res://scripts/campaign/five_day_campaign.gd").new()
		var pages: Array = flow._dialogue_pages(turns,lang)
		flow.free()
		return pages

var failed: Array[String] = []
var passed := 0

func check(ok: bool, reason: String) -> void:
	if ok:
		passed += 1
		return
	failed.append(reason)
	print("VISIT_FAIL ",reason)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for language: String in ["zh","en"]:
		var c := Controller.new()
		root.add_child(c)
		c.host.preferences.values.language = language
		await _on_round(language)
		_reach(c,language)
		_customers(c)
		_books(c)
		_dialogue(c)
		await _lookout(c)
		await _maya(c)
		await _check_south(c, language)
		c.free()
		await process_frame
	print("SHARING_VISITS passed=",passed," failed=",failed.size())
	quit(0 if failed.is_empty() else 1)

func _check_south(c: Controller, language: String) -> void:
	var scene := Control.new()
	c.add_child(scene)
	var leaf := Control.new()
	leaf.name = "DialogueLeaf"
	scene.add_child(leaf)
	Visits._star_south(scene)
	var south: TextureRect = scene.get_node("StarSouth")
	var first := south.texture
	check(first != null and south.get_index()<leaf.get_index(), "South stands behind the text")
	if language == "zh":
		await create_timer(1.46).timeout
		check(south.texture != null and first != south.texture, "the expression changes with the visit")
		check(absf(south.position.y - 304.0)<0.1, "South settles after the step")
	scene.queue_free()
	await process_frame
	if language == "en":
		await create_timer(1.07).timeout
		check(not is_instance_valid(south), "leaving before the step releases the portrait")

func _reach(c: Controller, language: String) -> void:
	var h := c.host
	var j := c.journey
	var s: Dictionary = j.state
	Visits.refresh(c)
	check(not h.stage.has_node("SharingVisit"),"no offer before the morning briefing")
	s.briefings = {"1":true,"2":true,"3":true,"4":true,"5":true}
	Visits.refresh(c)
	var tab := h.stage.get_node_or_null("SharingVisit") as Button
	if not tab:
		check(false,"missing shore tab")
		return
	check(tab.text == ("潮线旁" if language == "zh" else "Tide line"),"localized coastal label")
	h.walker.walking = true
	tab.pressed.emit()
	check(h.modal == null,"motion between press and activation")
	Visits.refresh(c)
	check(not tab.visible,"no prompt while moving")
	h.walker.walking = false
	Visits.refresh(c)
	c.stop = "market"
	tab.pressed.emit()
	check(not h.modal,"stale prompt cannot open a different place")
	c.stop = "statue"
	tab.pressed.emit()
	if not h.modal or not h.modal.has_node("VisitSlip/Visit_C01"):
		check(false,"no shell in actual menu")
		return
	var shell := h.modal.get_node("VisitSlip/Visit_C01") as Button
	h._modal_dismissing_id = 1
	shell.pressed.emit()
	check(j.writes == 0,"old click during close")
	h._modal_dismissing_id = 0
	j.reject = true
	shell.pressed.emit()
	check(s.sharing_week.bag.is_empty() and not shell.disabled,"failed write leaves shell in place")
	check(not h.modal.get_node("VisitSlip/VisitReceipt").text.is_empty(),"failure is visible")
	check(not h.modal.has_node("BagReceipt"),"nothing awarded before confirmation")
	j.reject = false
	shell.pressed.emit()
	shell.pressed.emit()
	check(s.sharing_week.bag.has("C01") and shell.disabled and j.writes == 1,"retry takes one shell")
	check(h.modal.has_node("BagReceipt") and not h.modal.has_node("TrayReceipt"),"personal item beside bag")
	h.modal.get_node("VisitSlip/Visit_C02").pressed.emit()
	check(h.modal.get_node("BagReceipt").get_meta("total") == 2,"a single receipt for quick pickups")
	h.modal.get_node("BagReceipt").pressed.emit()
	check(h.modal.get_node("BagReceipt").get_meta("preview") == 0 and j.writes == 2,"opening a picture does not take a second shell")
	h._close()
	Visits.refresh(c)
	tab.pressed.emit()
	check(not h.modal.has_node("VisitSlip/Visit_C01"),"no second shell on return")
	h._close()
	for scene_name: String in ["post_office_room","postal_loft","post_office_gate","title"]:
		h.view = scene_name
		Visits.refresh(c)
		check(not tab.visible,"no outside invitation in " + scene_name)
	h.view = "world"
	s.town_visit = true
	Visits.refresh(c)
	check(not tab.visible,"free town does not grant story items")
	s.erase("town_visit")
	c.stop = "market"
	Visits.refresh(c)
	tab.pressed.emit()
	check(not h.modal.has_node("VisitSlip/Visit_N07"),"absent donor cannot speak")
	h.modal.get_node("VisitSlip/Visit_G03").pressed.emit()
	check(s.sharing_week.offered.get("G03") == "market" and not s.sharing_week.seen.has("N07"),"signed handoff without fictitious conversation")
	check(h.modal.has_node("TrayReceipt") and not h.modal.has_node("BagReceipt"),"donated cans go to the tray")
	h._close()
	Visits.refresh(c)
	check(not tab.visible,"nothing left at this stall")

func _customers(c: Controller) -> void:
	var s: Dictionary = c.journey.state
	var w: Dictionary = s.sharing_week
	check(Visits._ticket(c,"N33")[2] == "board_game" and Visits._ticket(c,"G08")[2] == "board_game","Arthur hands over the boxed board game")
	check(Visits._ticket(c,"N34")[2] == "fries" and Week.Gifts.data.G10.items.has("fries"),"Siri recalls the food donation")
	c.stop = "food_truck"
	s.day = 2
	s.minute = 650
	c.visitors = ["chef"]
	check("N31" in Visits._choices(c,c.stop) and "N32" not in Visits._choices(c,c.stop),"Siri before chef")
	s.events.food_application.step = 1
	check("N31" not in Visits._choices(c,c.stop),"no comment before receiving the food")
	s.events.food_application.step = 3
	w.seen.N31 = true
	var after: Array = Visits._choices(c,c.stop)
	check("N32" in after and "G10" not in after and "G11" not in after,"not the discarded batch")
	w.seen.N32 = true
	check("G10" in Visits._choices(c,c.stop) and "G11" in Visits._choices(c,c.stop),"new batch offered")
	c.open_for_business = false
	check("G10" not in Visits._choices(c,c.stop) and "food" not in Visits._choices(c,c.stop),"counter closed")
	c.open_for_business = true
	c.stop = "bookstore"
	check("N05" not in Visits._choices(c,c.stop),"no return callback without day one")
	w.seen.N04 = true
	check(Visits._choices(c,c.stop) == ["N05"],"day off doorway only")
	s.minute = 720
	check(Visits._choices(c,c.stop).is_empty(),"no unscheduled afternoon visit")
	s.minute = 1200
	c.stop = "lookout"
	c.visitors = ["Naonao"]
	check("N10" not in Visits._choices(c,c.stop),"do not take Naonao away from Sea Steps")
	c.visitors = []
	w.ledger["2"] = {"extra":[]}
	check("N10" in Visits._choices(c,c.stop),"pink conversation after an early dispatch")
	w.ledger.erase("2")
	s.minute = 720
	s.day = 3
	c.stop = "community_center"
	check("G13" not in Visits._choices(c,c.stop),"no premature handoff from the stall")
	c.stall = true
	var options := Visits._choices(c,c.stop)
	check("N20" in options and "G13" in options,"Wednesday table follows Xia")
	c.journey.step = {"speaker":"夏透明","place":"tarot_shop"}
	check("N20" not in Visits._choices(c,c.stop),"respect real appointment")
	c.journey.step = {}
	Visits.refresh(c)
	c.host.stage.get_node("SharingVisit").pressed.emit()
	c.host.modal.get_node("VisitSlip/Visit_G13").pressed.emit()
	check(s.sharing_week.offered.get("G13") == "tarot_shop","one donation, same owner")
	c.host.modal.get_node("VisitSlip/Visit_C09").pressed.emit()
	check(c.host.modal.has_node("TrayReceipt") and c.host.modal.has_node("BagReceipt"),"two receipts at the same table, separate owners")
	c.host._close()
	c.stall = false

func _books(c: Controller) -> void:
	var host := c.host
	var s: Dictionary = c.journey.state
	host.view = "record_store"
	host.stage.set_meta("shop_actor","record_clerk")
	host.stage.set_meta("keeper_location","inside")
	s.day = 2
	check("records" not in Visits._choices(c,host.view),"record catalogue is not early")
	s.day = 3
	check("N15" in Visits._choices(c,host.view),"visit to the record clerk")
	Visits.refresh(c)
	host.stage.get_node("SharingVisit").pressed.emit()
	host.modal.get_node("VisitSlip/Visit_records").pressed.emit()
	check(c.got_book == "records","browse the catalogue on location")
	host._close()
	s.day = 4
	check("N17" not in Visits._choices(c,host.view),"do not claim a listening session")
	s.sharing_week.seen.played3 = true
	check("N17" in Visits._choices(c,host.view),"acknowledge yesterday’s listening")
	s.minute = 930
	check("N19" in Visits._choices(c,host.view),"Theo is still at the shop")
	c.theo_x = 6080.0
	check("N19" not in Visits._choices(c,host.view),"do not offer Theo at the shop while he is at the statue")
	c.theo_x = 3370.0
	s.minute = 720
	host.view = "bookstore"
	host.stage.set_meta("shop_actor","bookseller")
	s.day = 3
	var book := Reader.new()
	host.modal = book
	host.add_child(book)
	Visits.refresh(c)
	check(not s.sharing_week.seen.has("shelf"),"shelf alone does not mean reading")
	book.route.screen = "reader"
	book.lib.data.last = "wrong"
	Visits.refresh(c)
	check(not s.sharing_week.seen.has("shelf"),"profile from another book")
	book.lib.data.last = book.route.id
	book.canvas.hide()
	Visits.refresh(c)
	check(not s.sharing_week.seen.has("shelf"),"invisible page")
	var turns: Array = Week.Letters.data.chat.N06.turns
	check(Visits._lines("N06",s.sharing_week) == [turns[1]],"neutral Maya line")
	book.canvas.show()
	c.journey.reject = true
	Visits.refresh(c)
	check(not s.sharing_week.seen.has("shelf"),"failed write is not a book memory")
	c.journey.reject = false
	Visits.refresh(c)
	check(not s.sharing_week.seen.has("shelf"),"no save loop on a stationary page")
	book.canvas.get_node("ReadPageNumber").free()
	var page := Label.new()
	page.name = "ReadPageNumber"
	book.canvas.add_child(page)
	Visits.refresh(c)
	check(Visits._lines("N06",s.sharing_week) == [turns[0]],"Maya remembers a real page")
	check(host.warning.is_empty(),"new page retry clears its own save warning")
	var writes := c.journey.writes
	Visits.refresh(c)
	check(c.journey.writes == writes,"idempotent page observation")
	host._close()

func _dialogue(c: Controller) -> void:
	var h := c.host
	var j := c.journey
	var s: Dictionary = j.state
	s.day = 4
	var scene := Line.new()
	h.modal = scene
	h.add_child(scene)
	scene.set_meta("visit_page",0)
	var pages := [{"speaker":"Maya","text":"…"}]
	j.reject = true
	Visits._next(c,scene,"N06",pages)
	check(scene.failed and not scene.completed and not s.sharing_week.seen.has("N06"),"save failure keeps last page")
	j.reject = false
	var writes := j.writes
	Visits._next(c,scene,"N06",pages)
	check(s.sharing_week.seen.has("N06") and scene.completed and h.warning.is_empty(),"finish and clear stale save warning")
	Visits._next(c,scene,"N06",pages)
	check(j.writes == writes + 1 and s.minute == 720,"no repeated visit or clock cost")
	Visits._leave(c,scene)
	check(not h.modal,"visit returns to world")
	scene = Line.new()
	h.modal = scene
	h.add_child(scene)
	Visits._leave(c,scene)
	check(j.writes == writes + 1,"early close never marks a chat")

func _maya(c: Controller) -> void:
	var h := c.host
	var s: Dictionary = c.journey.state
	var w: Dictionary = s.sharing_week
	s.day = 5
	h.view = "bookstore"
	w.reply = {"parts":["R02"]}
	check("N35" not in Visits._choices(c,h.view),"no callback before actually reading the reply")
	w.seen.reply_read = true
	w.reply.parts = ["R04"]
	check("N35" not in Visits._choices(c,h.view),"the colour attachment is not a lending report")
	w.reply.parts = ["R02"]
	h.stage.set_meta("keeper_location","away")
	check("N35" not in Visits._choices(c,h.view),"Maya is absent")
	h.stage.set_meta("keeper_location","inside")
	check("N35" not in Week.local_choices(w,"post_office_room",5),"one meeting place")
	Visits.refresh(c)
	h.stage.get_node("SharingVisit").pressed.emit()
	if not h.modal or not h.modal.has_node("VisitSlip/Visit_N35"):
		check(false,"no fifth-day bookshop callback")
		return
	var turns := Visits._lines("N35",w)
	check(turns.size() == 3 and turns[0].speaker == "Maya" and turns[1].speaker == "Mossner" and turns[2].speaker == "Maya","both sides of the conversation")
	var book_button := h.modal.get_node("VisitSlip/Visit_N35") as Button
	check(not w.seen.has("N35"),"looking at the invitation is not hearing the news")
	book_button.pressed.emit()
	for speaker: String in ["Maya","Mossner","Maya"]:
		if not await _read_line(h,speaker):
			return
	await create_timer(0.25).timeout
	check(h.modal == null and s.sharing_week.seen.has("N35"),"return from full conversation")
	check("N35" not in Visits._choices(c,h.view),"do not repeat the bookshop news")

func _read_line(h: Host, speaker: String) -> bool:
	var scene := h.modal
	if not scene or scene.name != "SharingConversation":
		check(false,"lost visit scene for " + speaker)
		return false
	for attempt in 120:
		if not scene._entering and not scene._locked:
			break
		await process_frame
	check(scene.get_node("Speaker").text == speaker,"visible line attributed to " + speaker)
	check(scene._right_portrait != null and scene._right_portrait.texture != null,"real portrait for " + speaker)
	if scene.get_node("SpokenLine").visible_characters >= 0:
		scene._advance()
	scene._advance()
	return true

func _lookout(c: Controller) -> void:
	var h := c.host
	var s: Dictionary = c.journey.state
	h.view = "world"
	c.stop = "lookout"
	s.day = 4
	s.minute = 1185
	c.visitors = ["lookout"]
	Visits.refresh(c)
	h.stage.get_node("SharingVisit").pressed.emit()
	if not h.modal or not h.modal.has_node("VisitSlip/Visit_N23"):
		check(false,"missing evening visit")
		h._close()
		return
	h.modal.get_node("VisitSlip/Visit_N23").pressed.emit()
	if not await _read_line(h,h._tr("宇星晴","Yu Xingqing")):
		return
	await create_timer(0.54).timeout
	if not h.modal or not h.modal.has_node("LeaveLookout"):
		check(false,"no quiet pause")
		h._close()
		return
	check(not h.modal.get_node("SpokenLine").visible and s.minute == 1185,"no timers, replies or progress during pause")
	h.modal.get_node("LeaveLookout").pressed.emit()
	await create_timer(0.25).timeout
	check(h.modal == null and s.sharing_week.seen.has("N23"),"ordinary close returns to the lookout")

func _collect_frame(tag:String)->void:
	if DisplayServer.get_name()=="headless":return
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--qa-out="):
			var folder:=option.trim_prefix("--qa-out=")
			if not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder):return
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_jpg(folder.path_join(tag+".jpg"),.92)==OK,"capture "+tag)
			return

func _on_round(language:String)->void:
	var c:=Controller.new()
	root.add_child(c)
	var j:=c.journey
	var h:=c.host
	h.preferences.values.language=language
	c.stop="market"
	j.state.briefings={"1":true}
	j.state.events.mayor={"done":false}
	Visits.refresh(c)
	var tab:=h.stage.get_node("SharingVisit") as Button
	check(not tab.has_node("HandoffItem"),"ordinary post comes first")
	j.state.events.mayor.done=true
	h.busy=true
	Visits.refresh(c)
	check(not tab.visible,"no competing click during the handover")
	h.busy=false
	Visits.refresh(c)
	check(tab.has_node("HandoffItem") and not h.modal,"offer stays in the street")
	await process_frame
	var badge:Label=tab.get_node("HandoffItem/OutgoingCaption")
	check(tab.get_global_rect().encloses(badge.get_global_rect()),"caption on paper, not the sky")
	check(badge.text==("Six tins" if language=="en" else "六罐罐头"),"recognisable object instead of a job prompt")
	var ink:=badge.get_theme_font("font")
	var size:=badge.get_theme_font_size("font_size")
	for code:String in Visits.SHORT_LABELS:
		var name_on_tag:String=Visits.SHORT_LABELS[code][int(language=="en")]
		check(ink.get_string_size(name_on_tag,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=badge.size.x,"full tag "+name_on_tag)
	tab.pressed.emit()
	var sheet:=h.modal.get_node("VisitSlip")
	await process_frame
	var take:Button=sheet.get_node("Visit_G03")
	check(take.get_global_rect().encloses(take.get_node("Caption").get_global_rect()),"parcel description stays on the slip")
	var address:Label=sheet.get_node("ParcelAddress")
	check(Week.common_room("G18").is_empty(),"the hat and clips go to different shelves")
	check(Week.common_room("G03")=="pantry" and Week.common_room("G06")=="music","both shipments keep the same address")
	check(address.text==("Pantry" if language=="en" else "邻镇 · 食品箱"),"where the tins go")
	if sheet.has_node("OtherAtStop"):
		check(not address.get_global_rect().intersects(sheet.get_node("OtherAtStop").get_global_rect()),"label and conversation don't overlap")
	for code:String in Visits.SHORT_LABELS:
		var target:=Visits._address(code,int(language=="en"))
		check(address.get_theme_font("font").get_string_size(target,HORIZONTAL_ALIGNMENT_LEFT,-1,address.get_theme_font_size("font_size")).x<=address.size.x,"destination fits "+target)
	var sender:=take.get_node("Sender") as Label
	var caption_width:=sender.get_theme_font("font").get_string_size(sender.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sender.get_theme_font_size("font_size")).x
	check("BEETMAN" in sender.text and caption_width<=sender.size.x,"sender and handover fit the same line")
	check(sheet.get_node("VisitReceipt").text.contains("post office" if language=="en" else "邮局"),"the sender can take it to the counter instead")
	await _collect_frame(language+"-accept")
	var later:=sheet.get_node("LeaveForLater") as Button
	j.reject=true
	later.pressed.emit()
	check(not h.warning.is_empty() and j.state.sharing_week.seen.is_empty(),"decline write rolls back")
	j.reject=false
	later.pressed.emit()
	Visits.refresh(c)
	check(Week.valid(j.state.sharing_week,1) and j.state.sharing_week.offered.is_empty() and not tab.has_node("HandoffItem"),"decline keeps signed parcel available")
	tab.pressed.emit()
	var pick:=h.modal.get_node("VisitSlip/Visit_G03") as Button
	j.reject=true
	pick.pressed.emit()
	check(j.state.sharing_week.offered.is_empty() and not pick.disabled,"intake can be retried")
	j.reject=false
	pick.pressed.emit()
	pick.pressed.emit()
	await process_frame
	await create_timer(0.20).timeout
	await _collect_frame(language+"-stub")
	var stub:Control=h.modal.get_node("TrayReceipt")
	check(stub.find_child("Contents",true,false).text=="BEETMAN","short receipt names the sender")
	for part in ["Heading","Contents"]:
		check(stub.get_global_rect().encloses(stub.find_child(part,true,false).get_global_rect()),"receipt ink stays within paper "+part)
	var w:Dictionary=j.state.sharing_week
	check(j.writes==2 and w.offered=={"G03":"market"} and not w.seen.has("later_G03"),"second tap does not duplicate mail")
	check(Week.register_tray(w,1,["G01"]),"Mossner leaves his own parcel")
	w.drafts.P02=Week.Boxes.solution("P02")
	var loaded:Dictionary=JSON.parse_string(JSON.stringify(w))
	check(Week.valid(loaded,1) and not Week.pick(loaded,"G01","post_office_room",1),"one item cannot exist at two stops")
	check(Week.pick(loaded,"G02","bookstore",1),"Maya can still hand over her books")
	loaded.drafts.P01=Week.Boxes.solution("P01")
	loaded.done={"P01":true,"P02":true}
	check(Week.seal(loaded,1) and loaded.ledger["1"].via=={"G01":"office","G02":"bookstore","G03":"market"},"actual routes survive dispatch")
	check(Week.credited(loaded).is_empty(),"no reply for an unreceived box")
	check(Week.receive(loaded,1) and Week.credited(loaded).get("G03/corn")==2,"both cans arrive once")
	check(not Week.receive(loaded,1) and not Week.seal(loaded,1),"signature and dispatch are final")
	h._close()
	c.free()

extends SceneTree
## Isolated envelope, receipt and enclosure checks. No player profile is opened.
# Match the production dependency order even though this test only mounts the letter.
const Game=preload("res://scripts/rebuild/final_playable.gd")
const Reply=preload("res://scripts/sharing/reply.gd")
const Week=preload("res://scripts/sharing/week.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Loose=preload("res://scripts/campaign/loose_letter_pages.gd")
const Paper=preload("res://scripts/campaign/campaign_paper.gd")
const OUTSIDE=preload("res://data/campaign/inspection_pages.json")
const IN_HAND:=["return_card","castle","sky_drawing","gomoku_drawing","ribbon","outfit"]
const PRINTS:=["castle","sky_drawing","gomoku_drawing","ribbon","outfit","return_card"]
const CANARY:="private-[b]not for publication[/b]"
var passed:=0
var failed:=0

class PostOffice extends Control:
	const BAG_CHECKS:=["solmere:0"]
	var busy:=false
	var _modal_dismissing_id:=0
	var host:PostOffice
	var modal:Control
	var view:="post_office_room"
	var core:={"state":{"minute":540}}
	var preferences:={"values":{"language":"zh"}}
	var checkpoint:={}
	var sound:PostOffice
	var campaign:PostOffice
	var journey:PostOffice
	var state:Dictionary
	var english:=false
	var writes:=0
	var paper_writes:Array[Dictionary]=[]

	func _tr(zh:String,en:String) -> String:
		return en if english else zh

	func play(_cue:String,_db:=0.0) -> void:
		pass

	func commit_sharing(w:Dictionary) -> bool:
		state.sharing_week=w
		writes+=1
		return true

	func current_id()->String:return "solmere"
	func token(_id:String)->String:return "solmere:0"
	func may_extract(expected:String)->bool:return expected=="solmere:0"
	func work(_id:String)->Dictionary:return checkpoint

	func remember(id:String,field:String,value:Dictionary)->bool:
		if id!="solmere" or field!="answer":return false
		checkpoint=JSON.parse_string(JSON.stringify({"answer":value}))
		return true

	func remember_table(tree:SceneTree,id:String,expected:String,value:Dictionary,_exterior:bool,_examined:bool)->bool:
		var pending:=value.duplicate(true)
		await tree.process_frame
		var ok:=expected==token(id) and remember(id,"answer",pending)
		if ok:paper_writes.append(pending)
		return ok

func _initialize() -> void:
	_run.call_deferred()

func check(ok:bool,why:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(why)

func _post(personal:=false) -> Dictionary:
	var w:=Week.fresh()
	for d in range(1,5):
		for p:String in Week.TASKS[d]:
			w.done[p]=true
			w.drafts[p]=Week.Boxes.solution(p) if p in Week.Boxes.BOXES else Week.Papers.solution(p)
		if d==4 and personal:
			w.note=CANARY
			w.post_note=true
			for pair:Array in [["C01","shore"],["C02","shore"],["C03","shore"],["C07","workbench"],["C08","bookstore"],["C14","community_center"],["C12","lookout"]]:
				check(Week.pick(w,pair[0],pair[1],d) and Week.toggle(w,pair[0]),"select "+pair[0])
		check(Week.seal(w,d),"seal once "+str(d))
		check(not Week.seal(w,d),"no second seal "+str(d))
		check(Week.receive(w,d) and not Week.receive(w,d),"one receipt "+str(d))
	return w

func _compose(w:Dictionary) -> Dictionary:
	return Reply.compose(w,Week.credited(w))

func _only(groups:Array,day:=4) -> Dictionary:
	var w:=Week.fresh()
	var lot:={"delivery_id":"sharing/"+str(day),"sent_at":day,"delivered_at":day,"items":[],"note":""}
	for group:String in groups:
		for entry:Dictionary in Week.items(group,day):
			entry.delivered_at=day
			lot.items.append(entry)
	w.ledger[str(day)]=lot
	return w

func _check_contents() -> Dictionary:
	var empty:=_compose(Week.fresh())
	check(empty.zh==[Reply.Text.data.waiting[0]] and empty.en==[Reply.Text.data.waiting[1]],"no signed arrival")
	check(empty.parts.is_empty() and empty.attachments.is_empty(),"no gift or drawings credited")
	var w:=_post()
	var standard:=_compose(w)
	for n in range(1,21):check("R%02d"%n in standard.parts,"corresponding gift %d"%n)
	check(standard.parts.size()==20,"base letter without extras")
	var game:=_only(["G08"])
	check(Week.credited(game)=={"G08/board_game":1} and _compose(game).parts==["R10"],"one game, one reply about the dice and rules")
	game.ledger["4"].items[0].returned=true
	check("R10" not in _compose(game).parts,"no acknowledgement of a returned game")
	check(standard.attachments==PRINTS.slice(0,5),"only actual drawings")
	for lang:String in ["zh","en"]:
		var body: String="\n\n".join(standard[lang])
		var i:=int(lang=="en")
		check(body.begins_with(Reply.Text.data.opening[i]) and body.ends_with(Reply.Text.data.closing[i]),"author's opening and closing "+lang)
		for part:String in standard.parts:check(Reply.Text.data.parts[part][i] in body,"authored paragraph "+part+" "+lang)
	check(standard.zh.size()==standard.en.size(),"matching page turns")
	var early:=w.duplicate(true)
	early.ledger["4"].returned=true
	var posted:=_compose(early)
	check(Reply.Text.data.early[0] in posted.zh[0] and Reply.Text.data.early[1] in posted.en[0],"early deliveries only")
	check("R04" not in posted.parts and "ribbon" not in posted.attachments and "gomoku_drawing" not in posted.attachments,"returned day")
	check("卫生巾" in "".join(posted.zh) and "棉条" not in "".join(posted.zh) and "杯子" not in "".join(posted.zh),"only delivered types")
	var actual:=_post(true)
	var full:=_compose(actual)
	check(full.attachments==PRINTS,"six prints including reply card")
	check("R21" in full.parts and "R22" in full.parts and "R23" not in full.parts,"specific instead of generic")
	check("C07" in full.parts and "C08" in full.parts and full.parts.size()==25,"at most three personal details")
	check(not JSON.stringify(full).contains(CANARY),"no private words echoed")
	var saved:Dictionary=JSON.parse_string(JSON.stringify({"sharing_week":actual}))
	check(_compose(saved.sharing_week)==full,"same bilingual paragraph ordering after JSON")
	actual.reply=full
	check(Week.valid(actual,5),"a real manifest including reply validates")
	var reloaded:Dictionary=JSON.parse_string(JSON.stringify(actual))
	check(Week.valid(reloaded,5),"a reloaded manifest including reply validates")
	reloaded.ledger["4"].returned=true
	check(Reply.bundle({"sharing_week":reloaded})==full,"reread never regenerates")
	check(Reply.bundle({"town_visit":true,"sharing_week":actual}).is_empty(),"no story mail on a town visit")
	# Mixed receipts, including the small quantity changes that a simple
	# group-level test would miss.
	var partial:=w.duplicate(true)
	for day:String in partial.ledger:
		for obj:Dictionary in partial.ledger[day].items:
			match obj.item_id:
				"bread","badge2","portrait","food","novel","sword_base","toothbrush","hat":obj.returned=true
				"folded_chart":obj.recipient_id="wrong"
				"fashion":obj.delivered_at=5
				"purple_star":obj.donor_id="other"
				"corn":obj.delivered_at=0
	var r:=_compose(partial)
	for part:String in ["R01","R03","R05","R07","R09","R12","R15"]:check(part not in r.parts,"filtered "+part)
	check(r.attachments==["gomoku_drawing"],"no pictures from absent items")
	check("有一枚徽章" in "".join(r.zh) and "One badge" in "".join(r.en),"single badge")
	check("南星" not in "".join(r.zh) and "Star South" not in "".join(r.en),"no missing photo")
	check("toothbrush" not in "".join(r.en) and "毛巾" in "".join(r.zh),"only towels")
	check("The socks are" in "".join(r.en) and "帽子" not in "".join(r.zh),"hat absent")
	check("小玩具" in "".join(r.zh) and "borrowing shelf" not in "".join(r.en),"one of a pair")
	for id:String in Reply.Text.data.extras:
		var only:=_compose(_only([id]))
		check(id in only.parts and Reply.Text.data.extras[id][0] in "".join(only.zh),"single extra "+id)
	var note:=_only([])
	note.ledger["4"].note=CANARY
	var note_reply:=_compose(note)
	check(note_reply.parts==["R22"] and note_reply.attachments==["return_card"],"one answer to an enclosed note")
	check("纸条" in "".join(note_reply.zh) and "whoever" in "".join(note_reply.en) and CANARY not in JSON.stringify(note_reply),"no assumed postcard, signature or personal words")
	for id:String in ["C04","C05","C06","C10"]:
		var single:=_only([id])
		var answer:=_compose(single)
		var pair:Array=Reply.Text.data.card_replies[id]
		check(answer.attachments==["return_card"] and pair[0] in "".join(answer.zh) and pair[1] in "".join(answer.en),"the answer names only what arrived "+id)
		single.ledger["4"].items[0].returned=true
		check(_compose(single)==empty,"nothing for a returned "+id)
	var stationery:=_only(["C05","C06"])
	stationery.ledger["4"].note=CANARY
	check("夹板" not in "".join(_compose(stationery).zh),"paper, print and note are not three postcards")
	note.ledger["4"].delivered_at=5
	check(_compose(note)==empty,"late note")
	var earlier:=_only(["G02"],1)
	var before:=Week.credited(earlier)
	earlier.ledger["1"].delivery_id="sharing/4"
	check(Reply.compose(earlier,before)==empty,"misfiled receipt with stale credit")
	return actual

func _view(w:Dictionary,english:bool) -> void:
	var office:=PostOffice.new()
	office.english=english
	office.state={"sharing_week":w.duplicate(true)}
	office.sound=office
	office.campaign=office
	office.journey=office
	UI.place(office,root,Rect2(0,0,1600,900))
	var pages:Array=w.reply.en if english else w.reply.zh
	for well:Rect2 in [Rect2(-8,-145,780,740),Rect2(486,44,628,812)]:
		var stack:=Loose.new()
		UI.place(stack,office,Rect2(0,0,1600,900))
		stack.configure(pages,"solmere","thanks_sheet",english,1,&"Document",well)
		await process_frame
		for words:RichTextLabel in stack.documents:
			check(words.get_content_height()<=words.size.y+1 and not words.scroll_active,"no clipped reply ink "+str(well)+" "+str(english))
		var pocket:=Reply.new()
		UI.place(pocket,office,Rect2(1080,270,214,260))
		pocket.configure(office,office,stack,w.reply)
		check(pocket._drawings==IN_HAND and w.reply.attachments==PRINTS,"return card on top without reordering the saved bundle")
		if pocket._drawings!=IN_HAND:
			pocket.free()
			stack.free()
			continue
		pocket._open.pressed.emit()
		check(pocket.expanded(),"open print")
		for i in PRINTS.size():
			if i>0:pocket._right.pressed.emit()
			check(pocket._index==i and pocket._image.texture!=null,"inspect "+IN_HAND[i])
			if IN_HAND[i]=="ribbon":
				await pocket._motion.finished
				check(office.writes==1 and office.state.sharing_week.seen.has("ribbon"),"ribbon recorded after viewing")
		pocket._left.pressed.emit()
		check(pocket._index==PRINTS.size()-2,"turn back")
		var input:=InputEventKey.new()
		input.keycode=KEY_ESCAPE
		input.pressed=true
		pocket._input(input)
		check(not pocket.expanded() and stack.current==1,"return to the same leaf")
		await process_frame
		pocket._open.pressed.emit()
		check(pocket._index==PRINTS.size()-2,"reopen same enclosure")
		pocket._back.pressed.emit()
		pocket.free()
		stack.free()
		await process_frame
	office.free()

func _reopen(office:PostOffice)->Paper:
	if is_instance_valid(office.modal):office.modal.free()
	var letter:=Paper.new()
	office.modal=letter
	UI.place(letter,office,Rect2(0,0,1600,900))
	for item:Dictionary in preload("res://data/campaign/five_days.json").data.events:
		if item.id=="solmere":
			letter.configure(office,item.steps[0])
			break
	return letter

func _bookmark(posted:Dictionary,english:bool)->void:
	# Run the production paper and its page tweens. This tiny controller
	# round-trips each checkpoint through JSON without opening a profile.
	var office:=PostOffice.new()
	office.host=office
	office.campaign=office
	office.journey=office
	office.sound=office
	office.english=english
	office.preferences.values.language="en" if english else "zh"
	office.state={"sharing_week":posted.duplicate(true)}
	UI.place(office,root,Rect2(0,0,1600,900))
	var original:Dictionary=OUTSIDE.data["solmere:0"]
	var old:=original.duplicate(true)
	var outside:=Reply.inspection(office.state,original)
	check(original==old and Reply.inspection({},original)==old,"classic inspection unchanged")
	check(outside.question!=old.question and outside.pages[0].note!=old.pages[0].note,"the reading room authorises display")
	var pending:=Reply.inspection({"sharing_week":Week.fresh()},original)
	check(pending.question==["",""],"no finding before the town writes")
	var letter:=_reopen(office)
	var pocket:=letter.area.get_node_or_null("DrawOutLetter")
	check(pocket!=null and not is_instance_valid(letter.reading_stack),"real sealed pocket before receipt")
	if not pocket:
		office.free()
		return
	pocket.unsealed.emit()
	pocket.extracted.emit()
	check(letter.table_saving and not is_instance_valid(letter.reading_stack),"a fast pull waits for the flap save")
	var until:=Time.get_ticks_msec()+3000
	while (letter.table_saving or not is_instance_valid(letter.reading_stack)) and Time.get_ticks_msec()<until:
		await process_frame
		if office.paper_writes.size()<2:
			check(not is_instance_valid(letter.reading_stack),"no text before extraction is saved")
	check(not letter.table_saving and office.paper_writes.size()==2,"one write for the flap and one for extraction")
	if office.paper_writes.size()==2:
		var flap:=office.paper_writes[0]
		var drawn:=office.paper_writes[1]
		check(flap.get("flap_open",false) and not flap.get("extracted",false),"flap checkpoint keeps the paper inside")
		check(drawn.get("flap_open",false) and drawn.get("extracted",false),"both gestures stored before reading")
	var pile:=letter.reading_stack
	check(is_instance_valid(pile) and letter.answer.get("reply_seen",[])==[0],"only the first page has landed")
	if not is_instance_valid(pile) or pile.leaves.size()<3:
		office.free()
		return
	pile.turn(1)
	check(pile.lifted and letter.answer.reply_page==0,"a moving leaf is not a bookmark")
	pile.turn(-1)
	await pile.turn_motion.finished
	if pile.turn_motion and pile.turn_motion.is_running():await pile.turn_motion.finished
	check(not pile.lifted and pile.current==0 and letter.answer.reply_seen==[0],"an immediate reversal does not award a page")
	pile.turn(1)
	await pile.turn_motion.finished
	check(letter.answer.reply_seen==[0,1] and letter.answer.get("seen",[]).is_empty(),"a page cannot mark the inspection")
	check(letter.checkpoint_for_quit(),"bookmark saved")
	letter=_reopen(office)
	check(letter.reading_stack.current==1 and letter.answer.reply_seen.size()==2,"reopen at the last settled page")
	letter.area.get_node("EnclosureBack").pressed.emit()
	var desk:=letter.area.get_node("EvidenceDesk")
	check(letter.answer.reply_put_back and not letter.finish_button.visible,"putting away an unfinished reply does not post it")
	check(desk.finding==outside.pages[0].note[int(english)],"the envelope and notebook agree")
	desk.examined.emit()
	check(letter.table_saving,"inspection write in progress")
	letter.area.get_node("ReadEnclosedLetter").pressed.emit()
	await process_frame
	await process_frame
	check(is_instance_valid(letter.reading_stack) and letter.reading_stack.current==1,"resume pressed during the inspection save")
	if not is_instance_valid(letter.reading_stack):
		office.free()
		return
	letter.area.get_node("EnclosureBack").pressed.emit()
	check(letter.checkpoint_for_quit(),"envelope saved")
	letter=_reopen(office)
	check(letter.area.has_node("EvidenceDesk") and letter.area.get_node("EvidenceDesk").found,"reopen at the checked envelope")
	check(not letter.finish_button.visible,"the loupe alone cannot unlock posting")
	letter.area.get_node("ReadEnclosedLetter").pressed.emit()
	pile=letter.reading_stack
	for n in range(2,pile.leaves.size()):
		letter.area.get_node("EnclosureNext").pressed.emit()
		check(not letter.answer.get("reply_read",false),"not read before landing "+str(n))
		await pile.turn_motion.finished
		check(letter.answer.reply_page==n and letter.answer.reply_seen.size()==n+1,"one bookmark per leaf "+str(n))
	check(letter.answer.reply_read and letter.answer.seen==[0],"signature landed and inspection retained")
	letter.area.get_node("EnclosureBack").pressed.emit()
	check(letter.finish_button.visible and not letter.finish_button.disabled,"available to post")
	check(letter.checkpoint_for_quit(),"finished reply saved")
	letter=_reopen(office)
	check(letter.finish_button.visible and not letter.finish_button.disabled,"ready to post after reopening")
	letter.area.get_node("ReadEnclosedLetter").pressed.emit()
	check(letter.reading_stack.current==0 and letter.reply_drawings._drawings==IN_HAND,"reread the same reply and enclosures from the beginning")
	office.free()
	await process_frame

func _run() -> void:
	var posted:=_check_contents()
	await _view(posted,false)
	await _view(posted,true)
	await _bookmark(posted,false)
	await _bookmark(posted,true)
	await process_frame
	await process_frame
	print("SHARING_REPLY passed=%d failed=%d"%[passed,failed])
	quit(int(failed>0))

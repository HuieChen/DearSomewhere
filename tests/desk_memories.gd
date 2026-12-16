extends "res://tests/creative_workshops.gd"
## A staged replay of previously signed events, using copies of automated QA saves only.
const FIT:=1600.0/1440.0
var desk
var folio

func sit()->bool:
	await click_at(Vector2(426,635))
	await wait_for(.25)
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","writing chair opens"):return false
	desk=host.modal.desk
	folio=desk.ui.get_node("PrintedStock")
	return true

func leave()->void:
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	check(not is_instance_valid(host.modal),"one click leaves the workshop")

func pick(control:Control)->void:
	await click_at(control.get_global_rect().get_center()*FIT)

func piece_point(index:int)->Vector2:
	return (folio.get_transform()*folio.region_rect(index).get_center())*FIT

func check_old_slots()->void:
	var current:Dictionary=desk.state.draft
	var saved_radio:Dictionary=folio.data.cuts[4].duplicate(true)
	var saved_siri:Dictionary=folio.data.cuts[5].duplicate(true)
	for piece:Dictionary in [saved_radio,saved_siri]:
		piece.erase("postmark")
		piece.source=folio.data.id
	saved_radio.cut_index=3
	saved_siri.cut_index=4
	desk.state.draft={"cuts":{"on_my_round":[1,3,4]},"pieces":[{"data":saved_radio}],"scrap_drawer":[{"data":saved_siri}]}
	desk._align_postmarks(folio.data)
	check(saved_radio.cut_index==4 and saved_siri.cut_index==5,"four-stop letter and drawer keep the correct holes")
	desk._align_postmarks(folio.data)
	check(desk.draft().cuts.on_my_round==[1,4,5],"a second load does not shift the clipping again")
	desk.state.draft=current

func hover(index:int)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=root.get_final_transform()*piece_point(index)
	motion.global_position=motion.position
	send_input(motion)
	await process_frame
	await process_frame

func hear(who:String,interrupt:bool)->void:
	var c=host.campaign
	var turns:Array=c._round_conversation(who)
	if not check(turns.size()==(3 if c.journey.state.day==5 else 1),"follow-up is available to its resident"):return
	var key_id:String=c._news_key(who,turns[0].zh)
	c._talk({"speaker":c.ACTORS[who],"ambient":true,"casual":true,"news_key":key_id,"turns":turns},Callable(),true)
	await wait_for(.35)
	if interrupt:
		await key(KEY_ESCAPE)
		await wait_for(.25)
		check(not c.journey.state.get("heard_town_news",{}).has(key_id),"cancelled story leaves no later detail")
		return
	for i in 12:
		if not is_instance_valid(host.modal):break
		var button:=host.modal.find_child(host.modal.advance_name,true,false) as Control
		if not check(is_instance_valid(button),"continue optional conversation"):return
		await click_at(button.get_global_rect().get_center())
	check(not is_instance_valid(host.modal) and c.journey.state.get("heard_town_news",{}).has(key_id),"final line stores the visit")

func run()->void:
	if not OS.get_user_data_dir().contains("workshop-qa") or out.is_empty():
		quit(2)
		return
	var fixture:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-signed="):fixture=arg.trim_prefix("--qa-signed=")
	if not FileAccess.file_exists(fixture) or not FileAccess.file_exists(fixture.get_base_dir().path_join("posted.json")):
		quit(2)
		return
	var signed_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(fixture))
	var posted:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(fixture.get_base_dir().path_join("posted.json")))
	DirAccess.make_dir_recursive_absolute(out)
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.preferences.values.language="en" if english else "zh"
	host.preferences.values.text_speed="instant"
	host.core.save_path="user://qa/core.json"
	host.preferences.path="user://qa/preferences.json"
	host.core.new_game()
	host.busy=false
	var c=host.campaign
	var j=c.journey
	j.path="user://qa/round.json"
	j.new_journey()
	j.state.intro_seen=true
	host._post_office_room(1)
	await wait_for(.7)
	if not await sit():finish();return
	check(folio.data.id!="on_my_round","before signing, no souvenir page")
	await leave()
	var tokens:Array=c.ROUND_POSTMARKS
	check(tokens.size()==5,"one keepsake day for each day of the round")
	var expected:=[]
	var lang:=int(english)
	for i:int in tokens.size():
		var token:String=tokens[i]
		var id:=token.get_slice(":",0)
		var day:=int(j.event(id).day)
		check(day==i+1,"the story date matches the folio slot "+token)
		if day==4:root.size=Vector2i(1920,1080)
		if day==5:root.size=Vector2i(960,540)
		j.state.day=day
		j.state.events[id]=signed_data.events[id].duplicate(true)
		check(j.save() and j.load_journey(),"signed event reload "+token)
		check(token in c.round_postmarks() and token not in c.heard_round_visits(),"signature does not imply a visit "+token)
		if not await sit():finish();return
		var notes: Array=desk.Letters.ROUTE_NOTES[token]
		check(folio.data.id=="on_my_round" and folio.data.cuts.size()==day+1,"only signed pieces "+token)
		await hover(day)
		check(folio.description()==notes[0][lang],"first caption "+token)
		check(folio.FONT.get_string_size(folio.description(),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=folio.size.x-70,"first line fits "+token)
		await shot("d%d-before"%day)
		await leave()
		var who:String=c.ROUND_VISITS[token][0] if token in c.ROUND_VISITS else ""
		if day==2:
			await hear(who,true)
			if not await sit():finish();return
			check(folio.data.body==notes[0][lang],"unfinished birthday talk stays private")
			await leave()
		if token=="blank:2":
			check(who.is_empty() and notes.size()==1 and c._round_conversation("chef").is_empty(),"the bus stop needs no food truck visit")
			check(j.load_journey() and token not in c.heard_round_visits(),"no invented conversation")
		else:
			await hear(who,false)
			if not check(j.load_journey() and token in c.heard_round_visits(),"saved conversation "+token):finish();return
		if not await sit():finish();return
		if day==3:check(folio.data.cuts[day].word==("I remember" if english else "还记得"),"a phrase from the bus stop")
		expected.append(notes.back()[lang])
		for slot in range(1,day+1):
			await hover(slot)
			check(folio.browsing==slot and folio.description()==expected[slot-1],"individual memory %d/%d"%[slot,day])
			check(folio.FONT.get_string_size(folio.description(),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=folio.size.x-70,"later line fits "+token)
		await shot("d%d-after"%day)
		if day==5:check_old_slots()
		if day==3:
			await click_at(piece_point(day))
			check(desk.composer.fragments.back().data.word==folio.data.cuts[day].word,"Town Loop word can be pasted")
			await key(KEY_DELETE)
			check(not folio.removed.has(day) and desk.composer.fragments.size()==1,"Town Loop word can go back in its slot")
		if day==1:
			await click_at(piece_point(1))
			check(desk.composer.fragments.size()==1 and not desk.composer.fragments[0].data.has("notes"),"a cut never includes the caption")
		else:
			check(folio.removed.has(1) and desk.composer.fragments.size()==1,"one saved paw survives "+token)
		check(c.round_postmarks().size()==day,"looking never signs other mail")
		print("MEMORY_DAY ",day," ",token," ",folio.description())
		await leave()
	if not await sit():finish();return
	folio.grab_focus()
	await key(KEY_UP)
	check(folio.browsing==5 and folio.description()==expected[4],"keyboard selects Siri")
	await key(KEY_ENTER)
	check(folio.removed.has(5) and desk.composer.fragments.size()==2,"keyboard cuts the selected clipping only")
	var siri:=preload("res://scripts/rebuild/authored_cast.gd").scene_texture("Siri")
	check(desk.composer.fragments.back().artwork==siri,"the folio uses market Siri")
	var old_cut:={"asset_path":"res://assets/authoring/music_card_20261208/raccoon.webp"}
	check(preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd").texture(old_cut)==siri,"old saved cut uses market Siri")
	await key(KEY_ENTER)
	check(desk.composer.fragments.size()==2,"second press does not cut a neighbour")
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	check(folio.browsing==1 and folio.description()==expected[0],"the missing piece retains its memory")
	await key(KEY_RIGHT)
	check(folio.data.id!="on_my_round" and folio.browsing==-1 and folio.accessibility_description.is_empty(),"page turn clears the previous caption")
	await key(KEY_LEFT)
	check(folio.data.id=="on_my_round" and folio.browsing==-1,"return without a stale focus")
	# First envelope from the earlier full folding test. Stage the other two by date.
	var original:Dictionary=posted.sent[1]
	check(original.correspondent=="Mara" and int(original.day)==2,"actual posted commission from the earlier run")
	desk.state.sent=[original,{"correspondent":"Theo","day":3},{"correspondent":"June","day":5}]
	await leave()
	j.state.day=3
	if not await sit():finish();return
	check(desk.composer.fragments.back().artwork==siri,"the same Siri texture survives a reload")
	for who:String in ["Mara","Theo","June"]:
		var action:Button=desk.ui.get_node("ResidentLetters")
		var word:String=desk.Source.CASES[who].reward
		if who=="June":
			check(desk._pending_reply()==-1,"day five mail waits for the end of the round")
			await leave()
			j.state.finished=true
			if not await sit():finish();return
			action=desk.ui.get_node("ResidentLetters")
		check(action.text==("Read reply" if english else "看回信"),"the same letter control shows a reply "+who)
		await pick(action)
		var take=desk.modal.find_child("TakeLetter",true,false)
		if not check(is_instance_valid(take) and take.has_node("EnclosedWord") and take.get_node("EnclosedWord").data.word==word,"enclosure "+who):finish();return
		var body=desk.modal.find_child("LetterBody",true,false)
		check(body.position.y+body.get_line_count()*body.get_line_height()<take.position.y,"reply fits above the scrap "+who)
		check(take.get_global_rect().encloses(take.get_node("EnclosedWord").get_global_rect()),"scrap has a complete hit area "+who)
		await shot("letter-"+who)
		if who=="Mara":
			await key(KEY_ESCAPE)
			await wait_for()
			check(not desk.state.get("rewards",[]).has(word),"closing does not take the scrap")
			await pick(action)
			take=desk.modal.find_child("TakeLetter",true,false)
			# An isolated directory at the temporary file path forces a save failure.
			var blocker:String=ProjectSettings.globalize_path(desk.SAVE+".tmp")
			if not check(DirAccess.make_dir_absolute(blocker)==OK,"create temporary write blocker"):finish();return
			await pick(take)
			check(is_instance_valid(desk.modal) and not desk.state.rewards.has(word) and is_instance_valid(take),"no false handoff on write failure")
			check(DirAccess.remove_absolute(blocker)==OK,"remove isolated empty blocker")
		var saved_count:int=desk.composer.fragments.size()
		var variant:int=take.get_node("EnclosedWord").data.print_variant
		await pick(take.get_node("EnclosedWord"))
		check(folio.data.id=="reply_"+word and folio.data.cuts[0].print_variant==variant,"turn to exact enclosure "+who)
		check(desk.composer.fragments.size()==saved_count,"no automatic pasting "+who)
		await shot("paper-"+who)
		await click_at(piece_point(0))
		check(desk.composer.fragments.back().data.word==word and desk.state.rewards.count(word)==1,"one take and one cut "+who)
		await pick(action)
		var revisit=desk.modal.find_child("TakeLetter",true,false)
		check(not revisit.has_node("EnclosedWord"),"revisit the source without another reward")
		await pick(revisit)
		check(folio.removed.has(0) and desk.state.rewards.count(word)==1,"cut remains missing after revisiting "+who)
		await leave()
		if who=="June":break
		j.state.day+=1
		if not await sit():finish();return
	print("MEMORY_REPLIES zh_or_en=",lang," done")
	finish()

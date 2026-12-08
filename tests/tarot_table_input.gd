extends SceneTree

# Run against the selected game package with isolated QA storage.
var host
var locale:String
var failures:Array=[]
var cues:Array=[]
var out:String
var render:bool
var checks:=0
var finished:=false

func _initialize()->void:
	out=OS.get_environment("TAROT_QA_OUT")
	locale=OS.get_environment("TAROT_QA_LANGUAGE")
	if out.is_empty() or locale not in ["zh","en"] or not OS.get_cmdline_user_args().has("--final-save=user://qa/tarot.json"):
		quit(2)
		return
	var overlay:=OS.get_environment("TAROT_QA_OVERLAY")
	if not overlay.is_empty() and not ProjectSettings.load_resource_pack(overlay):quit(3);return
	render=DisplayServer.get_name()!="headless"
	run.call_deferred()
	watchdog.call_deferred()

func watchdog()->void:
	await create_timer(120).timeout
	if not finished:push_error("Tarot QA timed out");quit(8)

func check(ok:bool,description:String)->void:
	checks+=1
	print("CHECK ",ok," ",description)
	if not ok:failures.append(description)

func key(code:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.pressed=down
		event.keycode=code
		event.physical_keycode=code
		Input.parse_input_event(event)
		await process_frame

func click(button:Control)->void:
	var pos:=root.get_final_transform()*(button.get_global_transform_with_canvas()*(button.size*.5))
	var move:=InputEventMouseMotion.new()
	move.position=pos
	move.global_position=pos
	Input.parse_input_event(move)
	await process_frame
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos
		e.global_position=pos
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		Input.parse_input_event(e)
		await process_frame

func pull(card:Control,offset:Vector2,cancel:=false,skip_motion:=false)->void:
	var start:Vector2=card.get_global_transform_with_canvas()*(card.size*Vector2(.06,.5))
	for step in 4:
		if step==2 and skip_motion:continue
		var p:=root.get_final_transform()*(start if step<2 else start+offset)
		var event:InputEventMouse
		if step==0 or step==2:
			var move:=InputEventMouseMotion.new()
			move.button_mask=MOUSE_BUTTON_MASK_LEFT if step==2 else 0
			event=move
		else:
			var button:=InputEventMouseButton.new()
			button.button_index=MOUSE_BUTTON_LEFT
			button.pressed=step==1
			event=button
		event.position=p
		event.global_position=p
		Input.parse_input_event(event)
		await process_frame
		if step==2:
			check(host.modal.sliding and host.modal.held>=0 and host.modal.fan[host.modal.held].position.distance_to(host.modal.origin)>20,"the held card follows the pointer")
			if host.modal.held>=0:
				var held_card:Control=host.modal.fan[host.modal.held]
				var held_point:Vector2=held_card.get_global_transform_with_canvas()*host.modal.grip_local
				check(held_point.distance_to(start+offset)<2.0,"the touched corner stays under the pointer as the card straightens")
			check(host.modal.drop_mark.visible and host.modal.ready_to_place==(offset.y<=-card.size.y*.45),"the drop mark follows the same threshold as release")
			if host.modal.held>=0:
				var card_in_hand:Control=host.modal.fan[host.modal.held]
				var before:=card_in_hand.position
				var hover:=InputEventMouseMotion.new()
				hover.position=p+Vector2(16,-90)
				hover.global_position=hover.position
				Input.parse_input_event(hover)
				await process_frame
				check(card_in_hand.position.is_equal_approx(before),"unpressed pointer motion leaves the held card in place")
			if offset.y < -100 and not cancel:await snap("pull")
			if cancel:await key(KEY_ESCAPE)

func snap(label:String)->void:
	if not render:return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	im.resize(mini(im.get_width(),1440),mini(im.get_width(),1440)*9/16,Image.INTERPOLATE_BILINEAR)
	im.save_jpg(out+"/"+label+"-"+locale+".jpg",.87)

func node(label:String)->Control:
	return host.modal.find_child(label,true,false) if is_instance_valid(host.modal) else null

func answer(id:String)->void:
	for i in 8:
		await create_timer(.17).timeout
		var choice:=node("Choice_"+id)
		if choice!=null:
			await click(choice)
			return
		await key(KEY_SPACE)
	check(false,"missing dialogue choice "+id)

func check_keeper_portrait(context:String)->void:
	var caption:Label = host.modal._speaker_label
	var font:=caption.get_theme_font("font")
	var points:=caption.get_theme_font_size("font_size")
	check(font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x<=caption.size.x-4,context+": the full speaker name fits the paper tag")
	var portrait:TextureRect = host.modal._right_portrait
	var source := "res://assets/authoring/cast_20261119/xia_touming_colored.png"
	check(FileAccess.get_sha256(source)=="8bccc508efc87200297df433fdd7f73d8b540edc03aa4dc713767d51b2792ec5",context+": archived Xia original matches")
	if not is_instance_valid(portrait) or not portrait.texture is AtlasTexture:
		check(false,context+": the dialogue has the keeper portrait")
		return
	var drawn := portrait.texture.get_image()
	var expected := Image.load_from_file(source).get_region(Rect2i(175,23,748,1627))
	drawn.clear_mipmaps()
	check(drawn.get_size()==expected.get_size() and drawn.get_data()==expected.get_data(),context+": visible portrait pixels come from the original")
	check(portrait.is_visible_in_tree() and portrait.get_global_rect().intersects(host.get_global_rect()),context+": portrait is on screen")

func show_table()->void:
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.36).timeout
	check_keeper_portrait("shop invitation")
	check(not host.stage.get_node("ShopResident").visible,"the seated figure yields during conversation")
	await snap("keeper")
	await answer("yes")
	check(is_instance_valid(host.modal) and host.modal.name=="TarotTable","accepting the keeper's invitation opens the table")

func whole_pack_reads(table)->bool:
	var engine=table.reading_engine
	for first in range(0,78,3):
		for orientation in ["upright","reversed"]:
			var spread:Array=[]
			for id in range(first,first+3):
				spread.append({"id":str(id),"orientation":orientation})
			var result:Dictionary=engine.generate("友情",spread)
			if not result.valid or result.segments.size()<6:return false
			if table.Words.reading(result,engine).size()<6:return false
	return true

func pick_exposed_card()->void:
	while host.modal.busy:await process_frame
	for i in range(host.modal.fan.size()-1,-1,-1):
		var card:Button=host.modal.fan[i]
		if card.is_visible_in_tree():
			await click(card)
			break
	while host.modal.busy:await process_frame

func run()->void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	host.preferences.values.language=locale
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(int(OS.get_environment("TAROT_QA_WIDTH")),int(OS.get_environment("TAROT_QA_WIDTH"))*9/16)
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.campaign.journey.state.day=2
	host.campaign.journey.state.minute=780
	host.core.state.minute=780
	host.core.state.location="tarot_shop"
	host._world("tarot_shop")
	await create_timer(.5).timeout
	host.walker.foot=Vector2(float(host._shop_fronts.tarot_shop.x),872)
	host._refresh_shop_fronts()
	check(not host._shop_invited("tarot_shop"),"the shop starts without permission")
	host._offer_shop_entry("tarot_shop")
	await create_timer(.4).timeout
	check_keeper_portrait("street invitation")
	await answer("enter_shop")
	await create_timer(1.35).timeout
	await key(KEY_E)
	await create_timer(.9).timeout
	check(host.view=="tarot_shop","coastal street E enters the authored shop")
	if host.view!="tarot_shop":quit(4);return
	check(host.stage.has_node("ShopConversation"),"resident conversation is still available")
	check(host.stage.get_node("ShopResident").visible,"the seated figure is present between conversations")
	await snap("shop")
	check(host.stage.get_node("TarotDeck").disabled,"waits for Xia Touming's invitation")
	await show_table()
	check(host.modal.session.phase=="question" and node("YourQuestion")!=null,"the table opens directly on the question")
	if not is_instance_valid(host.modal) or host.modal.name!="TarotTable":quit(6);return
	check(node("TarotAnnePortrait")!=null and node("TarotReaderPortrait")==null,"Anne appears while asking her question")
	var note:=node("QuestionPaper").get_global_rect()
	for id in ["YourQuestion","Reversals","Shuffle"]:
		check(note.encloses(node(id).get_global_rect()),id+" fits on the question paper")
	check(whole_pack_reads(host.modal),"all 78 cards have upright and reversed readings in both languages")
	await snap("question")
	check(node("Shuffle").disabled,"blank question waits for writing")
	await click(node("Reversals"))
	check(host.modal.session.reversals,"the next deal allows reversed cards")
	var input:=node("YourQuestion") as LineEdit
	var heard:Array=[]
	var capture:=AudioEffectCapture.new()
	capture.buffer_length=1.0
	var foley_bus:=AudioServer.get_bus_index(host.sound.SFX_BUS)
	AudioServer.add_bus_effect(foley_bus,capture)
	host.sound.cue_played.connect(func(kind,file):
		if kind.begins_with("tarot_"):heard.append([kind,file]))
	await click(input)
	input.insert_text_at_caret("怎样和朋友相处？" if locale=="zh" else "How can I listen to my friend?")
	await key(KEY_ENTER)
	await create_timer(.85).timeout
	var peak:=0.0
	for frame:Vector2 in capture.get_buffer(capture.get_frames_available()):
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	check(peak>.001,"shuffle reaches the foley mixer")
	AudioServer.remove_bus_effect(foley_bus,AudioServer.get_bus_effect_count(foley_bus)-1)
	check(host.modal.session.phase=="drawing","question Enter deals")
	if host.modal.session.phase!="drawing":print("Question state: ",host.modal.session," focus: ",root.gui_get_focus_owner());quit(5);return
	while host.modal.busy:await process_frame
	check(host.modal.reading_engine.cards.size()==78 and host.modal.session.deck.size()==78,"the fan contains the complete pack")
	check(heard.filter(func(c):return c[0]=="tarot_shuffle").size()==3 and heard.any(func(c):return c[0]=="tarot_deal"),"three cuts and the fan played the original samples")
	var unique_fan:Dictionary={}
	for id in host.modal.session.deck:unique_fan[id]=true
	check(unique_fan.size()==78,"each offered card is distinct")
	await snap("fan")
	check(node("TarotReaderPortrait")==null,"the draw shows the cloth beside the fan")
	await pull(node("Fan77"),Vector2(36,8))
	await create_timer(.24).timeout
	check(host.modal.held==-1 and host.modal.session.order.is_empty(),"a sideways slip returns the card")
	check(not host.modal.drop_mark.visible and heard.any(func(c):return c[0]=="tarot_settle" and str(c[1]).begins_with("tarot/place-tight-")),"return to the deck ends with a soft recorded contact")
	await pull(node("Fan77"),Vector2(80,2),false,true)
	await create_timer(.24).timeout
	check(host.modal.session.order.is_empty(),"a fast sideways release cannot become a click-to-draw")
	await pull(node("Fan77"),Vector2(-55,-135),true)
	await create_timer(.24).timeout
	check(is_instance_valid(host.modal) and host.modal.session.order.is_empty(),"Escape returns the held card without leaving")
	await pull(node("Fan77"),Vector2(-122,-160))
	await click(node("Fan2"))
	await create_timer(.39).timeout
	check(host.modal.session.order.size()==1,"rapid input reserves one card")
	var reserved_cards:Array=host.modal.session.order.duplicate()
	var reserved_slots:Array=host.modal.session.used.duplicate()
	await key(KEY_ESCAPE)
	await create_timer(.25).timeout
	check(not is_instance_valid(host.modal),"Escape leaves mid-deal")
	await show_table()
	check(host.modal.session.order==reserved_cards and host.modal.session.used==reserved_slots and reserved_slots.size()==1 and not node("Fan"+str(reserved_slots[0])).visible,"return restores the same card and its gap")
	await pick_exposed_card()
	host.modal.cue.connect(func(kind):cues.append(kind))
	await pick_exposed_card()
	check(host.modal.session.phase=="turning" and host.modal.session.revealed.is_empty(),"three cards wait face down for the player")
	if host.modal.session.phase!="turning":quit(6);return
	check(node("TarotReaderPortrait")==null,"the turning spread keeps the right side clear")
	await snap("turning")
	var settled_before:int=heard.filter(func(c):return c[0]=="tarot_settle").size()
	await click(node("Laid2"))
	while host.modal.busy:await process_frame
	check(host.modal.session.revealed==[2] and node("Laid2").face_index>=0,"the player turns the right card first")
	check(heard.filter(func(c):return c[0]=="tarot_settle").size()==settled_before+1,"the turned card sounds once when it settles onto the cloth")
	await key(KEY_ESCAPE)
	await create_timer(.2).timeout
	await show_table()
	check(host.modal.session.revealed==[2],"returning preserves the turned print")
	await click(node("Laid0"))
	while host.modal.busy:await process_frame
	node("Laid1").grab_focus()
	await key(KEY_ENTER)
	while host.modal.busy:await process_frame
	check(heard.any(func(c):return c[0]=="tarot_slide" and str(c[1]).begins_with("tarot/slide-tight-")) and heard.any(func(c):return c[0]=="tarot_place" and str(c[1]).begins_with("tarot/place-tight-")),"contact and turnover use the original recordings")
	check(host.modal.session.phase=="result" and host.modal.pages.size()>=6,"original engine produces a full three-card reading")
	var order:Array=host.modal.session.order
	for i in range(3):
		var face=node("Face"+str(i))
		check(face.face_index==int(order[i]) and face.caption==host.modal._name_for(order[i]),"visible print matches the drawn card "+str(i))
	await click(node("Face2"))
	check(host.modal.session.page==4,"selecting the last print opens its interpretation")
	await snap("reading")
	check(node("TarotReaderPortrait")==null and node("ReadingText")!=null,"the reading appears on the paper with the cloth visible at the right")
	while node("ContinueReading")!=null:await click(node("ContinueReading"))
	var gather_cues:Array=[]
	host.modal.cue.connect(func(kind):gather_cues.append(kind))
	var first:Control=node("Face0")
	var last:Control=node("Face2")
	var spread_width:=first.position.distance_to(last.position)
	await click(node("Gather"))
	check(host.modal.session.phase=="question" and host.modal.session.question.is_empty() and host.modal.session.order.is_empty(),"gathering starts a clean reading")
	await create_timer(.15).timeout
	if is_instance_valid(first) and is_instance_valid(last):
		check(first.position.distance_to(last.position)<spread_width,"printed cards slide into one stack")
		await snap("gather")
	while host.modal.busy:await process_frame
	check(node("YourQuestion")!=null and gather_cues==["tarot_slide","tarot_settle"],"the pack settles once before the next question")
	await click(node("CloseTable"))
	check(not is_instance_valid(host.modal),"visible close returns to the room")
	host.campaign.journey.state.events.tarot_damage.done=true
	host.campaign.journey.state.events.music_home.done=false
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.4).timeout
	check_keeper_portrait("return visit")
	await answer("later")
	check(not is_instance_valid(host.modal),"deferred return invitation leaves the player in the room")
	await click(host.stage.get_node("ShopConversation"))
	await answer("accept")
	check(is_instance_valid(host.modal) and host.modal.name=="TarotTable" and node("YourQuestion")!=null,"the saved return invitation opens the same reading")
	await key(KEY_ESCAPE)
	# Resume the authored damaged-parcel conversation in an isolated day-two save.
	var state:Dictionary=host.campaign.journey.state
	state.events.recipe.done=true
	state.events.tarot_damage.done=false
	state.events.tarot_damage.step=2
	state.selected="tarot_damage"
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.45).timeout
	check(host.modal.name=="CampaignConversation","the resident bubble opened the selected story")
	check_keeper_portrait("damaged parcel")
	await snap("parcel-conversation")
	await key(KEY_ESCAPE)
	await create_timer(.3).timeout
	check(host.stage.get_node("ShopResident").visible,"closing the story restores the seated figure")
	await click(host.stage.get_node("LeaveShop"))
	await create_timer(.9).timeout
	check(host.view=="world","door returns to the coastal street")
	print("TAROT_RESULT ",locale," checks=",checks," failures=",failures)
	finished=true
	if failures.is_empty():
		host._close_window_after_save()
	else:quit(1)

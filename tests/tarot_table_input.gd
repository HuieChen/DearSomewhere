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

func snap(label:String)->void:
	if not render:return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	im.resize(mini(im.get_width(),1440),mini(im.get_width(),1440)*9/16,Image.INTERPOLATE_BILINEAR)
	im.save_jpg(out+"/"+label+"-"+locale+".jpg",.87)

func node(label:String)->Control:
	return host.modal.find_child(label,true,false)

func show_table()->void:
	await click(host.stage.get_node("TarotDeck"))
	await process_frame
	check(is_instance_valid(host.modal) and host.modal.name=="TarotTable","physical deck opens reading table")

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
	host._begin_shop_escort("tarot_shop")
	await create_timer(1.35).timeout
	await key(KEY_E)
	await create_timer(.9).timeout
	check(host.view=="tarot_shop","coastal street E enters the authored shop")
	if host.view!="tarot_shop":quit(4);return
	check(host.stage.has_node("ShopConversation"),"resident conversation is still available")
	await snap("shop")
	check(host.stage.get_node("TarotDeck").disabled,"waits for Xia Touming's invitation")
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.55).timeout
	for page in range(20):
		if not is_instance_valid(host.modal):break
		var choice:=node("Choice_accept")
		if is_instance_valid(choice) and choice.is_visible_in_tree():
			await click(choice)
			await create_timer(.35).timeout
			break
		await key(KEY_SPACE)
		await create_timer(.35).timeout
	check(not host.stage.get_node("TarotDeck").disabled,"conversation leaves the deck in reach")
	if host.stage.get_node("TarotDeck").disabled:quit(6);return
	await show_table()
	await snap("decks")
	await click(node("ReadingDeck"))
	check(node("TarotAnnePortrait")!=null and node("TarotReaderPortrait")==null,"Anne appears while asking her question")
	check(node("Shuffle").disabled,"blank question waits for writing")
	var input:=node("YourQuestion") as LineEdit
	await click(input)
	input.insert_text_at_caret("怎样和朋友相处？" if locale=="zh" else "How can I listen to my friend?")
	await key(KEY_ENTER)
	await create_timer(.85).timeout
	check(host.modal.session.phase=="drawing","question Enter deals")
	if host.modal.session.phase!="drawing":print("Question state: ",host.modal.session," focus: ",root.gui_get_focus_owner());quit(5);return
	await snap("fan")
	var keeper:=node("TarotReaderPortrait") as TextureRect
	var free_cards := is_instance_valid(keeper) and keeper.texture != null
	for card: Button in host.modal.fan:
		free_cards = free_cards and not keeper.get_rect().intersects(card.get_rect())
	check(free_cards,"Xia Touming stays beside the draw without covering the cards")
	await click(node("Fan0"))
	await click(node("Fan2"))
	await create_timer(.39).timeout
	check(host.modal.session.order.size()==1,"rapid input reserves one card")
	await key(KEY_ESCAPE)
	await create_timer(.25).timeout
	check(not is_instance_valid(host.modal),"Escape leaves mid-deal")
	await show_table()
	check(host.modal.session.order.size()==1 and not node("Fan0").visible,"return restores the card and its gap")
	await click(node("Fan8"))
	await create_timer(.4).timeout
	host.modal.cue.connect(func(kind):cues.append(kind))
	await click(node("Fan14"))
	await create_timer(1.75).timeout
	check(cues.has("letter_lift") and cues.has("letter_slide") and cues.count("flip")==3,"draw, landing and all three flip cues")
	check(host.modal.session.phase=="result" and host.modal.pages.size()>=6,"original engine produces a full three-card reading")
	await click(node("ContinueReading"))
	await snap("reading")
	check(node("TarotReaderPortrait")!=null and node("TarotReaderPortrait").texture!=null,"the reader delivers the spoken reading")
	while node("ContinueReading")!=null:await click(node("ContinueReading"))
	await click(node("Gather"))
	await click(node("StoryDeck"))
	await create_timer(.78).timeout
	for i in [2,7,10,15]:
		await click(node("Fan"+str(i)))
		await create_timer(.38).timeout
	await create_timer(1.7).timeout
	check(host.modal.pages.size()==7 and host.modal.session.order.size()==4,"four cards lead directly into seven story passages")
	await snap("story")
	var before:Array=host.modal.session.order.duplicate()
	var first_pages:Array=host.modal.pages.duplicate()
	while node("ContinueReading")!=null:await click(node("ContinueReading"))
	await click(node("Arrange"))
	await click(node("Scene0"))
	await click(node("Scene3"))
	await click(node("Retell"))
	check(host.modal.session.order.front()==before.back() and host.modal.pages.back()!=first_pages.back(),"swapping first and last changes the story ending")
	await click(node("CloseTable"))
	check(not is_instance_valid(host.modal),"visible close returns to the room")
	await click(host.stage.get_node("LeaveShop"))
	await create_timer(.9).timeout
	check(host.view=="world","door returns to the coastal street")
	print("TAROT_RESULT ",locale," checks=",checks," failures=",failures)
	finished=true
	quit(0 if failures.is_empty() else 1)

extends "res://tests/five_day_playthrough.gd"
## Test the common HUD on each day's save boundary. End-to-end puzzle coverage
## belongs to the live campaign route, not to this focused presentation test.
const Receipt=preload("res://scripts/campaign/delivery_receipt.gd")

func run()->void:
	var english:="--english" in OS.get_cmdline_user_args()
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.size=Vector2i(960,540)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.preferences.values.language="en" if english else "zh"
	var heard:Array[String]=[]
	var arrivals:Array[String]=[]
	host.sound.cue_played.connect(func(kind:String,file:String):
		if kind=="task_arrive":arrivals.append(file)
		if kind=="task_check":heard.append(file))
	var campaign=host.campaign
	var j=campaign.journey
	j.path="user://qa/changes.json"
	if not verify(j.new_journey(),"isolated saves"):quit(1);return
	j.state.intro_seen=true
	host._post_office_room(0)
	await settle(.5)
	var hud:=node("OpenTasks")
	var tick:=node("TaskHudCompletionTick")
	if not verify(hud!=null and tick!=null,"actual HUD mounted"):quit(1);return
	var original:String=campaign.task_hud_mark
	var prior:int=arrivals.size()
	campaign.task_hud_mark="pickup:offer"
	hud.show_current(1)
	await settle(.35)
	campaign.task_hud_mark=original
	hud.show_current(1)
	await settle(.35)
	verify(prior==1 and arrivals.size()==prior+1,"swapping back to a familiar assignment is quiet")
	for day in range(1,6):
		j.state.day=day
		campaign._refresh_task_caption()
		var mark:="step:grandmother:0"
		campaign.task_hud_mark=mark
		campaign.task_hud_text="Read the letter" if english else "读信"
		verify(j.save_with_mark(mark),"day %d save"%day)
		verify(tick.visible and is_zero_approx(float(tick.get_meta("ink_fraction",1.0))),"mark starts at the pen, day %d"%day)
		await settle(.32)
		verify(tick.visible and is_equal_approx(float(tick.get_meta("ink_fraction",0.0)),1.0),"ink complete, day %d"%day)
		var first:=node("TaskPreview0") as Label
		verify(first.text==campaign.task_hud_checks.front() and node("TaskPreview1").text.is_empty(),"one short action stays next to one check, day %d"%day)
		var extent:=first.get_theme_font("font").get_string_size(first.text,HORIZONTAL_ALIGNMENT_LEFT,-1,first.get_theme_font_size("font_size"))
		verify(extent.x<=first.size.x and first.get_rect().end.x+3.0<=tick.position.x,"text and tick have separate columns, day %d"%day)
		verify(node("TaskCaption").get_rect().end.y+1.0<=first.position.y,"heading clears current action, day %d"%day)
		verify(heard.size()==day,"one audible check for the day %d save"%day)
		if day>1 and heard.size()==day:verify(heard[-1]!=heard[-2],"alternate graphite takes")
		if day==1:await shot("ink")
		verify(j.save_with_mark(mark) and campaign.task_hud_checks.size()==1,"no repeat for same action on day %d"%day)
		await settle(.88)
		verify(not tick.visible and campaign.task_hud_checks.is_empty(),"new task replaces the completed one")
	# Make a new completion while the receipt hides the slip.
	var modal:Control=host._overlay(false,0.0)
	var sheet:=Receipt.new()
	modal.add_child(sheet)
	sheet.size=Vector2(1600,900)
	j.state.events.offer.step=2
	j.state.events.offer.choices["1"]={"accepted":true}
	campaign.task_hud_mark="step:offer:1"
	campaign.task_hud_text="Give Saturday the flyer" if english else "把广告单交给周晓六"
	verify(j.save_with_mark("step:offer:1"),"committed delivery")
	sheet.configure(host,j.delivery_record("offer:1"))
	var signer:=node("DeliveryRecipient") as Label
	verify(signer!=null and signer.visible_ratio==0.0 and not sheet.stamped,"actual receipt at ink start")
	await settle(.45)
	verify(signer.visible_ratio==1.0 and signer.text==("Saturday" if english else "周晓六") and sheet.stamped,"signature before stamp")
	verify(node("NanxingPawPrint")==null and sheet.mark.modulate.a>.95,"a human signature has no paw")
	await shot("signature")
	var bounds:Rect2=sheet.paper.get_global_rect()
	verify(bounds.size.x>=850.0 and bounds.get_center().distance_to(Vector2(800,450))<1.0,"receipt grows around its centre at 960")
	var proof:=node("DeliveryNextStep") as RichTextLabel
	verify(proof.get_content_height()<=proof.size.y and signer.get_rect().end.y+6<=proof.position.y,"readable space below signature")
	verify(proof.get_rect().end.y+8<=node("DeliveryContinue").position.y,"proof clears the keep action")
	root.size=Vector2i(1600,900)
	await settle(.12)
	verify(sheet.paper.scale.is_equal_approx(Vector2.ONE),"receipt returns to original size on resize")
	await shot("signature-full")
	await settle(.75)
	verify(campaign.task_hud_checks.size()==1 and tick.visible,"unseen check is paused behind receipt")
	verify(heard.size()==5,"no pencil through the receipt")
	host._close()
	await settle(.45)
	verify(tick.visible and tick.get_meta("ink_fraction")==1.0,"check plays when visible")
	host.preferences.values.language="zh" if english else "en"
	campaign._refresh_task_caption()
	verify(not tick.visible and campaign.task_hud_checks.is_empty(),"no previous language left after switching")
	verify(j.state.task_marks["5"].size()==2,"view changes do not discard saved history")
	host.preferences.values.language="en" if english else "zh"
	root.size=Vector2i(960,540)
	await settle(.12)
	# A fast reader can finish several actions before the paper is visible.
	# Keep every saved mark, but never replay a queue of stale instructions.
	host._overlay(false,0.0)
	var newest:="Paw print" if english else "爪印"
	for action:String in ["grandmother:1","grandmother:2","mayor:1"]:
		campaign.task_hud_mark="step:"+action
		campaign.task_hud_text=newest if action=="mayor:1" else action
		verify(j.save_with_mark(campaign.task_hud_mark),"fast completion "+action)
	verify(j.state.task_marks["5"].size()==5,"every quick completion is kept on file")
	verify(campaign.task_hud_checks.size()==1,"only one check awaits the player")
	host._close()
	await settle(.38)
	verify(tick.visible and node("TaskPreview0").text==newest and node("TaskPreview1").text.is_empty(),"tick only the latest clue, never the help control")
	verify(heard.size()==7,"the covered burst resolves once, after the receipt and language change")
	await shot("burst-latest")
	await settle(.85)
	verify(not tick.visible and campaign.task_hud_checks.is_empty(),"the new direction appears after one tick")
	await shot("burst-current")
	# Inspect the authored text of every receipt without granting another delivery.
	for token:String in j.DELIVERY_MILESTONES:
		var record:Dictionary=j.DELIVERY_MILESTONES[token].duplicate()
		record.token=token
		var page:=Receipt.new()
		host._overlay(false,0.0).add_child(page)
		page.size=Vector2(1600,900)
		page.configure(host,record)
		await settle(.36)
		var field:=page.paper.get_node("DeliveryNextStep") as RichTextLabel
		var nameplate:=page.paper.get_node("DeliveryRecipient") as Label
		var pen:=nameplate.get_theme_font("font")
		var width:=pen.get_string_size(nameplate.text,HORIZONTAL_ALIGNMENT_LEFT,-1,nameplate.get_theme_font_size("font_size")).x
		print("SIGNATURE ",token," width ",width,"/",nameplate.size.x," gap ",field.position.y-nameplate.get_rect().end.y)
		verify(width<=nameplate.size.x and nameplate.get_rect().end.y+6<=field.position.y,"signature fits "+token)
		verify(field.get_content_height()<=field.size.y and not field.scroll_active,"proof fits "+token)
		if token=="offer:1" and not english:
			verify(field.get_line_count()==1,"keep the last word of Saturday’s receipt together")
		if token=="mayor:4":
			var paw:=page.paper.get_node("NanxingPawPrint") as Control
			verify(nameplate.get_rect().end.x+10<paw.position.x,"paw leaves room for the signer")
		await shot("receipt-"+token.get_slice(":",0))
		host._close()
		await process_frame
	host.sound.shutdown()
	var deadline:=Time.get_ticks_msec()+1500
	while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
		await process_frame
	verify(not host.sound.has_pending_playbacks(),"task audio retired before teardown")
	host.queue_free()
	await process_frame
	await process_frame
	print("LASTING_FEEDBACK checks=%d failures=%d"%[checks,errors.size()])
	quit(0 if errors.is_empty() else 1)

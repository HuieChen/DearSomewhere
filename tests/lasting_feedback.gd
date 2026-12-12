extends "res://tests/five_day_playthrough.gd"
## Test the common HUD on each day's save boundary. End-to-end puzzle coverage
## belongs to the live campaign route, not to this focused presentation test.
const Receipt=preload("res://scripts/campaign/delivery_receipt.gd")

func run()->void:
	var english:="--english" in OS.get_cmdline_user_args()
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.preferences.values.language="en" if english else "zh"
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
	campaign.task_hud_text="Give Xiaoliu the flyer" if english else "把广告单交给周晓六"
	verify(j.save_with_mark("step:offer:1"),"committed delivery")
	sheet.configure(host,j.delivery_record("offer:1"))
	var signer:=node("DeliveryRecipient") as Label
	verify(signer!=null and signer.visible_ratio==0.0 and not sheet.stamped,"actual receipt at ink start")
	await settle(.45)
	verify(signer.visible_ratio==1.0 and signer.text==("Xiaoliu" if english else "周晓六") and sheet.stamped,"signature before stamp")
	verify(node("NanxingPawPrint")==null and sheet.mark.modulate.a>.95,"a human signature has no paw")
	await shot("signature")
	await settle(.75)
	verify(campaign.task_hud_checks.size()==1 and tick.visible,"unseen check is paused behind receipt")
	host._close()
	await settle(.45)
	verify(tick.visible and tick.get_meta("ink_fraction")==1.0,"check plays when visible")
	host.preferences.values.language="zh" if english else "en"
	campaign._refresh_task_caption()
	verify(not tick.visible and campaign.task_hud_checks.is_empty(),"no previous language left after switching")
	verify(j.state.task_marks["5"].size()==2,"view changes do not discard saved history")
	print("LASTING_FEEDBACK checks=%d failures=%d"%[checks,errors.size()])
	quit(0 if errors.is_empty() else 1)

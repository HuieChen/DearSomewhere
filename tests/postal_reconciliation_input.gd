extends "res://tests/five_day_playthrough.gd"
const Work = preload("res://scripts/campaign/postal_reconciliation_rules.gd")
const Journey = preload("res://scripts/campaign/five_day_state.gd")

func open_job(id: String) -> void:
    var j = host.campaign.journey
    j.state.day = j.event(id).day
    for dependency:String in j.event(id).get("after",[]):
        j.state.events[dependency].step = j.event(dependency).steps.size()
        j.state.events[dependency].done = true
    var briefings:Dictionary = j.state.get("briefings",{})
    briefings[str(j.state.day)] = true
    j.state.briefings = briefings
    j.state.selected = id
    j.state.events[id].collected = true
    j.state.events[id].step = 1
    if not await travel(j.current_step().place):return
    host.campaign.open_current()
    await wait_ready()
    if not is_instance_valid(node("Reconciliation")) and host.campaign.at(j.current_step().place):
        host.campaign.open_current()
        await settle(.4)

func check_return_tab() -> void:
    var tab:=node("CampaignClose") as Button
    var bounds:=tab.get_global_rect()
    verify(tab.is_visible_in_tree() and not tab.disabled and bounds.size.x>=80 and bounds.size.y>=70
        and not tab.get_theme_stylebox("normal") is StyleBoxEmpty,"visible paper tab and large target")
    verify(Rect2(0,0,1600,900).encloses(bounds) and bounds.end.y<150 and bounds.end.x<=1430,
        "keep the return tab above the work and away from the telephone")
    if not "--small" in OS.get_cmdline_user_args():return
    var j=host.campaign.journey
    var token:String=j.token()
    await click_at(bounds.end-Vector2(12,12))
    await settle(.5)
    if not verify(not is_instance_valid(host.modal) and j.token()==token,"one off-centre click puts work down without submitting"):return
    host.campaign.open_current()
    await settle(.4)
    verify(is_instance_valid(node("Reconciliation")) and j.token()==token,"return to the same job")

func run() -> void:
    var en := "--english" in OS.get_cmdline_user_args()
    root.size = Vector2i(1600,900) if en else Vector2i(1280,720)
    if "--small" in OS.get_cmdline_user_args():root.size = Vector2i(960,540)
    root.content_scale_size = Vector2i(1600,900)
    evidence = OS.get_environment("DEAR_INSPECTION_FRAMES")
    if evidence.is_empty():evidence = OS.get_user_data_dir()+"/reconciliation-evidence/"
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var folder := "user://qa/reconciliation/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path = folder+"legacy.json"
    host.preferences.path = folder+"preferences.json"
    host.preferences.values.language = "en" if en else "zh"
    var j = host.campaign.journey
    j.path = folder+"journey.json"
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(1)
    await settle(.4)
    j.state.day=3
    j.state.briefings={"3":true}
    if not verify(j.collect_mail("cici_forward",["war_letter","cici_forward","blank"]),"take the sealed letter"):quit(1);return
    await wait_ready()
    var unopened:String=j.path
    j.path=folder+"direct.json"
    host.campaign._open_paper(j.current_step())
    await settle(.5)
    verify(node("ObjectTabH1")!=null,"register remains available before the name is known")
    await inspect_detail()
    verify(node("ObjectTabH1")==null and not node("CampaignFinish").disabled,"no second lookup after the name appears")
    await shot("cici-name")
    if not await click("CampaignFinish"):quit(1);return
    await wait_ready()
    if not verify(j.token()=="cici_forward:2" and node("Reconciliation")==null and not is_instance_valid(host.modal),"checking the sealed letter is enough"):quit(1);return
    await shot("cici-ready")
    verify("cici" in host.campaign.mailbag_note() and "47" not in host.campaign.mailbag_note(),"no unearned tray number")

    # The other route starts with an actual saved register result, before
    # the name was read. Taking the envelope out again must not replay it.
    j.path=unopened
    if not verify(j.load_journey() and j.token()=="cici_forward:0","return to the sealed fixture"):quit(1);return
    var checked:={"case_verified":true,"exterior_restored":true,"leaf":{"word":"PIER"},"seen":[]}
    if not verify(j.remember("cici_forward","answer",checked) and j.load_journey(),"restore a checked route"):quit(1);return
    host.campaign._open_paper(j.current_step())
    await settle(.5)
    host.modal.open_pending_insert()
    var prior:Array=host.campaign._observed_facts("cici_forward",en)
    if not verify(prior.size()==1 and "47" in prior[0] and "cici" not in prior[0] and node("EvidenceFolio")==null,"only the known route before using the lens"):quit(1);return
    await inspect_detail()
    if not await click("CampaignFinish"):quit(1);return
    await wait_ready()
    if not verify(j.load_journey() and j.token()=="cici_forward:2","name and route saved for delivery"):quit(1);return
    verify("cici" in host.campaign.mailbag_note() and "47" not in host.campaign.mailbag_note(),"bag leads with the name after checking the register")
    verify(host.campaign.has_mail_to_present() and host.campaign.counter_work_label().is_empty(),"no more desk work for this delivery")
    verify(not j.submit("cici_forward:1",{},"post_office").is_empty(),"stale forwarding input rejected")
    j.state.events.cici_forward.step=1
    j.state.events.cici_forward.work["1"]={"answer":{"stub_seen":true,"entry":2}}
    if not verify(j.save() and j.load_journey() and j.token()=="cici_forward:2","resume directly at the recipient"):quit(1);return
    verify(host.campaign.has_mail_to_present() and not j.state.events.cici_forward.done,"envelope ready for in-person delivery")
    verify(j.current_step().place=="community_center" and not j.state.events.cici_forward.work.has("1"),"no counter errand on resume")
    await wait_ready()
    host._map()
    await settle(.4)
    verify(node("ForwardingInstructions")==null and node("FiledForwardingLabel")==null and node("MapObservationSlip")!=null,"map carries the envelope without a register or invented label")
    var facts:Array=host.campaign.carried_observations("cici_forward")
    verify(facts.size()==2 and "cici" in facts[0] and facts[1]==prior[0],"the map retains the name followed by the original route")
    var ink:=node("MapObservedMarks") as Label
    verify(ink!=null and ink.text=="\n".join(facts) and ink.get_line_count()==ink.get_visible_line_count(),"both facts readable on the map")
    await shot("cici-route")
    host._close()
    await settle(.25)
    # The inventory fixture sets the day back to Tuesday. Keep the actual
    # Wednesday save intact for the return-trip check below.
    j.path=folder+"inventory.json"
    await open_job("tarot_damage")
    if not is_instance_valid(node("CardSlot_7")):
        verify(false,"inventory opens")
        quit(1)
        return
    var original_case:=preload("res://assets/ui/inspection/bent_case.png")
    verify(node("CrescentCase").texture==original_case,"keep the inspected purple case on the desk")
    var sources:={}
    for n in range(7):
        var physical:TextureRect=node("CardSlot_"+str(n)).face
        var cut:=physical.texture as AtlasTexture
        verify(cut!=null and cut.region.size.y>cut.region.size.x*1.65,"original tall card "+str(n))
        if cut!=null:sources[cut.atlas]=true
    verify(sources.size()==7 and node("CardSlot_7").face==null,"seven different printed faces and one actual gap")
    verify(node("CardDocket").get_global_rect().encloses(node("CampaignFinish").get_global_rect()),"file the report on the inventory slip")
    verify(node("CampaignFinish").disabled and not host.modal.title_label.visible,"quiet unmarked inventory")
    await check_return_tab()
    await shot("inventory-start")
    var six:Vector2=node("CardSlot_5").get_global_rect().get_center()
    var five:Vector2=node("CardSlot_2").get_global_rect().get_center()
    await slide_on_desk(six,Vector2(24,54))
    verify(host.modal.answer.cards==Work.INITIAL and node("CardSlot_5").face.visible,"release outside brings the same card back")
    await slide_on_desk(six,five)
    verify(host.modal.answer.cards[2]=="c6" and host.modal.answer.cards[5]=="m5","a drag exchanges both misplaced suits")
    await shot("inventory-pair")
    await click("CardSlot_7")
    await click("CampaignFinish")
    verify(j.token()=="tarot_damage:1" and not node("CampaignNotice").text.is_empty(),"a visible opening alone cannot prove the missing rank")
    var correction:Rect2=node("CampaignNotice").get_global_rect()
    verify(node("CardDocket").get_global_rect().encloses(correction) and not correction.intersects(node("CampaignFinish").get_global_rect()),"miscount feedback fits on the docket")
    verify(not correction.intersects(node("MissingCardRecord").get_global_rect()),"the correction never covers the rank")
    verify(node("CampaignNotice").text==("Two suits in one row." if en else "同一排里混了两种花色。"),"redirect to a mixed row without naming the missing card")
    await shot("mixed-row")
    await click("CardSlot_1")
    verify(node("CampaignFinish").disabled and host.modal.answer.gap==-1,"lifting a card retracts the old report")
    verify(("cancel" if en else "放下") in node("MissingCardRecord").text,"lift cues the second tap on the slip")
    await shot("selected-slot")
    var fixed_target:=node("CardSlot_6")
    await click("CardSlot_1")
    verify(host.modal.answer.held==-1 and host.modal.answer.gap==-1 and node("CardSlot_6")==fixed_target,"putting the card back does not replace nearby controls")
    await click("CardSlot_1")
    verify(node("CardSlot_6")==fixed_target and host.modal.answer.held==1,"the next destination survives the first press")
    var moving: String="Tap a slot, or tap again to cancel." if en else "再点一格换位，点原牌放下。"
    verify(node("MissingCardRecord").text==moving and node("CampaignFinish").disabled,
        "a lifted card replaces the stale gap with a move, without supplying the missing rank")
    var pending: Dictionary = host.modal.answer.duplicate(true)
    pending.gap=7
    var resumed:=Work.initial("inventory",pending,{})
    verify(resumed.cards==pending.cards and resumed.held==1 and resumed.gap==-1 and pending.gap==7,
        "resume a lifted card from an older marked docket without moving any card")
    await shot("inventory-moving")
    await click("CardSlot_6")
    await key(KEY_ESCAPE)
    await settle(.4)
    host.campaign.open_current()
    await settle(.3)
    verify(host.modal.answer.cards[6]=="m6" and host.modal.answer.cards[1]=="m7","a swapped card survives dismissal")
    await click("CardSlot_1")
    node("CardSlot_7").grab_focus()
    await key(KEY_ENTER)
    await click("CardSlot_1")
    verify(node("MissingCardRecord").text==("Cups  5" if en else "杯  5"),"docket names exactly the vacancy the player marked")
    await shot("inventory")
    await click("CampaignFinish")
    verify(j.token()=="tarot_damage:2","report filed without changing the parcel’s owner")
    var restored = Journey.new()
    restored.path = j.path
    if not verify(restored.load_journey(),"journey reopens from disk"):quit(1);return
    verify(restored.state.events.tarot_damage.choices["1"].gap == 1,"missing rank restored from disk")
    if "--cici-return" in OS.get_cmdline_user_args():
        await wait_ready()
        j.path=unopened
        if verify(j.load_journey() and int(j.state.day)==3 and j.token()=="cici_forward:2","reopen the Wednesday slot"):
            await check_cici_return()
    print("POSTAL_RECONCILIATION checks=",checks," failures=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)


func check_cici_return()->void:
    var j=host.campaign.journey
    var round_controller=host.campaign
    await wait_ready()
    host.preferences.values.text_speed="instant"
    j.state.minute=720
    host.core.state.minute=720
    host._post_office_room(0)
    await wait_ready()
    var direct:String=host._tr("给 cici 送信","Deliver to cici")
    verify(round_controller._task_summary()==direct and round_controller.pencilled_stop().is_empty(),"name alone gives no route")
    var via_truck:bool=host.preferences.values.language=="en"
    if via_truck:
        if not await travel("food_truck"):return
        if not verify(round_controller.intercept_actor("chef",true),"ask Xianyu about this envelope"):return
        if not await click("PresentEnvelope") or not await click("OfferToResident"):return
        await wait_ready()
        for i in 10:
            if node("CampaignConversation")==null:break
            if not await click(host.modal.advance_name):return
        await wait_ready()
        if not verify(j.load_journey() and round_controller.pencilled_stop()=="community_center" and round_controller.has_mail_to_present(),"directions survive a reload without giving away the letter"):return
        verify("Xianyu" in round_controller.map_letter_note(),"the map attributes the direction to the witness")
    if not await travel("community_center"):return
    var arrived:String=host._tr("把信交给 cici","Give cici the letter") if via_truck else direct
    verify(round_controller._task_summary()==arrived and round_controller.task_hud_text==arrived,"arrival keeps the known name without a new search")
    verify(round_controller.pencilled_stop().is_empty(),"no invitation to travel to the same stop")
    await shot("cici-arrived")
    round_controller.open_current(false,true)
    if not await click("PresentEnvelope"):return
    if not await click("ClosePresentEnvelope"):return
    await wait_ready()
    if not verify(j.load_journey() and round_controller.has_mail_to_present(),"withdrawing the envelope still requires a handoff"):return
    round_controller.open_current(false,true)
    if not await click("PresentEnvelope") or not await click("OfferToResident"):return
    await wait_ready()
    if not verify(node("CampaignConversation")!=null,"cici answers the letter"):return
    await key(KEY_PAGEDOWN)
    await settle(.3)
    var panel:=node("CampaignConversation")
    if not verify(panel!=null and int(panel.get_meta("campaign_page"))>0,"leave the opening line"):return
    var stopped:String=node("SpokenLine").get_parsed_text()
    var speaker:String=node("Speaker").text
    await shot("cici-paused")
    if not await click("CloseDialogue"):return
    await wait_ready()
    if not verify(j.load_journey() and j.token()=="cici_forward:2" and not j.state.events.cici_forward.choices.has("2"),"pause is not a receipt"):return
    verify(not round_controller.has_mail_to_present() and round_controller.route_suggestion().is_empty(),"stop asking witnesses once cici has answered")
    verify("cici" in round_controller._task_summary() and "cici" in round_controller.map_letter_note(),"task and map remember whom to return to")
    await shot("cici-continue")
    if not await travel("bookstore"):return
    if not verify(j.load_journey() and round_controller.pencilled_stop()=="community_center","a paused reply alone is enough to return"):return
    verify(round_controller.map_letter_notes()==[round_controller.mailbag_note()] and not round_controller.has_mail_to_present(),"bag and map agree on the unfinished conversation")
    if not await click("OpenTasks"):return
    await settle(.45)
    await shot("cici-return-trip")
    if not await click("FollowPencil"):return
    await wait_ready()
    if not verify(round_controller.at("community_center") and round_controller.pencilled_stop().is_empty() and not is_instance_valid(host.modal),"the return link only walks to cici"):return
    round_controller.open_current()
    await wait_ready()
    if not verify(node("PresentEnvelope")==null and node("CampaignConversation")!=null,"resume directly from the task"):return
    verify(node("SpokenLine").get_parsed_text()==stopped and node("Speaker").text==speaker,"same passage on direct return")
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(j.collect_mail("war_letter",["war_letter","cici_forward","blank"]) and j.load_journey() and j.current_id()=="war_letter","switch envelopes and reload"):return
    round_controller.mount()
    verify("cici" not in round_controller.map_letter_note() and "cici" in round_controller.mailbag_note("cici_forward"),"the other letter has its own map while the bag remembers cici")
    if not verify(round_controller.resume_visit("community"),"return via the waiting resident"):return
    await wait_ready()
    if not verify(j.token()=="cici_forward:2" and node("PresentEnvelope")==null and node("CampaignConversation")!=null,"no repeat handoff after switching"):return
    verify(node("SpokenLine").get_parsed_text()==stopped and node("Speaker").text==speaker,"original passage after switching")
    await shot("cici-resumed")
    for i in 24:
        if node("CampaignConversation")==null or j.token()!="cici_forward:2":break
        if not await click("AdvanceDialogue"):return
        await settle(.2)
    await wait_ready()
    verify(j.load_journey() and j.state.events.cici_forward.done and j.state.events.cici_forward.choices.has("2"),"finish and persist the delivery only at the last line")

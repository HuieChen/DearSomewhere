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

func run() -> void:
    var en := "--english" in OS.get_cmdline_user_args()
    root.size = Vector2i(1600,900) if en else Vector2i(1280,720)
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
    j.new_journey()
    host._post_office_room(1)
    await settle(.4)
    await open_job("cici_forward")
    if not verify(is_instance_valid(node("Reconciliation")),"forwarding board opens after the earlier delivery"):
        quit(1)
        return
    verify(node("CampaignFinish").disabled,"empty forwarding label cannot file")
    await shot("register-start")
    await click("PeelStub")
    await click("Door_2")
    await click("Register_2")
    verify(node("CampaignFinish").disabled,"an address and entrance alone cannot file a forwarding case")
    await click("Boundary_4")
    await click("CampaignFinish")
    verify(j.token()=="cici_forward:1" and not node("CampaignNotice").text.is_empty(),"a later entry for another reference cannot supply the boundary")
    await click("Boundary_3")
    for boundary in [5,6]:
        await click("Boundary_"+str(boundary))
        await click("CampaignFinish")
        verify(j.token()=="cici_forward:1","parcels and void orders cannot end forwarding")
    await click("Boundary_3")
    for row in [0,1,3,5,6]:
        await click("Register_"+str(row))
        await click("CampaignFinish")
        verify(j.token()=="cici_forward:1" and not node("CampaignNotice").text.is_empty(),"wrong forwarding record stays editable: "+str(row))
    await click("Register_2")
    await click("Door_1")
    await click("CampaignFinish")
    verify(j.token()=="cici_forward:1","right record with wrong entrance stays open")
    await key(KEY_ESCAPE)
    await settle(.4)
    host.campaign.open_current()
    await settle(.3)
    verify(host.modal.answer.entry==2 and host.modal.answer.boundary==3 and host.modal.answer.door==1 and host.modal.answer.peeled,"reopening preserves the marked record, corner and door")
    node("Door_2").grab_focus()
    await key(KEY_ENTER)
    await shot("forward")
    if not verify(is_instance_valid(node("ForwardingLabel")),"the completed slip can be carried"):quit(1);return
    var stamp_from:=node("ForwardingLabel").get_global_rect().get_center()
    var stamp_to:=node("ForwardingLabelSeat").get_global_rect().get_center()
    await slide_on_desk(stamp_from,stamp_from+Vector2(0,62))
    verify(j.token()=="cici_forward:1" and is_instance_valid(node("ForwardingLabel")),"letting go off the envelope leaves the routing proof editable")
    await slide_on_desk(stamp_from,stamp_to)
    verify(j.token()=="cici_forward:2","forwarded to the authored address")
    var notes:Array=host.campaign._observed_facts("cici_forward",en)
    verify(notes.any(func(line:String):return ("Ref. 47" in line or "47 号" in line) and "9" in line and "16" in line and "12" in line),"the confirmed dates enter Anne’s field notes")
    var preview := Control.new()
    root.add_child(preview)
    host.campaign.place_carried_exterior(preview,"cici_forward",Rect2(40,70,445,242))
    verify(preview.find_child("FiledForwardingLabel",true,false)!=null,"the revised address travels on the carried envelope")
    preview.queue_free()
    await settle(.6)
    if is_instance_valid(host.modal):host._close()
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
    verify(restored.state.events.cici_forward.choices["1"].door == 2,"forwarded entrance restored from disk")
    verify(restored.state.events.cici_forward.choices["1"].boundary == 3,"the next change remains attached to the submitted reasoning")
    var forward: Dictionary = j.event("cici_forward").steps[1]
    verify(Work.discrepancy("forward",Work.initial("forward",{"actions":forward.actions},forward))=="","completed old labels survive migration")
    verify(Work.initial("forward",{"actions":[forward.actions[0]]},forward).peeled,"old in-progress labels preserve handled state")
    print("POSTAL_RECONCILIATION checks=",checks," failures=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)


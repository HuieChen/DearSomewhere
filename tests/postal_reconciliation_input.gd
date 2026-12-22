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

func _date_point(id:int) -> Vector2:
    # Read the printed date, not the explicit check cell. Each ref. retains
    # its original ID even when two entries have the same calendar day.
    var body := node("ForwardDates")
    var x := (body.get_global_transform()*Vector2(28,0)).x
    return Vector2(x,node("Register_"+str(id)).get_global_rect().get_center().y)

func _date_button(point:Vector2,down:bool,button:MouseButton=MOUSE_BUTTON_LEFT,cancelled:=false) -> void:
    var event := InputEventMouseButton.new()
    event.position = root.get_final_transform()*point
    event.global_position = event.position
    event.button_index = button
    event.pressed = down
    event.canceled = cancelled
    Input.parse_input_event(event)
    Input.flush_buffered_events()
    await process_frame

func _date_move(point:Vector2) -> void:
    var motion := InputEventMouseMotion.new()
    motion.position = root.get_final_transform()*point
    motion.global_position = motion.position
    motion.button_mask = MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(motion)
    Input.flush_buffered_events()
    await process_frame

func _register_recovery()->void:
    var j=host.campaign.journey
    var slot:String=j.path
    var before:=FileAccess.get_file_as_bytes(slot)
    var bad:=slot+".unwritable"
    var blocker:=FileAccess.open(bad,FileAccess.WRITE)
    if not verify(blocker!=null,"make a file in the isolated slot for the retry case"):return
    blocker.close()
    j.path=bad+"/child.json"
    await click("Register_4")
    j.path=slot
    verify(FileAccess.get_file_as_bytes(slot)==before and j.token()=="cici_forward:1","failed mark preserves the verified slot")
    verify(host.modal.answer.entry==2 and host.modal.answer.boundary==3 and not host.modal.table_saving and not host.modal.locked,"failed write restores both marks and input")
    verify(not node("CampaignNotice").text.is_empty(),"the failed mark has a retry cue")
    var sheet:=node("ForwardDates")
    for key_name in ["Register_1","Boundary_2","Register_2","Boundary_3"]:
        var p:=node(key_name).get_global_rect().get_center()
        await _date_button(p,true)
        await _date_button(p,false)
    await settle(.4)
    verify(sheet==node("ForwardDates") and node("CampaignNotice").text.is_empty(),"retry edits the same page and clears the warning")
    var reload:=Journey.new()
    reload.path=slot
    if verify(reload.load_journey(),"reload the verified forwarding draft"):
        var marks:Dictionary=reload.work("cici_forward").get("answer",{})
        verify(marks.get("entry",-1)==2 and marks.get("boundary",-1)==3 and marks.get("door",-1)==2,"rapid changes preserve both final dates and the chosen door")

    var verified:=FileAccess.get_file_as_bytes(slot)
    j.path=bad+"/child.json"
    await click("CampaignFinish")
    j.path=slot
    verify(j.token()=="cici_forward:1" and FileAccess.get_file_as_bytes(slot)==verified,"failed label never advances or replaces the last draft")
    verify(not host.busy and not host.modal.locked and not node("CampaignNotice").text.is_empty(),"failed label stays editable with a retry cue")
    await click("Boundary_3")

func _date_gestures() -> bool:
    var j = host.campaign.journey
    var guide := node("ForwardingInstructions") as Label
    for line in guide.text.split("\n"):
        var width := guide.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,guide.get_theme_font_size("font_size")).x
        verify(width<=guide.size.x,"date gesture directions fit the paper")
    await click_at(_date_point(2))
    verify(host.modal.answer.get("entry",-1)==2 and host.modal.answer.get("boundary",-1)==-1,"first date tap marks only the active order")
    await click_at(_date_point(2))
    verify(host.modal.answer.get("boundary",-1)==-1,"a double tap cannot mark the same day twice")
    await click("Register_2")
    verify(node("CampaignFinish").disabled,"an address and entrance alone cannot file a forwarding case")
    await click_at(_date_point(3))
    verify(host.modal.answer.get("entry",-1)==2 and host.modal.answer.get("boundary",-1)==3,"two taps fill separate dates")
    var before := FileAccess.get_file_as_bytes(j.path)
    var start := _date_point(0)
    var stop := _date_point(4)
    var outside := start-Vector2(0,42)
    await slide_on_desk(start,outside)
    await slide_on_desk(outside,stop)
    await slide_on_desk(start,start+Vector2(92,0))
    verify(before==FileAccess.get_file_as_bytes(j.path),"empty space and a sideways stroke cannot change a mark")
    for reason in ["right","escape","focus","outside","cancel"]:
        var body := node("ForwardDates")
        await _date_button(start,true)
        await _date_move(stop)
        # Observe the actual drawn bracket after the input batch, including
        # the first gesture after focus loss. Keep all cancellation assertions.
        if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
        if not verify(is_instance_valid(body) and body.dragging and body.first!=body.last,"preview a pencil bracket before "+reason):return false
        if reason=="right":await shot("forward-drag")
        verify(before==FileAccess.get_file_as_bytes(j.path),"the pencil preview is never committed")
        match reason:
            "right":
                await _date_button(stop,true,MOUSE_BUTTON_RIGHT)
                await _date_button(stop,false,MOUSE_BUTTON_RIGHT)
            "escape":await key(KEY_ESCAPE)
            "focus":body.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
            "outside":
                await _date_move(outside)
                await _date_move(stop)
        await _date_button(stop,false,MOUSE_BUTTON_LEFT,reason=="cancel")
        await settle(.08)
        if not verify(is_instance_valid(body) and body.first<0 and before==FileAccess.get_file_as_bytes(j.path),"cancel without changing either date: "+reason):return false
    var revisions := []
    node("Reconciliation").revised.connect(func(changes:Dictionary,_cue:String,_target:String):revisions.append(changes))
    await slide_on_desk(_date_point(3),_date_point(2))
    verify(revisions==[{"entry":3,"boundary":2}] and j.token()=="cici_forward:1","reverse drag is one editable revision, never sorted or submitted")
    await click("CampaignFinish")
    verify(j.token()=="cici_forward:1" and not node("CampaignNotice").text.is_empty(),"backwards dates can be corrected")
    await slide_on_desk(_date_point(1),_date_point(2))
    verify(host.modal.answer.get("entry",-1)==1 and host.modal.answer.get("boundary",-1)==2,"different records on June 9 remain separate")
    node("Register_0").grab_focus()
    await key(KEY_ENTER)
    verify(host.modal.answer.get("entry",-1)==0 and host.modal.answer.get("boundary",-1)==2,"keyboard can correct the first date independently")
    node("Boundary_4").grab_focus()
    await key(KEY_ENTER)
    verify(host.modal.answer.get("entry",-1)==0 and host.modal.answer.get("boundary",-1)==4,"keyboard can correct the second date independently")
    await slide_on_desk(_date_point(2),_date_point(3))
    var stored:Dictionary = j.work("cici_forward").get("answer",{})
    verify(stored.get("entry",-1)==2 and stored.get("boundary",-1)==3 and j.token()=="cici_forward:1","connecting dates saves the pair without applying the label")
    await _register_recovery()
    await shot("forward-pair")
    return true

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
    j.new_journey()
    host._post_office_room(1)
    await settle(.4)
    await open_job("cici_forward")
    if not verify(is_instance_valid(node("Reconciliation")),"forwarding board opens after the earlier delivery"):
        quit(1)
        return
    verify(node("CampaignFinish").disabled,"empty forwarding label cannot file")
    await check_return_tab()
    var submit:=node("CampaignFinish") as Button
    verify(submit.size.y>=60 and not submit.get_theme_stylebox("disabled") is StyleBoxEmpty,"label has a visible seat even before choosing dates")
    for cell in node("ForwardDates").get_parent().get_children():
        if not cell is Label:continue
        var points:int=cell.get_theme_font_size("font_size")
        var w:float=cell.get_theme_font("font").get_string_size(cell.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
        verify(points>=17 and w<=cell.size.x and cell.get_line_height()<=cell.size.y,"full register entry fits "+cell.text)
    await shot("register-start")
    await click("PeelStub")
    await click("Door_2")
    if not await _date_gestures():
        print("POSTAL_RECONCILIATION checks=",checks," failures=",errors)
        host.sound.shutdown()
        quit(1)
        return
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
    verify(restored.state.events.cici_forward.choices["1"].door == 2,"forwarded entrance restored from disk")
    verify(restored.state.events.cici_forward.choices["1"].boundary == 3,"the next change remains attached to the submitted reasoning")
    var forward: Dictionary = j.event("cici_forward").steps[1]
    verify(Work.discrepancy("forward",Work.initial("forward",{"actions":forward.actions},forward))=="","completed old labels survive migration")
    verify(Work.initial("forward",{"actions":[forward.actions[0]]},forward).peeled,"old in-progress labels preserve handled state")
    print("POSTAL_RECONCILIATION checks=",checks," failures=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)


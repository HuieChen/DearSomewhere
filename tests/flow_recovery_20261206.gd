extends "res://tests/five_day_playthrough.gd"
const Solutions=preload("res://tests/five_day_state_smoke.gd")
## Regression: real nested modal input, interrupted inspection, and bedtime recovery.
const State=preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    create_timer(140).timeout.connect(func():printerr("FLOW RECOVERY TIMEOUT");quit(2))
    root.size=Vector2i(1280,720) if "--english" in OS.get_cmdline_user_args() else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var channel:="user://qa/flow-recovery-%d/"%Time.get_ticks_usec()
    host.core.save_path=channel+"exploration.json"
    host.preferences.path=channel+"preferences.json"
    var journey=host.campaign.journey
    journey.path=channel+"campaign.json"
    host.core.new_game();verify(journey.new_journey(),"isolated journey")
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant";journey.state.intro_seen=true
    for step_index in [2,3]:
        verify(journey.submit("grandmother:"+str(step_index),Solutions.solve(journey.current_step()),"post_office").is_empty(),"private page %d"%step_index)
    host._post_office_room(0);await settle(.5)
    await click("OpeningMossnerBubble")
    for i in 40:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk" and journey.token()=="mayor:0","Mossner leaves actual uncollected mail within reach"):
        host.queue_free();await process_frame;quit(1);return
    verify(node("OpeningToolGuide")==null,"actual handover is not interrupted by old practice pages")
    await key(KEY_ESCAPE)
    var handover:String=journey.token()
    await save_and_continue()
    verify(journey.token()==handover and not journey.state.events.mayor.get("collected",false),"uncollected handover survives title and continue")
    verify(node("DeskLetter_grandmother")==null and node("DeskLetter_mayor")!=null and node("DeskLetter_offer")!=null,"both public items remain on the counter after continue")
    await key(KEY_B)
    var bag_slot:=""
    for button:BaseButton in host.modal.find_children("*","BaseButton",true,false):
        if button.has_meta("bag_index") and host._bag_entries[int(button.get_meta("bag_index"))].id=="campaign:childhood_photo":bag_slot=button.name
    verify(not bag_slot.is_empty(),"carried childhood photo has a real bag slot")
    if not bag_slot.is_empty():await click(bag_slot)
    if verify(node("KeptPhotoViewer")!=null,"bag opens photograph"):
        await click("PhotoTurn");await settle(.4);await click("SheetAction_0")
    verify(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel","putting away the print returns to the bag")
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(host.modal) and host.view=="post_office_room","nested bag close returns to the same post office")
    verify(journey.token()==handover and not journey.state.events.mayor.get("collected",false),"tool use does not collect or advance the waiting letter")
    await key(KEY_T);await click("OpenMailRecords")
    verify(node("BackToTasks")!=null,"task paper has a return corner")
    await click("BackToTasks");verify(node("OpenMailRecords")!=null,"return corner shows the front of the task paper")
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(host.modal) and host.view=="post_office_room","task paper closes to the same room")
    await click("OpenSettings");verify(node("SettingsQuitGame")==null,"no quit from settings");await click("CloseSettings");await settle(.5)
    verify(not is_instance_valid(host.modal) and host.view=="post_office_room","closing settings keeps the same room")
    verify(journey.token()==handover,"settings do not advance campaign")
    await key(KEY_E)
    if verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","return to the actual waiting pile"):
        var letter:=host.modal.get_node("DeskLetter_mayor") as Control
        await click_at(letter.get_global_transform()*Vector2(69,120));await settle(.5)
        verify(journey.state.events.mayor.get("collected",false) and journey.token()=="mayor:0","actual envelope pickup is committed before opening")
        await key(KEY_ESCAPE)
        var picked_events:Dictionary=journey.state.events.duplicate(true)
        for round_trip in 2:
            await save_and_continue()
            verify(journey.state.events==picked_events,"repeated continue neither repeats pickup nor advances the unopened letter")
            verify(node("DeskLetter_grandmother")==null and node("DeskLetter_mayor")==null and node("DeskLetter_offer")!=null,"collected letter stays off the counter while the other originals stay put")
            await key(KEY_B)
            var owned:int=0
            for entry:Dictionary in host._bag_entries:
                if entry.get("id","")=="mayor":owned+=1
            verify(owned==1,"the picked envelope appears exactly once in the bag")
            await key(KEY_ESCAPE)
    await key(KEY_B);host._world("community_center");await settle(.6)
    verify(node("OpeningToolGuide")==null and host.view=="world","room departure never resurrects an obsolete guide")
    # A valid end-of-day fixture isolates attic input from delivery puzzle coverage.
    verify(journey.new_journey(),"fresh evening fixture")
    journey.state.intro_seen=true
    for step_index in 60:
        if journey.day_complete():break
        var step:Dictionary=journey.current_step()
        if step.get("handoff_item","")=="bone":journey.give_bone(journey.token(),step.place)
        verify(journey.submit(journey.token(),Solutions.solve(step),step.place).is_empty(),"valid day-one checkpoint step %d"%step_index)
    verify(journey.day_complete(),"valid completed first day")
    host.campaign._build_loft();await settle(.5)
    await click("CampaignSleep")
    verify(is_instance_valid(host.modal),"blocked bed gives visible feedback")
    await shot("bed-feedback")
    verify(journey.state.day==1,"blocked bed never advances day")
    await key(KEY_ESCAPE);await settle(.3)
    verify(node("AtticObject_0").has_focus(),"closing bed thought focuses the unread photograph")
    await click("AtticObject_0");await settle(.4);await key(KEY_ESCAPE)
    verify(0 not in journey.state.attic.get("1",[]),"Escape from uncollected photograph does not collect it")
    await click("AtticObject_0");await click("SheetAction_0")
    verify(0 in journey.state.attic.get("1",[]),"photograph is collected only by putting it away")
    await click("AtticObject_1");await settle(.4);await key(KEY_ESCAPE)
    verify(1 in journey.state.attic.get("1",[]),"Escape puts the inspected ordinary object away")
    journey.state.attic["1"].erase(1);verify(journey.save(),"reset ordinary object for failed save probe")
    await click("AtticObject_1");await settle(.4)
    var good:String=journey.path
    var blocker:=channel+"blocked"
    FileAccess.open(blocker,FileAccess.WRITE).store_string("not a directory")
    journey.path=blocker+"/campaign.json"
    await key(KEY_ESCAPE)
    verify(node("LoftObjectView")!=null and 1 not in journey.state.attic.get("1",[]),"failed inspection save stays open without credit")
    journey.path=good
    if node("LoftObjectView")==null:await click("AtticObject_1")
    await click("CloseAtticObject")
    verify(journey.can_sleep(),"close button also puts the inspected object away")
    await shot("attic-ready-for-bed")
    if not journey.can_sleep():host._close();journey.inspect_attic(0);journey.inspect_attic(1)
    await click("CampaignSleep");await wait_ready()
    verify(journey.state.day==2 and host.view=="post_office_room","bed advances exactly one morning")
    var restored=State.new();restored.path=good
    verify(restored.load_journey() and int(restored.state.day)==2 and restored.state.attic.get("1",[]).size()==2,"morning and inspection survive reload without duplicates")
    var report:={"checks":checks,"failures":errors,"locale":host.preferences.values.language}
    FileAccess.open(evidence.path_join("result.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("FLOW_RECOVERY ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    var drain_deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<drain_deadline:
        await process_frame
    if host.sound.has_pending_playbacks():push_error("Audio still playing during teardown")
    host.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)

func save_and_continue()->void:
    await key(KEY_ESCAPE);await click("SheetAction_2");await wait_ready()
    verify(host.view=="title","save and title succeeds")
    await resume_from_cover();await wait_ready()
    verify(host.view=="post_office_room","continue returns to the post office")

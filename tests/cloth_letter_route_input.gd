extends "res://tests/five_day_playthrough.gd"
## Follow the printed bus route from pickup to a signed delivery, with a reload.

func run() -> void:
    var en := "--qa-language=en" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(1280,720) if en else Vector2i(1920,1080)
    root.content_scale_size = Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.preferences.values.text_speed = "instant"
    host.preferences.set_value("language","en" if en else "zh")
    var journey = host.campaign.journey
    journey.path = "user://qa/cloth-route.json"
    journey.new_journey()
    host.core.new_game()
    journey.state.day = 3
    journey.state.intro_seen = true
    journey.state.briefings = {"3":true}
    for dependency in journey.event("blank").after:
        journey.state.events[dependency].step = journey.event(dependency).steps.size()
        journey.state.events[dependency].done = true
    host._post_office_room(0)
    await settle(.8)
    var letter := node("DeskLetter_blank")
    var edge:Vector2 = letter.footprint[1].lerp(letter.footprint[2],.5)
    await shot("00-counter")
    await click_at(letter.get_global_transform()*(letter.size*.5 + (edge-letter.size*.5)*.7))
    await settle(.6)
    if is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk":
        letter = host.modal.get_node("DeskLetter_blank")
        await click_at(letter.get_global_transform()*(letter.size*.5))
        await settle(.6)
    await wait_ready()
    if not verify(journey.token()=="blank:0" and node("InspectMark")!=null,"the cloth envelope goes straight to inspection"):
        await shot("pickup-interrupted")
        quit(1);return
    verify(node("LoopBusTicket")==null and node("SealedAddressWork")==null and node("ClothRouteInk")!=null,"the route is printed on the cloth, no loose ticket")
    if node("ClothRouteInk")!=null:verify(node("ClothRouteInk").text==("Town Loop" if en else "环镇线"),"inscription matches the selected language")
    var desk = node("InspectMark").get_parent()
    verify(node("CampaignDocument")==null and node("DrawOutLetter")==null,"exterior inspection keeps private correspondence sealed")
    verify(not desk.found and node("CampaignFinish").disabled,"quiet desk before inspection")
    await shot("01-sealed-envelope")
    await inspect_detail()
    verify(desk.found and not node("CampaignFinish").disabled,"one look at the route is enough")
    await shot("02-examined")
    await key(KEY_ESCAPE)
    if node("CampaignFinish")!=null:await key(KEY_ESCAPE)
    await wait_ready()
    verify(journey.load_journey(),"unfinished examination reloads from disk")
    host.campaign.show_mail_records()
    await settle(.4)
    var notes:=node("CampaignJournalText") as RichTextLabel
    if not verify(notes!=null,"task slip opens the field record"):quit(1);return
    var imprint:String="Town Loop" if en else "环镇线"
    verify(imprint in notes.text and "milk-tea" not in notes.text and "杯印" not in notes.text,"only the route goes in the record")
    await key(KEY_ESCAPE)
    host.campaign.open_current()
    await settle(.5)
    if not verify(node("InspectMark")!=null,"resume examining a collected letter"):quit(1);return
    desk = node("InspectMark").get_parent()
    verify(desk.found and not node("CampaignFinish").disabled,"returning preserves the actual finding")
    await click("CampaignFinish")
    await settle(.6)
    verify(journey.token()=="blank:1" and journey.delivery_record("blank:2").is_empty(),"checking a trace leaves the envelope undelivered")
    verify(journey.current_step().place=="bus_stop" and imprint in host.campaign.round_question(),"the route matches the cloth, no stop at the food truck")
    if not await travel("bus_stop"):quit(1);return
    verify(host.campaign.resident_present("FoodTruckGuest") and host.campaign.at("bus_stop"),"recipient waits by the bus stop")
    await shot("03-loop-stop")
    var guest := node("Talk_Supplied_Chenyuan")
    if not verify(is_instance_valid(guest) and guest.is_visible_in_tree(),"street guest has a visible interaction"):quit(1);return
    var target:Vector2 = guest.get_global_transform_with_canvas()*(guest.size*.5)
    await click_at(target)
    for tick in 32:
        if node("PresentEnvelope")!=null:break
        await settle(.2)
    if not await click("PresentEnvelope"):quit(1);return
    var original_path:String=journey.path
    var before:=FileAccess.get_file_as_bytes(original_path)
    var target_button:=node("OfferToResident")
    if not verify(is_instance_valid(target_button),"recipient can receive the letter"):quit(1);return
    var point:=root.get_final_transform()*target_button.get_global_rect().get_center()
    for pressed in [true,false]:
        var input:=InputEventMouseButton.new()
        input.position=point
        input.global_position=point
        input.button_index=MOUSE_BUTTON_LEFT
        input.pressed=pressed
        Input.parse_input_event(input)
        await process_frame
    await settle(.06)
    verify(is_instance_valid(host.modal) and host.modal.get_meta("offering",false),"cancel inside the handoff")
    await click("ClosePresentEnvelope")
    await settle(.15)
    verify(journey.token()=="blank:1" and not journey.work("blank").has("asked") and FileAccess.get_file_as_bytes(original_path)==before,"taking back the letter cancels both effects")
    var snapshot:Dictionary=journey.state.duplicate(true)
    journey.path=original_path.path_join("blocked.json")
    var failed:String=journey.submit("blank:1",{"choice":"chen"},"bus_stop")
    journey.path=original_path
    verify(not failed.is_empty() and not journey.last_error.is_empty() and journey.state==snapshot and FileAccess.get_file_as_bytes(original_path)==before,"failed checkpoint restores the complete previous state")
    host.campaign.open_current()
    if not await click("PresentEnvelope") or not await click("OfferToResident"):quit(1);return
    await settle(.25)
    var retry:=preload("res://scripts/campaign/five_day_state.gd").new()
    retry.path=original_path
    verify(retry.load_journey() and not retry.recovered_backup and retry.token()=="blank:2" and retry.state.events.blank.work.get("1",{}).get("asked","")=="尘缘" and retry.state.events.blank.choices.get("1",{}).get("choice","")=="chen","retry and reload preserve the witness and choice together")
    verify(FileAccess.get_file_as_bytes(original_path+".bak")==before,"one backup still holds the checkpoint from before the handoff")
    verify(journey.token()=="blank:2" and node("AdvanceDialogue")!=null,"guest begins the authored conversation after seeing the envelope")
    verify(journey.delivery_record("blank:2").is_empty(),"receipt waits for the recipient's confirmation")
    await settle(.72)
    await shot("04-recipient")
    for turn in 30:
        if journey.token()!="blank:2":break
        await key(KEY_SPACE)
    var restored = load("res://scripts/campaign/five_day_state.gd").new()
    restored.path = journey.path
    verify(restored.load_journey() and not restored.delivery_record("blank:2").is_empty(),"completed delivery survives reload")
    verify(not restored.state.events.blank.choices["0"].has("trace_marks"),"no obsolete ticket record is required")
    print("CLOTH_ROUTE checks=",checks," failures=",errors.size()," ",errors)
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

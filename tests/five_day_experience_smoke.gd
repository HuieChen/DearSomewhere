extends "res://tests/five_day_playthrough.gd"
## Isolated checkpoint fixtures for close/resume, time-of-day, floor topology and chess.
const Solutions=preload("res://tests/five_day_state_smoke.gd")
func seed_until(event_id:String)->void:
    host._close()
    var journey=host.campaign.journey
    journey.new_journey();journey.state.intro_seen=true
    var guard:=0
    while journey.current_id()!=event_id and guard<150:
        guard+=1
        if journey.day_complete():
            for i in journey.catalog.nights[int(journey.state.day)-1].objects.size():journey.inspect_attic(i)
            journey.sleep();continue
        if journey.token()=="war_letter:0":
            if not verify(journey.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"pick up the old letter"):return
            continue
        var current:Dictionary=journey.current_step()
        if current.get("handoff_item","")=="bone":
            if not verify(journey.give_bone(journey.token(),current.place),"fixture bone handoff"):return
        if journey.token()=="food_application:2":
            if not verify(journey.remember("food_application","stash_recovered",true),"fixture recovers the food stash"):return
        var answer:=Solutions.solve(current)
        if journey.token()=="returned_mayor:0":answer.return_disposition="signed_return"
        var error:String=journey.submit(journey.token(),answer,current.place)
        if not verify(error.is_empty(),"fixture checkpoint "+journey.token()):break
    host.campaign.sync_time()
func run()->void:
    root.unfocusable=true;root.size=Vector2i(1600,900);root.content_scale_size=Vector2i(1600,900)
    root.title="Dear Somewhere experience fixture QA"
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var stamp:=str(Time.get_ticks_usec())
    host.core.save_path="user://qa/five-day-experience/"+stamp+"/legacy.json"
    host.campaign.journey.path="user://qa/five-day-experience/"+stamp+"/campaign.json"
    host.preferences.path="user://qa/five-day-experience/"+stamp+"/preferences.json"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    if not verify(host.campaign.journey.new_journey(),"create isolated journey"):quit(1);return
    host.campaign.begin_arrival()
    await settle(.6)
    await click("TalkToOpeningMossner")
    await wait_ready()
    if not verify(host.view=="post_office_room" and node("AdvanceDialogue")!=null,"clicking Mossner starts the postal conversation"):
        quit(1);return
    var token: String = host.campaign.journey.token()
    await key(KEY_ESCAPE)
    verify(host.campaign.journey.token()==token,"closing conversation does not deliver mail")
    await click("TalkToOpeningMossner")
    for turn in 60:
        if host.campaign.journey.token()!="grandmother:0":break
        if node("AdvanceDialogue")!=null:await click("AdvanceDialogue")
        else:await key(KEY_SPACE)
    if not is_instance_valid(host.modal) or host.modal.name!="DailyMailDesk":host.campaign.open_desk()
    await settle(.4)
    if not verify(is_instance_valid(host.modal) and host.modal.has_node("DeskLetter_grandmother"),"personal letter rests on the counter"):
        quit(1);return
    var letter:=host.modal.get_node("DeskLetter_grandmother") as Control
    await click_at(letter.get_global_transform()*Vector2(69,120))
    await unwind_cord(node("FirstLetterSeal"))
    await settle(.65)
    var sheet:=node("FirstLetterSheet")
    if not verify(is_instance_valid(sheet),"the released cord exposes the first sheet"):
        quit(1);return
    var lip:Vector2=sheet.get_global_transform()*Vector2(518,124)
    await slide_on_desk(lip,lip+Vector2(0,-115))
    await settle(.65)
    await click_at(node("FirstLetterSheet").get_global_transform()*Vector2(518,135))
    await settle(.5)
    await click("PageNext");await key(KEY_ESCAPE)
    await host._save_to_title();await settle();await resume_from_cover();await wait_ready()
    host.campaign.open_current();await settle()
    if not verify(is_instance_valid(node("PagePrevious")) and host.modal.answer.get("page")==1,"read page restores through title and Continue"):
        quit(1);return
    await key(KEY_ESCAPE)
    seed_until("grandmother")
    host.core.state.location="chess_stall";host._world("chess_stall");await settle(.5)
    var road=host._street_road
    verify(absf(road.display_minute-540.0)<1,"the same street starts in the morning")
    await shot("story_morning")
    seed_until("offer")
    host._save()
    await settle(.65)
    verify(road.display_minute>540.0 and road.display_minute<float(host.core.state.minute),"post-delivery light blends on the same street")
    await settle(.95)
    verify(absf(road.display_minute-720.0)<1,"postal progress brings the noon sky")
    await shot("story_noon")
    seed_until("music_found")
    host._save()
    await settle(1.6)
    verify(int(host.core.state.minute)>=1185,"first music investigation is at night")
    verify(absf(host._street_road.display_minute-float(host.core.state.minute))<1,"street uses narrative night clock")
    await shot("first_evening_street")
    var before:int=host.core.state.minute;await settle(.5)
    verify(host.core.state.minute==before,"idle exploration has no time pressure")
    seed_until("returned_mayor")
    host._post_office_room(1);await settle()
    verify(int(host.core.state.minute)==540,"next day starts in morning")
    await click("AtticEntry");await wait_ready()
    verify(host.view=="postal_loft","stairs lead to actual second-floor view")
    await click("CampaignSleep")
    verify(int(host.campaign.journey.state.day)==2,"cannot sleep past unfinished work")
    await host._save_to_title();await settle();await resume_from_cover();await wait_ready()
    verify(host.view=="postal_loft","Continue restores second floor")
    await click("LoftDownstairs");await wait_ready()
    verify(host.view=="post_office_room" and host.post_office_room_index==1,"stairs return to postal right room")
    host.core.state.location="chess_stall";host._world("chess_stall");await settle()
    await click("ChessConversation");await settle(1)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="ChessInvitation","the guest speaks before a game"):
        quit(1);return
    await key(KEY_ESCAPE);await settle(.4)
    verify(not is_instance_valid(host.modal),"leave the invitation with the letter still in hand")
    seed_until("somewhere")
    host._post_office_room(1);host.campaign.open_current();await settle()
    await settle(.65)
    host.modal.office.desk.insert("aic_25825",Vector2(225,318))
    host.modal.office.desk.pick_tool("type")
    host.modal.editor.text="写到一半，明天再接着写。";host.modal.editor.text_changed.emit()
    await key(KEY_ESCAPE);await host._save_to_title();await settle();await resume_from_cover();await wait_ready()
    await key(KEY_B);await click("BagLettersTab")
    verify(host.modal.editor.text=="写到一半，明天再接着写。","unsent letter draft survives Continue")
    verify(host.modal.office.desk.leaf().layers.size()==1 and host.modal.office.desk.leaf().layers[0].id=="aic_25825", "collage survives Continue")
    verify(not host.campaign.journey.state.finished,"draft is not a posted letter")
    await key(KEY_ESCAPE)
    print("FIVE_DAY_EXPERIENCE checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free();await process_frame;await process_frame
    quit(0 if errors.is_empty() else 1)

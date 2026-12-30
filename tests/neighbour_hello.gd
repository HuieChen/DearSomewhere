extends "res://tests/resident_detours.gd"
## Use normal street input, including the actors’ own approach bubbles.
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    var en_locale:="en" if english else "zh"
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/neighbour/world.json"
    host.preferences.path="user://qa/neighbour/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/neighbour/campaign.json"

    verify(root.size==Vector2i(1280,720) if english else root.size==Vector2i(960,540),"requested viewport")
    await carrying_a_letter()
    if errors.is_empty():await take_a_tip()
    if errors.is_empty():await at_the_counter()
    if errors.is_empty():await on_the_next_day()
    if errors.is_empty():await quiet_steps()
    print("NEIGHBOUR_HELLO ",en_locale," ",checks," ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))

func carrying_a_letter()->void:
    await start_route("cat_letter",1,2)
    if not await travel("grocery") or not await approach("grocer"):return
    if not verify(node("PresentEnvelope")!=null and node("NeighbourHello")!=null,"either chat or show the letter"):return
    var hello:=node("NeighbourHello")
    verify(not hello.get_global_rect().intersects(node("PresentEnvelope").get_global_rect()),"two separate targets")
    verify(node("PresentEnvelope").has_focus(),"keyboard still goes straight to the envelope")
    await shot("01-street")
    if node("ReadCarriedObservations")!=null:
        if not await click("ReadCarriedObservations"):return
        verify(not hello.is_visible_in_tree(),"no invitation on top of open notes")
        if not await click("ReadCarriedObservations"):return
    if not await click("PresentEnvelope"):return
    verify(not hello.is_visible_in_tree() and node("OfferToResident").is_visible_in_tree(),"letter in hand hides the hello")
    if not await click("PresentEnvelope"):return
    if not await click("NeighbourHello"):return
    await settle(.35)
    if not verify(node("ReadDialogue")!=null,"street talk opens in one tap"):return
    await shot("02-mingming")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(not host.campaign._unheard_hello("grocer").is_empty(),"leaving early does not spend a story")
    if not await approach("grocer") or not await click("NeighbourHello") or not await finish_speech():return
    await wait_ready()
    verify(journey.token()=="cat_letter:1" and host.campaign._heard_referrals(journey.token(),journey.work("cat_letter")).is_empty(),"a hello is not an address or a delivery")
    verify(journey.load_journey() and host.campaign._unheard_hello("grocer").is_empty(),"a finished story rests across reload")
    if not await approach("grocer"):return
    verify(node("NeighbourHello")==null and node("PresentEnvelope")!=null,"no nagging on return")
    if not await show_carried_letter() or not await finish_speech():return
    await map_says("海阶居民楼","seaside residences")
    var road=host._street_road
    var before:=int(journey.state.minute)
    if not await travel("food_truck"):return
    verify(road==host._street_road,"a nearby stop keeps the same street")
    verify(int(host.core.state.minute)==before and int(journey.state.minute)==before,"a nearby stop keeps the saved time")
    verify(journey.load_journey() and journey.token()=="cat_letter:1","arrive safely with the same letter")
    await map_says("海阶居民楼","seaside residences")

func take_a_tip()->void:
    await start_route("cat_letter",1,2)
    if not await travel("grocery") or not await approach("grocer"):return
    var c=host.campaign
    verify(c._spoken_stop("offer:1","Maya")=="" and c._spoken_stop("rae:1","Maya")=="" and c._spoken_stop("returned_mayor:1","咸鱼")=="","a memory without a destination is never a trip")
    verify(c._spoken_stop("cat_letter:1","cici")=="" and c._spoken_stop("anonymous:3","cici")=="","no route from guesses or seasonal notices")
    verify(c._spoken_stop("war_letter:2","cici")=="" and c._spoken_stop("music_home:2","cici")=="" and c._spoken_stop("music_home:2","咸鱼")=="chess_stall","only a named address is a walk")
    host.preferences.values.text_speed="normal"
    if not await show_carried_letter():return
    var walk:=node("FollowSpokenStop")
    if not verify(walk!=null and not walk.visible,"the first words do not disclose the destination"):return
    if not verify(c.pencilled_stop().is_empty(),"no record before hearing"):return
    await settle(.4)
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(c.at("grocery") and c.pencilled_stop().is_empty(),"closing early means no travel or memory")
    if not await approach("grocer") or not await show_carried_letter():return
    var limit:=Time.get_ticks_msec()+6500
    while Time.get_ticks_msec()<limit and not node("FollowSpokenStop").is_visible_in_tree():
        if host.modal._spoken.visible_characters<0 and not host.modal._locked and node("SpokenPageNumber").visible and int(host.modal.get_meta("campaign_page",0))==0:
            await click("AdvanceDialogue")
        else:await process_frame
    if not verify(node("FollowSpokenStop").is_visible_in_tree(),"the route is available after the full line"):return
    verify(node("AdvanceDialogue").has_focus(),"walking is never the default response")
    await shot("05-directions")
    if not await click("FollowSpokenStop"):return
    await wait_ready()
    verify(host.view=="world" and c.at("residential"),"follow the reply directly to the street")
    verify(journey.load_journey() and journey.token()=="cat_letter:1" and "冥冥" in c._heard_referrals(journey.token(),journey.work("cat_letter")),"keep the words and the letter, no automatic handoff")
    verify(c._spoken_stop("cat_letter:1","冥冥")=="","already at the stop")
    host.preferences.values.text_speed="instant"

func at_the_counter()->void:
    await start_route("mayor",1,1)
    if not await travel("record_store") or not await approach("record_clerk"):return
    if not verify(node("NeighbourHello")!=null,"Xanni has something of her own to say"):return
    await shot("03-xanni")
    verify(not journey.heard_mail_detail("theo"),"the unopened hint reveals nothing")
    if not await click("NeighbourHello") or not await finish_speech():return
    await wait_ready()
    verify(journey.load_journey() and journey.heard_mail_detail("theo") and journey.token()=="mayor:1","only what Anne actually heard stays with her")

func on_the_next_day()->void:
    await start_route("cat_letter",1,2)
    var c=host.campaign
    var mayor:Dictionary=journey.state.events.mayor
    mayor.done=true
    mayor.step=5
    mayor.choices={"4":{"signed":true}}
    verify(c._after_work_story("community").is_empty(),"a stamp alone can't identify a private notepad")
    if not await travel("community_center") or not await approach("community"):return
    if not await click("NeighbourHello") or not await finish_speech():return
    await wait_ready()
    verify("mayor:4" in c.heard_round_visits(),"first anecdote was heard")
    if not await approach("community"):return
    if not await click("NeighbourHello"):return
    await settle(.32)
    await shot("04-notepad")
    if not await click("AdvanceDialogue"):return
    await settle(.2)
    if not verify(is_instance_valid(node("CampaignConversation")) and host.modal.get_meta("campaign_page",0)==1,"the reply has its own page"):return
    await shot("06-duty-book")
    if not await finish_speech():return
    await wait_ready()
    verify(journey.load_journey() and c._resident_after_work("community").is_empty(),"remember the reply once")
    verify(journey.token()=="cat_letter:1" and not journey.state.events.cat_letter.done,"no extra task after the conversation")

func quiet_steps()->void:
    await start_route("mayor",1,1)
    var c=host.campaign
    var hud=node("OpenTasks")
    var before:String=hud.get_meta("current_task")
    verify(journey.submit("mayor:1",{"heard":true},"community_center")=="","finish cici's conversation")
    verify(journey.token()=="mayor:2" and journey.state.task_marks["1"].has("step:mayor:1"),"the action is still saved")
    verify(c.task_hud_checks.is_empty() and not c.task_pencil_pending and c.task_announced.has("step:mayor:2"),"no checklist or arrival for an intermediate step")
    await settle(.45)
    verify(not node("TaskHudCompletionTick").visible and hud.get_meta("current_task")!=before,"quiet note is already current")
    await start_route("mayor",4,1)
    journey.state.flags.mayor_bone_given=true
    verify(journey.submit("mayor:4",{"choice":"paw"},"community_center")=="","paw print recorded")
    verify(not journey.delivery_record("mayor:4").is_empty() and not c.task_hud_checks.is_empty() and node("TaskHudCompletionTick").visible,"the actual receipt still gets the pencil check")

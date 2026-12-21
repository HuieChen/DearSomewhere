extends "res://tests/five_day_playthrough.gd"

const Paper := preload("res://scripts/campaign/campaign_paper.gd")

func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.size = Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var channel := "user://qa/onboarding-%d/"%Time.get_ticks_usec()
    host.core.save_path = channel+"exploration.json"
    host.campaign.journey.path = channel+"campaign.json"
    host.preferences.path = channel+"preferences.json"
    host.core.new_game()
    var journey = host.campaign.journey
    if not verify(journey.new_journey(),"isolated save is writable"):quit(1);return
    host.preferences.values.language = "en" if english else "zh"
    host.preferences.values.text_speed = "instant"
    journey.state.intro_seen = true
    host._post_office_room(0)
    await settle(.5)
    verify(node("OpeningToolGuide")==null and node("ReadDialogue")==null,"arriving does not speak or start the tutorial")
    var task := node("OpenTasks") as TextureButton
    if not verify(is_instance_valid(task) and task.is_visible_in_tree(),"task slip is present at the counter"):quit(1);return
    verify(not task.has_node("InteractionAccent"),"task slip has no shared corner decoration")
    await click("OpenTasks")
    verify(is_instance_valid(host.modal) and host.modal.name=="CampaignTasks","clicking the unframed slip opens the tasks")
    await key(KEY_ESCAPE)
    task = node("OpenTasks") as TextureButton
    task.grab_focus()
    await key(KEY_ENTER)
    verify(is_instance_valid(host.modal) and host.modal.name=="CampaignTasks","keyboard can activate the focused task slip")
    await key(KEY_ESCAPE)
    await click("TalkToOpeningMossner")
    for i in 30:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk" and journey.token()=="grandmother:1","the conversation places real uncollected mail within reach"):quit(1);return
    verify(node("OpeningToolGuide")==null,"no practice screen interrupts the handover")
    await shot("opening-envelope")
    var envelope := host.modal.get_node("DeskLetter_grandmother") as Button
    await settle(.15)
    var accent := envelope.get_node_or_null("InteractionAccent")
    verify(accent==null and envelope.tooltip_text.is_empty(),"physical mail owns its feedback")
    var point := root.get_final_transform()*envelope.get_global_rect().get_center()
    var event := InputEventMouseMotion.new()
    event.position=point
    event.global_position=point
    Input.parse_input_event(event)
    await settle(.22)
    verify(envelope.get_node("LetterFace").position.y<0,"hover lifts the art without moving the button")
    await shot("mail-hover")
    await key(KEY_ESCAPE)
    journey.state.events.grandmother.step=3
    journey.state.events.grandmother.collected=true
    journey.state.selected="grandmother"
    host.campaign.open_current()
    await settle(.4)
    var reader := host.modal as Paper
    if not verify(reader!=null and node("CampaignDocument")!=null,"the first handwritten letter opens in its ordinary reader"):quit(1);return
    var turn := node("PageNext") as Button
    var first_leaf := reader.reading_stack.leaves[0]
    var rest := first_leaf.position
    turn.pressed.emit()
    await settle(.07)
    verify(reader.page==1 and first_leaf.position!=rest and first_leaf.scale==Vector2.ONE,"turn moves the physical sheet without changing its proportions")
    reader._page(-1)
    verify(reader.page==1,"fast reverse does not interrupt the moving sheet")
    await settle(.34)
    verify(first_leaf.scale==Vector2.ONE and not reader.reading_stack.turn_motion.is_running(),"turn settles with both sheets at their original size")
    await click("PagePrevious")
    verify(reader.page==0,"both page directions remain usable")
    await shot("letter-after-turn")
    await key(KEY_ESCAPE)
    # Read each old slot independently and leave the active day-one letter intact.
    for old_step in [1,2]:
        var fixture=load("res://scripts/campaign/five_day_state.gd").new()
        fixture.path=channel+"recipe-"+str(old_step)+".json"
        if not verify(fixture.new_journey(),"create an isolated old slot"):quit(1);return
        fixture.state.day=2
        fixture.state.selected="recipe"
        fixture.state.events.theo.step=fixture.event("theo").steps.size()
        fixture.state.events.theo.done=true
        var legacy:Dictionary=fixture.state.events.recipe
        legacy.step=old_step
        legacy.work["1"]={"answer":{"seen":[0]}}
        legacy.work["2"]={"answer":{"ingredients":["甜菜","柠檬","罗勒"],"actions":["切碎"],"trial_cuts":["甜菜"]}}
        legacy.choices["1"]={"seen":[0]}
        legacy.choices["2"]={"actions":["切碎"]}
        fixture.state.evidence.ingredients="配方对应甜菜、柠檬和罗勒。"
        fixture.state.conversation_stops={"exchange/trial":{"token":"2","page":1},"exchange/chef_chat":{"token":"2","page":1}}
        verify(fixture.save(),"old recipe fixture can be written "+str(old_step))
        var migrated = load("res://scripts/campaign/five_day_state.gd").new()
        migrated.path=fixture.path
        if not verify(migrated.load_journey() and not migrated.recovered_backup and migrated.token()=="recipe:3","old recipe fixture loads "+str(old_step)):quit(1);return
        var restored:Dictionary=migrated.state.events.recipe
        verify(restored.step==3 and not restored.done and not migrated.state.evidence.has("food_truck_photo"),"the gift still needs the photo conversation")
        for retired in ["1","2"]:
            verify(not restored.work.has(retired) and not restored.choices.has(retired),"remove obsolete work and choices "+retired)
        verify(not migrated.state.evidence.has("ingredients") and not migrated.state.get("conversation_stops",{}).has("exchange/trial"),"no stale shopping list or invitation")
        verify(migrated.conversation_stop("exchange/chef_chat","2").get("page",-1)==1,"preserve unrelated conversation bookmarks")
        verify(migrated.save() and migrated.load_journey() and migrated.token()=="recipe:3","the migrated slot can be saved again")
    host.core.state.location="post_office"
    host._world("bookstore")
    await settle(.4)
    var actions := []
    for button:BaseButton in host.stage.find_children("*","BaseButton",true,false):
        actions.append(button.get("text"))
        actions.append(button.tooltip_text)
        actions.append(button.accessibility_name)
    var words := str(actions).to_lower()
    verify(not words.contains("挪开旧书") and not words.contains("move the old books"),"bookstore exposes no move-old-books action")
    await shot("bookstore")
    print("TACTILE_ONBOARDING ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

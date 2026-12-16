extends "res://tests/round_guidance_input.gd"
## Return from town via both sides of the panorama. The player can always
## find the next conversation without opening the unrelated writing desk.
func check_return(id:String,index:int)->void:
    setup_step(id,index)
    var j=host.campaign.journey
    host._post_office_room(0)
    await wait_ready()
    var prior:Dictionary=j.state.duplicate(true)
    await shot(id+"-counter")
    var cue=node("OpeningMossnerBubble")
    verify(is_instance_valid(cue) and cue.is_visible_in_tree(),id+" can speak at the counter on re-entry")
    await switch_room(true)
    await shot(id+"-desk")
    verify(cue==null or not cue.is_visible_in_tree(),"no floating bubble in the workroom")
    verify(host._tr("左","left") in host.campaign._task_summary(),id+" locates the counter")
    if await click("OpenTasks"):
        await settle(.4)
        await shot(id+"-route")
        if not verify(node("TasksToRoom")!=null,"return to Mossner on the task slip"):
            await key(KEY_ESCAPE)
            return
        await click("TasksToRoom")
        await settle(1.0)
    verify(prior==j.state and not is_instance_valid(host.modal),"navigation leaves progress untouched")
    if not await click("OpeningMossnerBubble"):return
    await settle(.38)
    verify(is_instance_valid(node("CampaignConversation")) and is_instance_valid(node("AdvanceDialogue")),"one press opens the actual conversation")
    verify(not cue.is_visible_in_tree(),"no extra cue during the conversation")
    verify(j.token()==id+":"+str(index),"talk does not auto-sign or open the next letter")
    await shot(id+"-conversation")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(j.token()==id+":"+str(index) and cue.is_visible_in_tree(),"cancel restores the same speaker and step")
    if await click("TalkToOpeningMossner"):
        verify(node("CampaignConversation")!=null,"the portrait itself can resume the conversation")
        await key(KEY_ESCAPE)
        await wait_ready()

func check_receipt(id:String,number:String)->void:
    setup_step(id,1)
    var j=host.campaign.journey
    j.state.events[id].work["1"]={"answer":{"receipt":number}}
    host._post_office_room(0)
    await wait_ready()
    var before:Dictionary=j.state.duplicate(true)
    await check_slip(id+"-marked",number,number)
    var clue:String=host.campaign._short_task(host.campaign._task_summary())
    verify(number in clue and not ("…" in clue),"show only the player's selected number")
    verify(j.state==before,"reading the receipt is not a claim")
    verify(node("OpeningMossnerBubble")==null or not node("OpeningMossnerBubble").is_visible_in_tree(),"no stale talk target during collection")
    j.state.events[id].work["1"].answer.receipt=""
    host.campaign._refresh_task_caption()
    verify(not number in host.campaign._task_summary(),"clearing a mark also clears the direction")

func check_irene()->void:
    setup_step("war_letter",1)
    host._post_office_room(1)
    await wait_ready()
    var j=host.campaign.journey
    var prior:Dictionary=j.state.duplicate(true)
    await check_slip("irene-desk","左边","left")
    if not await click("OpenTasks"):return
    if not await click("TasksToRoom"):return
    await settle(1.0)
    verify(j.state==prior and host.post_office_room_index==0,"return without reading")
    if not await click("OpenTasks"):return
    await settle(.4)
    await shot("irene-slip")
    if not await click("TasksToInspect"):return
    await settle(.5)
    verify(node("SenderInstruction")!=null and node("DrawOutLetter")!=null,"the original sealed envelope opens on the counter")
    verify(not j.work("war_letter").get("answer",{}).get("extracted",false) and j.token()=="war_letter:1","no automatic extraction")
    await shot("irene-counter")
    await key(KEY_ESCAPE)
    await wait_ready()

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/counter-return.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    await check_return("music_found",2)
    await check_return("last_letter",0)
    await check_receipt("theo","6156")
    await check_receipt("radio",str(preload("res://scripts/campaign/claim_book.gd").CELLS.radio[1][0][0]))
    await check_irene()
    host.sound.shutdown()
    await settle(.5)
    host.queue_free()
    await process_frame
    await process_frame
    print("COUNTER_RETURN ",checks," errors ",errors)
    quit(int(not errors.is_empty()))

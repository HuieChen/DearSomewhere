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

func check_ink(needle:String)->void:
    var ink:=""
    for row:Label in node("OpenTasks").rows:
        ink+=row.text
    verify(needle.to_lower() in ink.to_lower(),"visible task slip contains "+needle)

func check_receipt(id:String,number:String)->void:
    setup_step(id,1)
    var j=host.campaign.journey
    host._post_office_room(0)
    await wait_ready()
    if not await click("OpenTasks"):return
    if not await click("TasksToInspect"):return
    await settle(.4)
    if not await click("LedgerMatch1"):return
    await key(KEY_ESCAPE)
    await wait_ready()
    var before:Dictionary=j.state.duplicate(true)
    await check_slip(id+"-marked",number,number)
    check_ink(number)
    var clue:String=host.campaign._short_task(host.campaign._task_summary())
    verify(number in clue and not ("…" in clue),"show only the player's selected number")
    verify(j.state==before,"reading the receipt is not a claim")
    verify(node("OpeningMossnerBubble")==null or not node("OpeningMossnerBubble").is_visible_in_tree(),"no stale talk target during collection")
    if not await click("OpenTasks"):return
    if not await click("TasksToInspect"):return
    await settle(.4)
    if not await click("LedgerMatch1"):return
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(j.work(id).get("answer",{}).get("receipt","").is_empty(),"a second press clears the actual selection")
    verify(not number in host.campaign._task_summary(),"clearing a mark also clears the direction")
    var stale:={"receipt":"old-9999"}
    for brief in [false,true]:
        verify(not "9999" in host.campaign._resume_inspection(j.token(),stale,brief),"do not copy a stale row from an old save")

func check_letter_tab(expected:String)->void:
    var action:=node("TasksToInspect") as Button
    if not verify(action!=null and action.text==expected,"the action matches the state of the letter"):return
    var width:=action.get_theme_font("font").get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,action.get_theme_font_size("font_size")).x
    var available:=action.size.x-action.get_theme_stylebox("normal").get_minimum_size().x
    print("LETTER_TAB ",expected," width=",width," available=",available)
    verify(width<=available and action.get_global_rect().end.x<=node("OpenMailRecords").get_global_rect().position.x,"full letter action fits beside Notes")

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
    check_letter_tab(host._tr("查看信封","Envelope"))
    await shot("irene-slip")
    if not await click("TasksToInspect"):return
    await settle(.5)
    verify(node("SenderInstruction")!=null and node("DrawOutLetter")!=null,"the original sealed envelope opens on the counter")
    verify(not j.work("war_letter").get("answer",{}).get("extracted",false) and j.token()=="war_letter:1","no automatic extraction")
    await shot("irene-counter")
    if not await click("AddressChanges"):return
    await shot("irene-street")
    if not await click("AddressChanges"):return
    verify(not node("DrawOutLetter").opened and j.token()=="war_letter:1","checking the address keeps the private letter sealed")
    var pull:=node("DrawOutLetter")
    await click_at(pull.get_global_transform()*pull.grip())
    await settle(.35)
    verify(pull.opened and not host.modal.answer.get("extracted",false),"only the flap opens")
    await key(KEY_ESCAPE)
    await wait_ready()
    await check_slip("irene-flap","抽出","Pull out")
    check_ink(host._tr("抽出","Pull"))
    if not await click("OpenTasks"):return
    if not await click("TasksToInspect"):return
    await settle(.45)
    if not verify(node("DrawOutLetter")!=null and node("DrawOutLetter").opened,"return to the opened envelope"):return
    await extract_sheet()
    verify(host.modal.answer.get("extracted",false),"the player pulls out the sheets")
    if not await click("PageNext"):return
    await wait_for_sheet(host.modal.get("reading_stack"))
    await settle(.35)
    verify(host.modal.page==1,"turn to the second original sheet")
    await key(KEY_ESCAPE)
    await wait_ready()
    await check_slip("irene-paused","读完","Finish")
    check_ink(host._tr("读完","Finish"))
    verify(j.token()=="war_letter:1","leaving early does not finish the letter")
    if not await click("OpenTasks"):return
    await settle(.35)
    check_letter_tab(host._tr("继续读信","Resume"))
    await shot("irene-bookmark")
    if not await click("TasksToInspect"):return
    await settle(.45)
    verify(node("DrawOutLetter")==null and host.modal.answer.get("extracted",false),"no repeat extraction after returning")
    verify(host.modal.page==1 and j.token()=="war_letter:1","continue on the actual second sheet")
    await shot("irene-resumed")
    await key(KEY_ESCAPE)
    await wait_ready()

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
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

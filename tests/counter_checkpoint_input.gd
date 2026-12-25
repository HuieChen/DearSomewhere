extends "res://tests/five_day_playthrough.gd"
## Exercise the actual counter and the checked file path. A regular file as a
## parent makes a write fail without changing permissions or a player's save.
const JourneyState = preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/counter_checkpoint/%d/"%Time.get_ticks_usec()
    var slot:=folder+"current.json"
    host.core.save_path=folder+"legacy.json"
    host.preferences.path=folder+"prefs.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="normal"
    var journey=host.campaign.journey
    journey.path=slot
    host.core.new_game()
    if verify(host.campaign.start_journey(),"new journey and exploration are saved together"):
        await exercise_counter(slot)
    await settle(.35)
    print("COUNTER_CHECKPOINT %s checks=%d failures=%d"%[host.preferences.values.language,checks,errors.size()])
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await process_frame
    host.queue_free()
    for n in 8:await process_frame
    quit(0 if errors.is_empty() else 1)

func exercise_counter(slot:String)->void:
    var journey=host.campaign.journey
    var restored:=JourneyState.new()
    restored.path=slot
    if not verify(restored.load_journey() and restored.state.has("exploration"),"initial save restores exploration"):return
    var blocked:=slot+"/cannot-write.json"
    journey.state.intro_seen=true
    journey.state.events.grandmother.step=1
    journey.state.selected="grandmother"
    await host._post_office_room(0,false,true)
    await settle(.5)
    if not verify(host.campaign.persist(),"establish the counter checkpoint"):return
    var before:=FileAccess.get_sha256(slot)
    journey.path=blocked
    verify(not journey.new_journey() and journey.token()=="grandmother:1","failed restart retains the old journey")
    var batch:Array=host.campaign.DailyDesk.BATCHES[0]
    verify(not journey.collect_mail("grandmother",batch,host.campaign._location_snapshot()),"reject the pickup if its position cannot be recorded")
    verify(journey.token()=="grandmother:1" and not journey.state.events.grandmother.get("collected",false),"failed pickup returns the envelope")
    verify(FileAccess.get_sha256(slot)==before,"failed pickup did not alter the original slot")
    journey.path=slot
    host.campaign._show_pile()
    var reading_session:Dictionary=journey.state.flags
    await host.campaign.pick_desk_letter("grandmother")
    verify(is_same(reading_session,journey.state.flags),"the verified pickup keeps the notebook reading session")
    await settle(.45)
    if not verify(node("FirstLetterSeal")!=null and restored.load_journey() and restored.token()=="grandmother:2","retry delivers one envelope"):return
    verify(restored.state.view=="post_office_room" and int(restored.state.room)==0 and restored.state.events.grandmother.collected,"room and opened counter restore together")
    var backup:=JSON.parse_string(FileAccess.get_file_as_string(slot+".bak")) as Dictionary
    verify(int(backup.events.grandmother.step)==1,"backup still represents the pre-pickup position")
    var paper=host.modal
    before=FileAccess.get_sha256(slot)
    journey.path=blocked
    paper._save_handling("inside")
    paper.request_close()
    var permitted:bool=await paper.wait_for_pending_save()
    verify(not permitted,"a pending window close cannot acknowledge a rejected checkpoint")
    verify(await paper.wait_for_pending_save(),"a later close can make a fresh attempt")
    await process_frame
    if not verify(host.modal==paper and node("FirstLetterSeal")!=null and not paper.locked and not paper.last_save_notice.is_empty(),"failed untie with close retains the sealed letter and offers retry"):return
    verify(FileAccess.get_sha256(slot)==before,"failed draft leaves the last good save intact")
    journey.path=slot
    paper._save_handling("inside")
    paper.request_close()
    await settle(.55)
    if not verify(not is_instance_valid(host.modal) and restored.load_journey() and restored.work("grandmother").answer.handling=="inside","close waits for the verified untie"):return
    host.campaign.open_current()
    await settle(.25)
    if not verify(node("FirstLetterSheet")!=null,"drawer reopens on the loose sheet"):return
    node("FirstLetterSheet").advance()
    await settle(.8)
    verify(restored.load_journey() and restored.work("grandmother").answer.handling=="folded","drawn sheet is the next saved state")
    before=FileAccess.get_sha256(slot)
    journey.path=blocked
    node("FirstLetterSheet").advance()
    await settle(.9)
    if not verify(journey.token()=="grandmother:2" and not host.busy and is_instance_valid(node("FirstLetterSheet")) and not host.modal.locked,"failed unfolding returns to a controllable folded page"):return
    verify(FileAccess.get_sha256(slot)==before,"failed unfolding never advances the slot")
    journey.path=slot
    node("FirstLetterSheet").advance()
    await settle(.9)
    verify(restored.load_journey() and restored.token()=="grandmother:3" and restored.state.view=="post_office_room","unfold retry restores at the reading step")
    verify(not host.busy and is_instance_valid(host.modal) and host.modal.expected_token=="grandmother:3","reading actions unlocked")
    host._close()
    journey.state.selected="mayor"
    journey.state.events.grandmother.done=true
    journey.state.events.grandmother.step=journey.event("grandmother").steps.size()
    journey.state.events.mayor.collected=true
    journey.state.events.mayor.step=4
    journey.state.evidence.mayor_identity=true
    journey.state.evidence.bone=true
    journey.state.flags.mayor_bone_given=true
    journey.state.briefings={"1":true}
    before=FileAccess.get_sha256(slot)
    journey.path=blocked
    var pending:Dictionary=journey.state.duplicate(true)
    verify(not journey.submit("mayor:4",{"choice":"paw"},"community_center").is_empty(),"reject a signature if the receipt cannot be saved")
    verify(journey.state==pending and FileAccess.get_sha256(slot)==before,"failed signature leaves no receipt, journal entry or completion mark")
    journey.path=slot
    verify(journey.submit("mayor:4",{"choice":"paw"},"community_center").is_empty(),"retry saves signature and receipt together")
    verify(restored.load_journey() and restored.token()=="offer:0" and restored.state.evidence.has("receipt"),"retry goes straight to the next letter")
    journey.state.day=4
    host.core.state.day=4
    journey.state.briefings={"4":true}
    for id:String in journey.event("visible").get("after",[]):
        journey.state.events[id].step=journey.event(id).steps.size()
        journey.state.events[id].done=true
    journey.state.selected="visible"
    journey.state.events.visible.collected=true
    journey.state.events.visible.work["0"]={"answer":{"extracted":true,"flap_open":true}}
    await host._post_office_room(1,false,true)
    await settle(.5)
    host.campaign.open_current()
    await settle(.4)
    if not verify(node("PageNext")!=null,"application letter ready"):return
    paper=host.modal
    journey.path=blocked
    before=FileAccess.get_sha256(slot)
    await click("PageNext")
    await settle(.25)
    verify(FileAccess.get_sha256(slot)==before and paper.page==0 and not paper.locked,"rejected turn leaves the original page available")
    journey.path=slot
    var leaves=paper.reading_stack
    leaves.turn(1)
    await process_frame
    leaves.turn(-1)
    await settle(.9)
    verify(restored.load_journey() and paper.page==0 and int(restored.work("visible").answer.page)==0 and restored.work("visible").answer.seen.size()==2,"reverse turn preserves both read pages and restores the right position")
    if not verify(not paper.finish_button.disabled,"both sides ready to file"):return
    leaves.turn(1)
    verify(paper.table_saving and paper.locked and paper.finish_button.disabled,"reread cannot offer an unresponsive filing button")
    if not await wait_for_table_write("application reread"):return
    await wait_for_sheet(leaves)
    verify(not paper.finish_button.disabled,"filing returns after the exact page is stored")
    verify(restored.load_journey() and int(restored.work("visible").answer.page)==1 and paper.page==1,"retry keeps the last page")
    await click("PagePrevious")
    if not await wait_for_table_write("application back"):return
    await click("PageNext")
    if not await wait_for_table_write("application next"):return
    verify(restored.load_journey() and int(restored.work("visible").answer.page)==1 and paper.page==1,"the printed arrows still work on reread")

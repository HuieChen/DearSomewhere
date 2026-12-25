extends "res://tests/dialogue_return_matrix.gd"
## Complete each gesture again after a rejected write. A regular file is
## deliberately used as a directory, confined to this test's own save.
const StateCheck = preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    en_locale="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    english=en_locale=="en"
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/handoffs/%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"legacy.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path=folder+"slot.json"
    await start_route("grandmother",0,1,true)
    journey.state.briefings.clear()
    await launch(true,-1)
    for page in 16:
        var question:=node("AskResident")
        if question==null or question.visible:break
        await key(KEY_SPACE)
        await settle(.32)
    if verify(is_instance_valid(node("AskResident")) and node("AskResident").visible,"last handoff page"):
        await retry_end(true)
    if errors.is_empty():
        await start_route("old_quarrel",6,4)
        journey.state.flags.quarrel_route="edit"
        journey.state.flags.quarrel_strikes=[0]
        journey.state.events.old_quarrel.choices["2"]={"choice":"edit"}
        journey.state.events.old_quarrel.choices["5"]={"strikes":[0]}
        await launch(false,-1)
        await apply_gesture(false)
        if verify(journey.token()=="old_quarrel:6" and host.modal.answer.actions.size()==1,"inserted without folding the envelope"):
            var hand:=node("LetterHandling")
            verify(hand.reusable_envelope!=null and hand.fold_clip==null,"the seal reuses the open pocket")
            var rect:Rect2=hand.reusable_envelope.bounds
            hand._pose_fold(.45)
            verify(hand.reusable_envelope.bounds==rect and hand.fold_clip==null,"closing moves only the flap")
            await shot("quarrel-flap")
            hand._pose_fold(0.0)
            await retry_end(false)
    print("HANDOFF_SEAL %s checks=%d failures=%d"%[en_locale,checks,errors.size()])
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await process_frame
    host.queue_free()
    for i in 8:await process_frame
    quit(0 if errors.is_empty() else 1)

func apply_gesture(talking:bool)->void:
    if talking:
        await key(KEY_SPACE)
    else:
        var previous_hand:=node("LetterHandling")
        await click("SequenceAction")
        await click("SequenceTarget")
        var until:=Time.get_ticks_msec()+5000
        while is_instance_valid(previous_hand) and previous_hand.is_inside_tree() and Time.get_ticks_msec()<until:
            await process_frame
    await settle(.55)
    await wait_ready()

func retry_end(talking:bool)->void:
    var before:String=journey.token()
    var after:="grandmother:1" if talking else "old_quarrel:7"
    var slot:String=journey.path
    var previous:=FileAccess.get_sha256(slot)
    var original=host.modal
    journey.path=slot+"/blocked"
    await apply_gesture(talking)
    journey.path=slot
    if not verify(is_instance_valid(original) and host.modal==original and journey.token()==before,"failed save retains the current object"):return
    verify(not journey.last_error.is_empty() and previous==FileAccess.get_sha256(slot),"failed save preserves the previous file")
    verify(not host.busy and journey._letter_write==null,"failed attempt releases the desk")
    if not talking:
        verify(original.answer.actions.size()==1 and not original.locked and node("SequenceAction")!=null,"flap can be sealed again")
    await apply_gesture(talking)
    var restored:=StateCheck.new()
    restored.path=slot
    if not verify(journey.token()==after and restored.load_journey() and restored.token()==after,"verified retry advances once and reopens at the next step"):return
    var marks:Array=restored.state.get("task_marks",{}).get("1" if talking else "4",[])
    verify(marks.count("step:"+before)==1,"only one task impression")
    if talking:
        verify(node("DailyMailDesk")!=null,"letters appear only after the handoff")
    else:
        verify(restored.state.events.old_quarrel.choices["6"].actions==journey.event("old_quarrel").steps[6].actions,"only insert and flap actions persist")

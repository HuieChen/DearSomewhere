extends "res://tests/five_day_playthrough.gd"
## Exercise saved stationery, then switch to private mail without sending.


func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1600,900)
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--proof-width="):
            var wide:=int(arg.get_slice("=",1))
            root.size=Vector2i(wide,roundi(wide*9.0/16))
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/pencil.json"
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated slot")
    j.state.intro_seen=true
    j.state.day=5
    if not "--no-recording" in OS.get_cmdline_user_args():
        for dependency:String in j.event("performance").after:
            j.state.events[dependency].done=true
            j.state.events[dependency].step=j.event(dependency).steps.size()
        j.state.evidence.recording_promised=true
        j.state.selected="performance"
        j.state.events.performance.step=1
        j.state.events.performance.collected=true
        j.state.minute=1050
        host.core.state.minute=1050
        host.core.state.location="lookout"
        host._world("lookout")
        await settle(.5)
        host.campaign._open_paper(j.current_step())
        await settle(.5)
        var sleeve:=node("CampaignStationery")
        if not verify(sleeve!=null and node("TouchRecording")!=null,"the tape is on the rail"):quit(1);return
        verify(sleeve.get_global_rect().end.y<475,"leave the residents in view")
        verify(sleeve.get_global_rect().encloses(node("CampaignFinish").get_global_rect()),"keep button stays on the sleeve")
        await click("TouchRecording")
        verify(host.modal.recording.wants_playback,"play through the artwork")
        await shot("lookout")
        await click("ListenToggle")
        verify(not host.modal.recording.wants_playback,"pause through the words")
        await key(KEY_ESCAPE)
        await settle(.55)
        if not verify(not is_instance_valid(host.modal),"return to Rae"):quit(1);return
    j.state.selected="somewhere"
    for prior in j.event("somewhere").after:
        j.state.events[prior].done=true
        j.state.events[prior].step=j.event(prior).steps.size()
    j.state.events.somewhere.collected=true
    var from_loft:bool="--loft" in OS.get_cmdline_user_args()
    if from_loft:j.state.private_sheet="Thursday\n周四"
    var with_music:bool="--no-recording" not in OS.get_cmdline_user_args()
    if with_music:
        j.state.evidence.performance=j.event("performance").steps[1].gives.performance
    host._post_office_room(1)
    await settle(.45)
    await settle(.65)
    await click("LetterOfficeSign")
    await settle(1.3)
    var editor:=node("LetterText") as TextEdit
    if not verify(editor!=null,"write with Anne"):quit(1);return
    var desk=host.modal.office.desk
    if not verify(desk.folio.visible and node("FinishWriting")!=null,"writing office up front"):quit(1);return
    var unadorned:=editor.get_global_rect()
    if from_loft:
        await click("UsePrivateSheet")
        verify(editor.text==j.state.private_sheet and node("UsePrivateSheet")==null,"loft draft brought in on demand")
    else:
        editor.insert_text_at_caret("今天天气很好。")
    await settle(.3)
    var message:=editor.text
    await click("ForGrandma")
    for n in 3:
        desk.insert("aic_25825",Vector2(190,336))
        await click("Undo")
        verify(desk.leaf().layers.is_empty() and editor.text==message and editor.get_global_rect()==unadorned,"undo paste without resizing")
    desk.insert("aic_25825",Vector2(190,336))
    await click("Deselect")
    await shot("decorated")
    await click("CampaignClose")
    await settle(.45)
    verify(not is_instance_valid(host.modal) and j.load_journey() and j.work("somewhere").answer.text==message,"close with a draft")
    await click("WindowWritingChair")
    await settle(1.1)
    desk=host.modal.office.desk
    verify(desk.editor.text==message and desk.leaf().layers.size()==1 and desk.draft().to_kind=="grandma","reopen composition and recipient")
    await click("FinishWriting")
    await settle(.35)
    verify(desk.review and not j.state.finished,"proof never sends prematurely")
    await shot("review")
    await click("Edit")
    verify(not desk.review and desk.editor.text==message,"can return from proof")
    await click("PersonalLetter")
    await settle(.55)
    verify(node("CreativeWorkshop")!=null and node("LetterText")!=null and node("LetterText").text!=message and j.token()=="somewhere:0","private mail stays separate")
    print("DRAFT ",checks," checks ",errors)
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

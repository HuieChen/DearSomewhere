extends "res://tests/five_day_playthrough.gd"
## Isolate the last sheet. Stop before submitting it so the same checks work
## with the legacy envelope and the new ending.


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
    host._post_office_room(0)
    await settle(.45)
    await host.campaign._open_paper(j.current_step())
    await settle(.35)
    var editor:=node("LetterText") as TextEdit
    if not verify(editor!=null,"write with Anne"):quit(1);return
    var fold:=node("CampaignFinish") as Button
    var tools:=node("LetterKeepsakes")
    if not verify(is_instance_valid(tools),"keepsakes lie on their own stock"):quit(1);return
    var unadorned:=editor.get_global_rect()
    verify(not node("CampaignNotice").visible,"no empty draft slip")
    for part:String in ["CutoutHeading","Cutout_leaf","Cutout_star"]:
        verify(tools.get_global_rect().encloses(node(part).get_global_rect()),part+" fits stock")
    verify(not tools.get_global_rect().intersects(editor.get_global_rect()),"paper remains clear")
    var address:=node("LetterAddressee") if node("LetterAddressee")!=null else node("LetterRecipient")
    verify(not node("CampaignClose").get_global_rect().intersects(address.get_global_rect()),"close and addressee are separate")
    await shot("blank-desk")
    if with_music:
        for part:String in ["RecordingHeading","ListenToggle","RecordingProgress"]:
            verify(tools.get_global_rect().encloses(node(part).get_global_rect()),part+" fits stock")
        await click("ListenToggle")
        verify(host.modal.recording.wants_playback,"listen at the desk")
        await click("ListenToggle")
        verify(not host.modal.recording.wants_playback,"pause at the desk")
    else:
        verify(node("ListenToggle")==null and tools.size.y<180,"missing tape leaves no dead controls")
    if from_loft:
        var insert=node("UsePrivateSheet")
        var status=node("CampaignNotice")
        if not verify(is_instance_valid(insert) and insert.visible and editor.text.is_empty(),"loft words wait for explicit import"):quit(1);return
        await click("Cutout_leaf")
        var deadline:=Time.get_ticks_msec()+4000
        while not status.visible and Time.get_ticks_msec()<deadline:await process_frame
        verify(status.visible and not status.get_global_rect().intersects(fold.get_global_rect()),"empty sheet save is clear of send")
        verify(not status.get_global_rect().intersects(insert.get_global_rect()),"empty sheet save is clear of import")
        await shot("loft-before")
        await click("UsePrivateSheet")
        verify(editor.text==j.state.private_sheet and not insert.visible,"import only on demand")
        await click("LiftCutout")
        verify(not status.get_global_rect().intersects(fold.get_global_rect()),"imported sheet has its full status area")
        await shot("loft-after")
        editor.select_all()
    editor.grab_focus()
    editor.insert_text_at_caret("a".repeat(2001))
    await click("Cutout_star")
    verify(fold.disabled and node("CampaignNotice").visible and node("CampaignNotice").text.replace(",","").replace("两千","2000").contains("2000"),"a cutout never replaces the length warning with saved")
    verify(editor.text.length()==2001,"no silent truncation")
    check_corner(editor)
    await shot("over-limit")
    await click("LiftCutout")
    verify(node("LetterCutout")==null and editor.has_focus(),"lift a cutout without losing typing focus")
    editor.select_all()
    editor.insert_text_at_caret("   ")
    await process_frame
    verify(editor.get_global_rect()==unadorned,"lifting restores the same writable height")
    editor.select_all()
    var message:="Dear Grandma,\n" if en else "外婆，\n"
    message+=("I took the long way home. The windows were open. " if en else "今天绕了远路回家。路过你的窗下，才发现这棵柠檬树长得这么高了。").repeat(8)
    message+="\n\n[Anne]  End." if en else "\n\n[Anne] 写在末尾。"
    editor.insert_text_at_caret(message)
    await click("Cutout_leaf")
    verify(editor.has_focus() and node("LetterCutout")!=null,"a cutout does not steal the writing position")
    check_corner(editor)
    verify(fold.visible and not fold.disabled and not fold.get_global_rect().intersects(editor.get_global_rect()),"fold at the foot of the sheet")
    verify(not node("CampaignNotice").get_global_rect().intersects(fold.get_global_rect()),"save feedback is separate from fold")
    await shot("leaf-and-draft")
    var position_before:=editor.get_global_rect()
    editor.set_caret_line(1)
    editor.set_caret_column(3)
    await click("CampaignClose")
    await settle(.45)
    if not verify(not is_instance_valid(host.modal) and j.load_journey(),"exit and reload a decorated draft"):quit(1);return
    host.campaign.open_current()
    await settle(.55)
    editor=node("LetterText")
    if not verify(editor!=null and editor.text==message and node("LetterCutout")!=null,"restore text and cutout"):quit(1);return
    check_corner(editor)
    verify(editor.get_global_rect()==position_before,"reload keeps the same room for ink")
    await shot("restored")
    await click("LiftCutout")
    verify(editor.has_focus() and editor.get_caret_line()==1 and editor.get_caret_column()==3,"typing position survives a lift")
    await click("Cutout_star")
    await click("Cutout_star")
    verify(node("LetterCutout")==null and editor.get_global_rect()==unadorned,"repeat toggle never shrinks the paper")
    await key(KEY_ESCAPE)
    await settle(.6)
    verify(not is_instance_valid(host.modal) and j.load_journey() and j.work("somewhere").answer.text==message and j.work("somewhere").answer.cutout=="","close with just the player's words")
    print("DRAFT_KEEPSAKES checks=%d failures=%d "%[checks,errors.size()],errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func check_corner(editor:TextEdit)->void:
    var piece:=node("LetterCutout").get_global_rect()
    verify(editor.get_global_rect().end.y+8.0<=piece.position.y,"even scrolling text clears the cutout")
    verify(node("DraftWritingPaper").get_global_rect().encloses(piece),"piece stays on the stationery")

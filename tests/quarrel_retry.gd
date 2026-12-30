extends "res://tests/dialogue_return_matrix.gd"
## D4, real controls, isolated regular-file-as-directory failure on each final save.
const RetryState = preload("res://scripts/campaign/five_day_state.gd")
const CHOOSE := "old_quarrel:2"
const STRIKE := "old_quarrel:5"
const RESEAL := "old_quarrel:6"

var _retry_marks: Array[String] = []
var _watch_step := ""
var _pending_frames := 0
var _bad_fence := false

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var isolated := false
    for arg: String in args:
        if arg.begins_with("--final-save="): isolated = arg.begins_with("--final-save=user://qa/") and not ".." in arg
    if not isolated or DisplayServer.get_name() == "headless":
        printerr("QUARREL_RETRY requires a graphical window and --final-save=user://qa/...json")
        quit(2)
        return
    english = "--english" in args or "--qa-language=en" in args
    en_locale = "en" if english else "zh"
    root.unfocusable = true
    root.size = Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var folder := "user://qa/quarrel-retry/%d-%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
    host.core.save_path = folder + "world.json"
    host.preferences.path = folder + "preferences.json"
    host.preferences.values.language = en_locale
    journey = host.campaign.journey
    journey.path = folder + "campaign.json"
    await start_route("old_quarrel",2,4)
    await launch(false,-1)
    journey.task_marked.connect(_observe_retry_mark)
    process_frame.connect(_sample_retry_write)
    if "--qa-ink-revisions" in args:
        if await _attempt_quarrel(CHOOSE,false):await _ink_revisions()
    else:
        await _run_retries()
    process_frame.disconnect(_sample_retry_write)
    journey.task_marked.disconnect(_observe_retry_mark)
    print("QUARREL_RETRY ",en_locale," checks=",checks," failures=",errors.size()," marks=",_retry_marks," slot=",journey.path)
    host.sound.shutdown()
    var deadline := Time.get_ticks_msec()+1200
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline: await process_frame
    host.queue_free()
    for i in 8: await process_frame
    quit(0 if errors.is_empty() else 1)

func _run_retries() -> void:
    if not verify(journey.token()==CHOOSE and is_instance_valid(node("DrawOutLetter")),"D4 envelope ready"): return
    if not await _attempt_quarrel(CHOOSE,true): return
    if not await _attempt_quarrel(CHOOSE,false): return
    var row = node("Sentence_0")
    if not verify(is_instance_valid(row) and not row.marked and not host.modal.finish_button.disabled and host.modal.answer.get("strikes",[]).is_empty(),"unmarked original can go back unchanged"): return
    var span: Vector2 = row.text_span()
    var base: Vector2 = row.global_position + Vector2(0,row.size.y*.5)
    await slide_on_desk(base+Vector2(span.x,0),base+Vector2(span.y,0))
    var limit := Time.get_ticks_msec()+5000
    while journey._letter_write!=null and Time.get_ticks_msec()<limit: await process_frame
    if not verify(row.marked and not host.modal.finish_button.disabled and _only_first_line(journey.work("old_quarrel").get("answer",{}).get("strikes",[])),"first line visibly and durably crossed out"): return
    if not await _attempt_quarrel(STRIKE,true): return
    if not await _attempt_quarrel(STRIKE,false): return
    verify(_retry_marks==["step:"+CHOOSE,"step:"+STRIKE],"one completion signal per successful step")

func _only_first_line(values: Array) -> bool:
    # Saved JSON has floating-point numbers, the live gesture uses an int.
    return values.size()==1 and values[0]==0

func _guarded_sheet() -> bool:
    return host.busy and is_instance_valid(host.modal) and host.modal.locked and host.modal.process_mode==Node.PROCESS_MODE_DISABLED

func _sample_retry_write() -> void:
    if _watch_step.is_empty() or journey._letter_write==null: return
    if journey._letter_write.step_key!=_watch_step: return
    _pending_frames += 1
    if not _guarded_sheet() or journey.token()!=_watch_step: _bad_fence = true

func _observe_retry_mark(key: String) -> void:
    if key not in ["step:"+CHOOSE,"step:"+STRIKE]: return
    _retry_marks.append(key)
    # A very fast job can finish before process_frame. The verified mark
    # must still arrive while the original paper is locked and input disabled.
    verify(key=="step:"+_watch_step and _guarded_sheet(),"busy at verified commit "+key)

func _attempt_quarrel(before: String, reject: bool) -> bool:
    var take_out := before==CHOOSE
    var after := STRIKE if take_out else RESEAL
    var label := before+(" rejected" if reject else " retry")
    var original = host.modal
    if not verify(journey.token()==before and is_instance_valid(original) and not original.locked and not host.busy and journey._letter_write==null,label+" starts idle"): return false
    var pull = node("DrawOutLetter")
    var grip := Vector2.ZERO
    if take_out:
        if not verify(is_instance_valid(pull) and not pull.opened and not pull.finishing and not pull.dragging,label+" envelope can be picked up"): return false
        await click_at(pull.get_global_transform()*pull.grip())
        await settle(.25)
        if not verify(is_instance_valid(pull) and pull.opened and pull.sheet.visible and not pull.finishing and not original.answer.has("extracted"),label+" preview exposes just the lip"): return false
        grip = pull.get_global_transform()*pull.grip()
    var slot: String = journey.path
    var prior := FileAccess.get_sha256(slot)
    var backup := FileAccess.get_sha256(slot+".bak") if FileAccess.file_exists(slot+".bak") else ""
    var live: Dictionary = journey.state.duplicate(true)
    var prior_answer: Dictionary = original.answer.duplicate(true)
    var count := _retry_marks.size()
    if not verify(not prior.is_empty() and (not reject or journey.last_error.is_empty()),label+" valid baseline"): return false
    _watch_step = before
    _pending_frames = 0
    _bad_fence = false
    # The save file is a regular file. Its child cannot be a valid save slot.
    if reject: journey.path = slot+"/blocked"
    if take_out: await slide_on_desk(grip,grip-Vector2(0,126))
    else: await click("CampaignFinish")
    var deadline := Time.get_ticks_msec()+6500
    while Time.get_ticks_msec()<deadline:
        var outcome: bool = not journey.last_error.is_empty() if reject else journey.token()==after
        if outcome and not host.busy and journey._letter_write==null: break
        await process_frame
    journey.path = slot
    _watch_step = ""
    await settle(.25)
    print("QUARREL_ATTEMPT ",label," frames_waiting=",_pending_frames," token=",journey.token()," error=",journey.last_error)
    if not verify(not _bad_fence and not host.busy and journey._letter_write==null,label+" input guarded until writer retired"): return false
    var disk = RetryState.new()
    disk.path = slot
    if not verify(disk.load_journey() and not disk.recovered_backup,label+" original slot readable without backup"): return false
    var expected := before if reject else after
    if not verify(journey.token()==expected and disk.token()==expected,label+" live and fresh reload agree"): return false
    var amount := 0 if reject else 1
    verify(_retry_marks.size()==count+amount,label+" completion count")
    for state: Dictionary in [journey.state,disk.state]:
        var marks: Array = state.get("task_marks",{}).get("4",[])
        verify(marks.count("step:"+before)==amount,label+" task impression count")
        if not take_out: verify(marks.count("step:"+CHOOSE)==1,label+" retains the edit decision")
    if reject:
        if not verify(is_instance_valid(original) and host.modal==original and not original.locked and original.process_mode!=Node.PROCESS_MODE_DISABLED,label+" same usable paper"): return false
        verify(not journey.last_error.is_empty() and original.notice.is_visible_in_tree() and not original.notice.text.is_empty(),label+" visible retry notice")
        verify(FileAccess.get_sha256(slot)==prior and (FileAccess.get_sha256(slot+".bak") if FileAccess.file_exists(slot+".bak") else "")==backup,label+" original and backup bytes unchanged")
        verify(journey.state==live and original.answer==prior_answer,label+" rolled back live state and paper")
        if take_out:
            var fresh = node("DrawOutLetter")
            verify(is_instance_valid(fresh) and not fresh.opened and not fresh.sheet.visible and not fresh.finishing and not fresh.dragging,label+" envelope reset for a fresh pull")
            for field: String in ["choice","extracted","flap_open"]:
                verify(not original.answer.has(field) and not disk.work("old_quarrel").get("answer",{}).has(field),label+" cleared "+field)
            verify(not disk.state.events.old_quarrel.choices.has("2") and not disk.state.flags.has("quarrel_route"),label+" no route committed")
        else:
            var restored_row = node("Sentence_0")
            verify(is_instance_valid(restored_row) and restored_row.marked and not original.finish_button.disabled,label+" retry keeps the crossed-out words")
            verify(_only_first_line(disk.work("old_quarrel").get("answer",{}).get("strikes",[])) and not disk.state.events.old_quarrel.choices.has("5") and not disk.state.flags.has("quarrel_strikes"),label+" draft retained without a decision")
    else:
        verify(journey.last_error.is_empty() and FileAccess.get_sha256(slot)!=prior,label+" verified replacement")
        var decision: Dictionary = disk.state.events.old_quarrel.choices.get("2",{})
        verify(decision.get("choice","")=="edit" and decision.get("extracted",false) and decision.get("flap_open",false) and disk.state.flags.get("quarrel_route","")=="edit",label+" edit and extraction committed together")
        if take_out:
            verify(disk.work("old_quarrel").get("answer",{}).get("extracted",false) and is_instance_valid(node("Sentence_0")),label+" sheet remains out")
        else:
            verify(_only_first_line(disk.state.flags.get("quarrel_strikes",[])) and _only_first_line(disk.state.events.old_quarrel.choices.get("5",{}).get("strikes",[])) and is_instance_valid(node("LetterHandling")),label+" one strike filed before resealing")
    return errors.is_empty()

# Keep edits, their undo order and the page in a single recoverable draft.
func _ink_revisions() -> void:
    var sheet = host.modal
    var row = node("Sentence_0")
    if not verify(is_instance_valid(row) and not row.marked,"first line available for editing"): return
    var span: Vector2 = row.text_span()
    var base: Vector2 = row.global_position + Vector2(0,row.size.y*.5)
    var left := base+Vector2(span.x,0)
    var right := base+Vector2(span.y,0)
    await slide_on_desk(left,left.lerp(right,.5))
    verify(not row.marked and sheet.answer.get("ink_history",[]).is_empty(),"half stroke cannot add an undo step")
    await slide_on_desk(left,right)
    verify(row.marked,"crossed by hand")
    await slide_on_desk(right,left)
    verify(not row.marked,"restored by hand")
    if not verify(await sheet.wait_for_pending_save(),"both hand edits verified"): return
    row.grab_focus()
    await key(KEY_ENTER)
    verify(row.marked and sheet.answer.ink_history==[[],[0],[]],"keyboard edit preserves the earlier two strokes")
    if not verify(await sheet.wait_for_pending_save(),"keyboard revision verified"): return
    var verified: Dictionary = journey.work("old_quarrel").answer.duplicate(true)
    verify(verified==sheet.answer,"visible words and complete history match disk")
    var slot: String = journey.path
    var prior := FileAccess.get_sha256(slot)
    var blocked := ProjectSettings.globalize_path(slot+".tmp")
    if not verify(DirAccess.make_dir_absolute(blocked)==OK,"occupy only this test draft's temporary file"): return
    await click("InkReset")
    await sheet.wait_for_pending_save()
    verify(sheet.answer==verified and not sheet.last_save_notice.is_empty() and sheet.notice.is_visible_in_tree() and sheet.notice.text==sheet.last_save_notice and FileAccess.get_sha256(slot)==prior,"failed erase retains the exact draft and undo history")
    verify(node("Sentence_0").marked and not node("InkUndo").disabled and not node("InkReset").disabled,"restore ink and controls after failed erase")
    await click("InkNext")
    await sheet.wait_for_pending_save()
    verify(sheet.answer==verified and is_instance_valid(node("Sentence_0")) and FileAccess.get_sha256(slot)==prior,"failed turn returns to the saved passage")
    if not verify(DirAccess.remove_absolute(blocked)==OK,"release the temporary slot"): return
    await click("InkNext")
    var anchor := int(sheet.answer.get("ink_anchor",0))
    verify(anchor>0,"the next page is visible immediately")
    await click("InkReset")
    verify(sheet.answer.strikes.is_empty(),"restore the entire original")
    await click("InkUndo")
    verify(sheet.answer.strikes==[0] and sheet.answer.ink_history==[[],[0],[]],"undo whole-sheet reset on another page")
    await key(KEY_ESCAPE)
    await settle(.8)
    if not verify(not is_instance_valid(host.modal) and journey.load_journey() and journey.token()==STRIKE,"put away without filing"): return
    var kept: Dictionary = journey.work("old_quarrel").answer
    verify(int(kept.ink_anchor)==anchor and _only_first_line(kept.strikes) and _ink_sequence(kept.ink_history,3),"reopen keeps page, marks and order")
    host.preferences.set_value("language","zh" if english else "en")
    await launch(false,-1)
    sheet=host.modal
    if not verify(int(sheet.answer.ink_anchor)==anchor,"other language uses same passage"): return
    for i in 6:
        if is_instance_valid(node("Sentence_0")): break
        if not await click("InkPrevious"): return
    if not verify(is_instance_valid(node("Sentence_0")) and node("Sentence_0").marked,"same ink in translation"): return
    await click("InkUndo")
    verify(not node("Sentence_0").marked and sheet.answer.strikes.is_empty() and _ink_sequence(sheet.answer.ink_history,2),"undo the key after switching languages")
    verify(sheet._revise_ink(range(journey.current_step().sentences.size())),"edit every clause")
    await click("CampaignFinish")
    await sheet.wait_for_pending_save()
    verify(sheet.reviewing_ink and journey.token()==STRIKE,"a blank letter still requires review")
    await click("InkUndo")
    verify(not sheet.reviewing_ink and sheet.answer.strikes.is_empty(),"blank can still be undone")
    await click("Sentence_0")
    _watch_step=STRIKE
    await click("CampaignFinish")
    await settle(1.0)
    _watch_step=""
    if not verify(journey.load_journey() and journey.token()==RESEAL,"finished exactly once and still needs a seal"): return
    verify(_only_first_line(journey.state.flags.quarrel_strikes) and _retry_marks==["step:"+CHOOSE,"step:"+STRIKE],"only the final chosen words go into the envelope")

# JSON reloads indices as floats. Check the numeric values as well as
# each empty entry, including the second empty entry after a reversal.
func _ink_sequence(history: Array, length: int) -> bool:
    if history.size()!=length: return false
    for i in history.size():
        if i==1:
            if not _only_first_line(history[i]): return false
        elif not history[i].is_empty(): return false
    return true

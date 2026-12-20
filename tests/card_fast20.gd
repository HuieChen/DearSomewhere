extends "res://tests/five_day_playthrough.gd"
## Isolated D1 checkpoint. Only the preceding roadside pickup is seeded.
## Each inspection, quick fold, cancellation and submission uses viewport input.
var j
var fold_clicks := 0
var replacements := 0

func tap_now(point: Vector2) -> void:
    var motion := InputEventMouseMotion.new()
    motion.position = point
    motion.global_position = point
    root.push_input(motion,true)
    for down: bool in [true,false]:
        var b := InputEventMouseButton.new()
        b.position = point
        b.global_position = point
        b.button_index = MOUSE_BUTTON_LEFT
        b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
        b.pressed = down
        root.push_input(b,true)

func card_checkpoint() -> bool:
    if not verify(j.new_journey(),"new isolated slot"):return false
    j.state.intro_seen = true
    j.state.briefings = {"1":true}
    for entry: Dictionary in j.catalog.events:
        if entry.id == "music_found":break
        if entry.get("optional",false):continue
        var progress: Dictionary = j.state.events[entry.id]
        progress.step = entry.steps.size()
        progress.done = true
    j.state.selected = "music_found"
    if not verify(j.submit("music_found:0",{"found":true,"card_listened":true},"chess_stall").is_empty(),"pick up card before the counter"):return false
    if not verify(j.load_journey() and not j.recovered_backup and j.token()=="music_found:1" and j.state.evidence.has("music_card"),"valid D1 pickup saved"):return false
    return verify(j.work("music_found").get("answer",{}).get("seen",[]).is_empty(),"neither face inspected")

func open_card() -> bool:
    host.campaign.sync_time()
    await host.campaign.begin_arrival()
    await wait_ready()
    await key(KEY_E)
    await settle(.4)
    return verify(is_instance_valid(host.modal) and host.modal==node("CampaignPaper") and node("EvidenceDesk")!=null and j.token()=="music_found:1","real counter opens inspection")

func fast_fold(fail_save: bool) -> bool:
    var paper = host.modal
    var desk = node("EvidenceDesk")
    var button := node("PageNext") as Button
    var tag := "failed" if fail_save else "saved"
    if not verify(button!=null and button.is_visible_in_tree() and not button.disabled and paper.page==0 and not desk.found and paper.card_player.playing,tag+" unexamined inside"):return false
    if not await click("LoupeDock"):return false
    if not verify(desk.carrying and desk.lens.visible and not desk.found,tag+" glass is in hand"):return false
    var ink := node("InspectMark").get_global_rect().get_center()
    var tab := button.get_global_rect().get_center()
    var desk_script: Script = desk.get_script()
    replacements = 0
    fold_clicks = 0
    var count_desk := func(child: Node):
        if child.get_script()==desk_script:replacements+=1
    paper.area.child_entered_tree.connect(count_desk)
    button.pressed.connect(func():fold_clicks+=1)
    var slot: String = j.path
    var before := FileAccess.get_sha256(slot)
    # The slot itself is a file, so a child of it is an unwritable save path.
    if fail_save:j.path = slot+"/blocked.json"
    # Keep one real writer awaiting acknowledgement so even a fast SSD cannot
    # finish the inspection before both clicks. No game flag or signal is forged.
    var prior = j.begin_arrival({})
    if not verify(prior!=null,tag+" exclusive writer"):j.path=slot;return false
    var frame := Engine.get_process_frames()
    tap_now(ink)
    verify(desk.found and paper.table_saving and paper.answer.seen==[0] and paper.page==0,tag+" loupe reveals only the inside while saving")
    tap_now(tab)
    tap_now(tab)
    verify(fold_clicks==2 and frame==Engine.get_process_frames() and paper.table_saving and paper.page==0,tag+" both clicks hit the live fold tab before acknowledgement")
    var accepted: bool = await j.finish_arrival(self,prior)
    verify(accepted!=fail_save,tag+" controlled writer status")
    var done := await wait_for_table_write(tag+" observation and queued turn")
    j.path=slot
    if not done:return false
    await settle(.45)
    paper.area.child_entered_tree.disconnect(count_desk)
    var recorded: Dictionary = j.work("music_found").get("answer",{})
    await shot("card-fast-"+tag)
    if fail_save:
        verify(before==FileAccess.get_sha256(slot) and recorded.get("seen",[]).is_empty(),"failed observation does not change the checkpoint")
        return verify(paper.page==0 and paper.answer.seen.is_empty() and not node("EvidenceDesk").found and not paper.notice.text.is_empty() and paper.finish_button.disabled and node("Authored_music_open")!=null,"failed observation discards the fold and allows retry")
    verify(replacements==1 and paper.page==1 and node("PagePrevious")!=null and node("Authored_music_folded")!=null and not paper.card_player.playing,"only one fold, now silent")
    verify(paper.answer.seen==[0] and paper.finish_button.disabled and not node("EvidenceDesk").found,"folding does not examine the reverse")
    return verify(recorded.get("page",-1)==1 and recorded.get("seen",[])==[0] and paper.notice.text.is_empty(),"turn and only the first finding acknowledged")

func exercise() -> void:
    if not card_checkpoint() or not await open_card():return
    if not await fast_fold(true):return
    if not await fast_fold(false):return
    # Inspect the primary save before Close can supply a second checkpoint.
    var data = JSON.parse_string(FileAccess.get_file_as_string(j.path))
    if not verify(data is Dictionary,"readable primary slot"):return
    var record: Dictionary = data.events.music_found.work.get("1",{}).get("answer",{})
    var seen: Array = record.get("seen",[])
    if not verify(record.get("page",-1)==1 and seen.size()==1 and int(seen[0])==0,"both writes on disk before Close"):return
    if not await click("CampaignClose"):return
    await wait_ready()
    if not verify(not is_instance_valid(host.modal) and j.load_journey() and not j.recovered_backup and j.token()=="music_found:1","reload primary checkpoint"):return
    if not await open_card():return
    var paper = host.modal
    if not verify(paper.page==1 and paper.answer.seen==[0] and not node("EvidenceDesk").found and paper.finish_button.disabled and not paper.card_player.playing,"reopened reverse still needs the glass"):return
    await shot("card-fast-reopened")
    await inspect_detail()
    if not verify(node("EvidenceDesk").found and paper.answer.seen==[0,1] and not paper.finish_button.disabled and not paper.notice.text.is_empty(),"second real observation enables filing"):return
    await shot("card-fast-examined")
    if not await click("CampaignFinish"):return
    await wait_ready()
    verify(j.token()=="music_found:2" and j.load_journey() and not j.recovered_backup and j.token()=="music_found:2" and j.state.events.music_found.choices["1"].seen==[0,1],"file exactly once with both observations saved")

func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.size = Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var slot := "user://qa/card-fast20/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path = slot+"world.json"
    host.preferences.path = slot+"prefs.json"
    host.preferences.values.language = "en" if english else "zh"
    host.preferences.values.text_speed = "instant"
    host.core.new_game()
    j = host.campaign.journey
    j.path = slot+"journey.json"
    await exercise()
    print("CARD_FAST ",host.preferences.values.language," checks=",checks," failures=",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

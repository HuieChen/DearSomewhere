extends "res://tests/puzzles/folio_route.gd"

func run()->void:
    var args:=OS.get_cmdline_user_args()
    root.mode=Window.MODE_WINDOWED
    root.unfocusable="--native" not in args
    root.content_scale_size=Vector2i(1600,900)
    _lang="en" if "--english" in args else "zh"
    root.size=Vector2i(960,540) if _lang=="en" else Vector2i(1280,720)
    for arg:String in args:
        if arg.begins_with("--width="):
            var w:=arg.trim_prefix("--width=").to_int()
            root.size=Vector2i(w,roundi(w*9/16.0))
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/leaf/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=folder+"legacy.json"
    host.preferences.path=folder+"prefs.json"
    host.preferences.values.language=_lang
    var j=host.campaign.journey
    j.path=folder+"journey.json"
    host.core.new_game()
    j.new_journey()
    host._post_office_room(0)
    await wait_ready()
    if "--retry" in args or "--last-close" in args:
        await exercise_flyer("--last-close" in args)
    else:
        verify(await route("offer:0"),"counter repair with real viewport input")
    report_result()
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func report_result()->void:
    print("FLYER ",_lang," checks=",checks," failures=",errors.size()," ",errors)

func use_piece(tag:String)->void:
    _leaf.run(_leaf.act.bind(tag,Vector2.ZERO,false))

func exercise_flyer(close_now:bool)->void:
    var j=host.campaign.journey
    prepare_event(j,j.event("offer"),"offer",0)
    host.campaign._open_paper(j.current_step())
    await settle(.42)
    if node("EvidenceFolio")==null and not await click("ObjectTabA2"):return
    _leaf=node("ObjectA2")
    if not verify(is_instance_valid(_leaf),"flyer opens"):return
    var paper=host.modal
    var folio=paper.case_page
    var slot:String=j.path
    _prefix=_lang+"-A2"
    await move_keys(["tongs"])
    await paper.wait_for_pending_save()
    verify(j.work("offer").answer.leaf.tool=="tongs","first pickup recorded")
    use_piece("scrap")
    verify(paper.table_saving and _leaf.d.clean,"immediate flake feedback")
    _leaf.undo_one()
    verify(not _leaf.d.get("clean",false),"immediate undo")
    await process_frame
    await process_frame
    use_piece("scrap")
    _leaf.reset_leaf()
    _leaf.undo_one()
    verify(_leaf.d.clean,"undo reset while checking the previous move")
    folio.put_back()
    verify(paper.case_page==folio and paper.close_after_table,"defer insert close")
    await paper.wait_for_pending_save()
    await process_frame
    verify(not is_instance_valid(paper.case_page),"one close returns to the letter")
    var restored:=State.new()
    restored.path=slot
    if not verify(restored.load_journey() and restored.work("offer").answer.leaf.get("clean",false),"latest repair survived a reload"):return
    if not await click("ObjectTabA2"):return
    _leaf=node("ObjectA2")
    folio=paper.case_page
    verify(_leaf.d.clean and _leaf._past.is_empty(),"only verified pieces on reopen")
    for i in 12:
        if _leaf.d.get("fixed",false):break
        _leaf.run(_leaf.assist)
    await paper.wait_for_pending_save()
    verify(_leaf.d.get("fixed",false) and not _leaf.d.has("repair_done"),"taped, awaiting identification")
    if not close_now:
        var old:=FileAccess.get_file_as_bytes(slot)
        var history:Array=_leaf._past.duplicate(true)
        j.path=slot+"/cannot-write.json"
        use_piece("proof1")
        verify(paper.table_saving and node("FileFinding")==null,"no premature filing")
        await host._close_window_after_save()
        j.path=slot
        verify(not host._window_close_pending and host.modal==paper and not paper.table_saving,"failed write keeps the window open")
        verify(_leaf._result.is_empty() and not _leaf.d.has("repair_done") and _leaf._past==history,"failed proof restores history")
        verify(node("FileFinding")==null and not paper.answer.get("case_verified",false),"no phantom receipt")
        verify(not folio.detail.text.is_empty() and FileAccess.get_file_as_bytes(slot)==old,"retry on original file")
        _leaf.undo_one()
        await paper.wait_for_pending_save()
        verify(not _leaf.d.get("fixed",false),"undo after failure")
        _leaf.run(_leaf.assist)
        await paper.wait_for_pending_save()
    use_piece("proof1")
    verify(paper.table_saving and node("FileFinding")==null,"last action awaiting disk check")
    if close_now:return
    await paper.wait_for_pending_save()
    verify(node("FileFinding")!=null and j.token()=="offer:0","saved result visible without advancing")
    verify(restored.load_journey() and restored.work("offer").answer.leaf.repair_done and restored.work("offer").answer.case_verified,"retry survives reload")

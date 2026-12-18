extends "res://tests/five_day_playthrough.gd"

const Closing=preload("res://scripts/campaign/closing_memories.gd")

func snap_and_return(square:=false)->bool:
    if not await click("TakeTownPrint"):return false
    await settle(.5)
    if square:await click("PhotoFormat")
    if not await click("CameraShutter"):return false
    var timer:=Time.get_ticks_msec()+5000
    while is_instance_valid(host.modal) and host.modal.name=="FieldCamera" and host.modal.capture_busy and Time.get_ticks_msec()<timer:
        await process_frame
    await settle(.8)
    if not await click("CloseCamera"):return false
    await settle(.65)
    return verify(is_instance_valid(node("PinTownPrint")) and node("PinTownPrint").is_visible_in_tree(),"camera returns to the last page")

func carry_print(target:Vector2,canceled:=false,lose_focus:=false)->void:
    var paper:=node("ReplyPrint")
    var start:Vector2=paper.get_global_transform()*(paper.size*.5)
    var transform:=root.get_final_transform()
    var original:=paper.position
    var down:=InputEventMouseButton.new()
    down.position=transform*start
    down.global_position=down.position
    down.button_index=MOUSE_BUTTON_LEFT
    down.pressed=true
    Input.parse_input_event(down)
    await process_frame
    var reply:=node("TownReply")
    verify(reply.holding,"hold print")
    var old=host.campaign.journey.state.flags.get("town_reply_photo","")
    for i in range(1,9):
        var move:=InputEventMouseMotion.new()
        move.position=transform*start.lerp(target,i/8.0)
        move.global_position=move.position
        move.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(move)
        await process_frame
    verify((paper.get_global_transform()*(paper.size*.5)).distance_to(target)<5,"photo stays beneath pointer")
    verify(host.campaign.journey.state.flags.get("town_reply_photo","")==old,"no change until release")
    if lose_focus:reply.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    if not canceled and not lose_focus and target.x<1100:
        verify(reply.clip.visible,"paper clip shows a valid drop")
        await shot("over-letter")
    var up:=InputEventMouseButton.new()
    up.position=transform*target
    up.global_position=up.position
    up.button_index=MOUSE_BUTTON_LEFT
    up.pressed=false
    up.canceled=canceled
    Input.parse_input_event(up)
    await settle(.42)
    verify(not reply.holding and paper.position.distance_to(original)<1,"print returns to the side of the letter")

func run()->void:
    root.unfocusable=true
    var viewport:=Vector2i(1600,900)
    if "--small" in OS.get_cmdline_user_args():viewport=Vector2i(1280,720)
    if "--wide" in OS.get_cmdline_user_args():viewport=Vector2i(1920,1080)
    root.size=viewport
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    if not Array(OS.get_cmdline_user_args()).any(func(arg:String):return arg.begins_with("--qa-out=")):
        evidence="user://qa/town_print_"+str(Time.get_unix_time_from_system())+"/"
    var folder:=evidence+"qa/"
    DirAccess.make_dir_recursive_absolute(folder)
    host.core.save_path=folder+"legacy.json"
    host.preferences.path=folder+"prefs.json"
    host.campaign.journey.path=folder+"campaign.json"
    var source:=""
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--checkpoint="):source=arg.trim_prefix("--checkpoint=")
    var j=host.campaign.journey
    if not source.is_empty():
        verify(DirAccess.copy_absolute(source,j.path)==OK and j.load_journey(),"load supplied day 5 checkpoint")
    else:
        verify(j.new_journey(),"new isolated slot")
        j.state.day=5
        j.state.events.solmere.step=j.event("solmere").steps.size()
        j.state.events.solmere.done=true
        verify(j.save() and j.load_journey(),"restore after the town letter")
    verify(j.state.events.solmere.done,"day 5 after public handoff")
    var before:String=j.token()
    host.preferences.set_value("language","zh")
    await host._post_office_room(0)
    await wait_ready()
    if not await click("TownLetter"):quit(1);return
    verify(not node("TownReply").is_visible_in_tree(),"letter first")
    var paper_center:Vector2=node("KeptLetterDocument").get_global_rect().get_center()
    await roll_paper(Vector2(120,450),1)
    await settle(.4)
    verify(node("KeptLetterPrevious").disabled,"the desk margin cannot turn a letter")
    await roll_paper(paper_center,1)
    await settle(.4)
    verify(node("TownReply").is_visible_in_tree(),"wheel turns the kept letter")
    await roll_paper(paper_center,1)
    await settle(.4)
    verify(node("TownReply").is_visible_in_tree(),"wheel coasting stops before folding")
    await key(KEY_PAGEUP)
    await settle(.4)
    verify(node("KeptLetterPrevious").disabled,"page up returns to the first sheet")
    await key(KEY_PAGEDOWN)
    await settle(.4)
    verify(node("TownReply").is_visible_in_tree(),"page down reopens the last sheet")
    await roll_paper(paper_center,-1)
    await settle(.4)
    verify(node("KeptLetterPrevious").disabled and j.token()==before,"reverse wheel restores the first page without filing a reply")
    await click("KeptLetterNext")
    await settle(.5)
    await shot("before")
    verify(node("TakeTownPrint").is_visible_in_tree() and not node("PinTownPrint").visible,"no shots taken here yet")
    # The album, unlike a reply, can contain pictures taken on an earlier journey.
    var album:String=host._photo_directory()
    DirAccess.make_dir_recursive_absolute(album)
    var old_path:=album.path_join("DearSomewhere_ZZ_previous.png")
    var sample:=Image.create_empty(160,90,false,Image.FORMAT_RGB8)
    sample.fill(Color.PURPLE)
    verify(sample.save_png(old_path)==OK,"older test print")
    await click("TakeTownPrint")
    await settle(.6)
    await click("CloseCamera")
    await settle(.65)
    verify(node("TakeTownPrint").is_visible_in_tree() and not node("PinTownPrint").visible,"cancel never imports a print from the global album")
    if not await snap_and_return():quit(1);return
    await shot("print")
    verify(not j.state.flags.has("town_reply_photo"),"no auto posting")
    verify(Closing.print_files(host).size()==1 and old_path not in Closing.print_files(host),"only this journey appears at the end")
    await carry_print(Vector2(1200,372))
    await carry_print(Vector2(850,394),true)
    await carry_print(Vector2(910,430),false,true)
    verify(not j.state.flags.has("town_reply_photo") and not node("TownReply").clip.visible,"miss, canceled release and lost focus can't pin")
    await carry_print(Vector2(990,368))
    await settle(.5)
    var first:=str(j.state.flags.get("town_reply_photo",""))
    verify(not first.is_empty() and node("PinnedPrint")!=null,"visible on board")
    await carry_print(Vector2(997,388))
    verify(j.state.flags.get("town_reply_photo","")==first,"placing the same photo twice never detaches it")
    await click("KeptLetterClose")
    await settle(.6)
    await shot("on-wall")
    verify(j.load_journey() and str(j.state.flags.get("town_reply_photo",""))==first,"choice saved")
    await host._post_office_room(0)
    await wait_ready()
    verify(node("PinnedPrint")!=null,"still on board")
    host.preferences.set_value("language","en")
    await click("TownLetter")
    await click("KeptLetterNext")
    await settle(.5)
    await shot("reopened")
    verify(node("PinTownPrint").text=="Unpin photo","saved choice shown")
    verify(node("TownReply").clip.visible,"clip attached to the chosen print")
    if not await snap_and_return(true):quit(1);return
    verify(node("NextTownPrint").visible,"two prints")
    verify(node("PinTownPrint").text=="Use this one","newest print offered, not applied")
    var ending:=Closing.print_files(host)
    verify(ending.size()==1 and ending[0].get_file()==first,"pinned print wins over the newer shot of the same place")
    await click("PreviousTownPrint")
    verify(node("PinTownPrint").text=="Unpin photo","old print remains selected")
    node("PreviousTownPrint").grab_focus()
    await key(KEY_RIGHT)
    verify(node("PinTownPrint").text=="Use this one" and not node("TownReply").clip.visible,"keys browse photos when focused")
    verify(node("ReplyPrint").size.y>350,"instant print in portrait frame")
    await click("TakeTownPrint")
    await settle(.5)
    await key(KEY_ESCAPE)
    await settle(.65)
    verify(node("PinTownPrint").text=="Use this one","escape returns to the same selection")
    await shot("second")
    var save_path:String=j.path
    j.path=save_path+"/reject.json"
    await carry_print(Vector2(999,478))
    verify(j.state.flags.get("town_reply_photo","")==first and not node("TownReply").clip.visible,"failed replacement keeps both prints in place")
    var warning:=node("PhotoSaveProblem")
    verify(warning.is_visible_in_tree() and not warning.get_global_rect().intersects(node("TownReply").page.get_global_rect()),"failed save notice beside print leaves handwriting readable")
    var ink:=node("PhotoSaveMessage")
    verify(warning.get_global_rect().encloses(ink.get_global_rect()) and node("PinTownPrint").get_theme_font("font").get_string_size(ink.accessibility_name,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=ink.size.x,"English text fits on the slip itself")
    await shot("try-again")
    j.path=save_path
    await carry_print(Vector2(999,478))
    verify(not warning.visible,"successful retry clears photo slip")
    var second:=str(j.state.flags.get("town_reply_photo",""))
    verify(not second.is_empty() and second!=first,"replace")
    verify(node("TownReply").clip.visible and node("PinnedPrint").size.y>70,"clip and square print updated")
    await key(KEY_ESCAPE)
    await settle(.65)
    var miniature:=node("PinnedPrint")
    await shot("small-wall")
    host.preferences.set_value("language","zh")
    await click_at(miniature.get_global_transform()*Vector2(38,74))
    await settle(.6)
    verify(node("KeptLetterNext")!=null,"bottom of the pinned photo reopens its letter")
    await click("KeptLetterNext")
    var album_order:Array=j.state.closing_photos.duplicate()
    j.state.closing_photos=[]
    verify(Closing.print_files(host)==[album.path_join(second)],"choice survives aging out of recent photos")
    j.state.closing_photos=album_order
    var valid_path:String=j.path
    j.path=valid_path+"/no.json"
    await click("PinTownPrint")
    verify(j.state.flags.get("town_reply_photo","")==second and node("PinnedPrint")!=null,"failed write rolls back")
    warning=node("PhotoSaveProblem")
    ink=node("PhotoSaveMessage")
    verify(warning.is_visible_in_tree() and warning.get_global_rect().encloses(ink.get_global_rect()) and ink.accessibility_name.begins_with("没存上") and node("PinTownPrint").get_theme_font("font").get_string_size(ink.accessibility_name,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=ink.size.x,"Chinese unpin error fits on a new slip")
    await shot("try-again-zh")
    j.path=valid_path
    await click("PinTownPrint")
    verify(not j.state.flags.has("town_reply_photo") and node("PinnedPrint")==null,"unpin")
    await key(KEY_ESCAPE)
    await settle(.6)
    verify(j.load_journey() and j.token()==before and not j.state.flags.has("town_reply_photo"),"no story changes")
    verify(FileAccess.file_exists(host._photo_directory().path_join(first)) and FileAccess.file_exists(host._photo_directory().path_join(second)),"album originals stay")
    verify(j.select_chapter(1),"go back to the first day")
    await host._post_office_room(0)
    await wait_ready()
    verify(node("TownLetter")==null,"no story leak in prior chapter")
    verify(j.select_chapter(5),"return to fifth day")
    j.state.flags.town_reply_photo="DearSomewhere_deleted.png"
    var corrupt:=album.path_join("DearSomewhere_cutoff.png")
    var broken:=FileAccess.open(corrupt,FileAccess.WRITE)
    broken.store_string("truncated")
    broken.close()
    j.state.closing_photos=[corrupt.get_file(),"../"+old_path.get_file(),null,42]
    await host._post_office_room(0)
    await wait_ready()
    verify(node("PinnedPrint")==null,"missing print leaves the actual letter available")
    await click("TownLetter")
    await click("KeptLetterNext")
    await settle(.5)
    verify(not node("PinTownPrint").visible and node("TakeTownPrint").visible,"ignore corrupt, missing and non-album paths")
    await key(KEY_ESCAPE)
    await settle(.5)
    print("TOWN_PHOTO ",checks," failures=",errors.size(),errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

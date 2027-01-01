extends "res://tests/sea_correspondence_input.gd"
## Exercise the game dispatcher, including Back and a real unwritable save target.
## Run in an empty workshop-qa profile only.

func pointer(point:Vector2,action:String)->void:
    var event:InputEventMouse
    if action in ["move","hover"]:
        event=InputEventMouseMotion.new()
    else:
        event=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_RIGHT if action.begins_with("right") else MOUSE_BUTTON_LEFT
        event.pressed=action.ends_with("down")
        event.canceled=action=="cancel"
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if action not in ["up","cancel","hover"] else 0
    if action=="right-down":event.button_mask|=MOUSE_BUTTON_MASK_RIGHT
    event.position=root.get_final_transform()*(point*(1600.0/1440.0))
    event.global_position=event.position
    Input.parse_input_event(event)
    await process_frame

func hold(b,start:Vector2,end:Vector2)->void:
    await pointer(start,"down")
    await pointer(start.lerp(end,.5),"move")
    await pointer(end,"move")
    verify(b.dragging,"grab the visible object")
    if b.at_sea:verify(b.distance>.16,"push past the release threshold")
    else:verify(absf(b.progress-b.phase)>.25,"move the part past its catch")

func interrupt(b,end:Vector2,how:String)->void:
    match how:
        "right":
            await pointer(end,"right-down")
            await pointer(end,"right-up")
        "escape":await key(KEY_ESCAPE)
        "focus":b.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        "system":await pointer(end,"cancel")
        "lost":await pointer(end+Vector2(0,-10),"hover")
    verify(is_instance_valid(b) and not b.dragging and not b.tap_candidate,how+" ends the grip")
    if how=="right":await pointer(end+Vector2(0,-14),"move")
    await pointer(end,"up")
    await settle(.18)

func check_mail(desk)->void:
    await desk_click("DeskSeaMail")
    await settle(.35)
    verify(not desk.coast.writing_own,"turning a page did not recreate the sent draft")
    if not await desk_click("Drift0"):return
    await settle(.48)
    var shore=desk.coast
    var letters:=Tide.load_log()
    for i in 3:
        var b=shore.opener
        var start:Vector2=b.get_global_transform()*b.grip(2-i).get_center()
        var end:Vector2=start+[Vector2(100,0),Vector2(342,0),Vector2(0,278)][i]
        await hold(b,start,end)
        await interrupt(b,end,"escape" if i==1 else "right")
        if not verify(is_instance_valid(b) and b.visible and b.phase==3-i and is_equal_approx(b.progress,float(3-i)),"stay at the same reading step"):return
        verify(Tide.load_log()==letters and shore.unread_count==1,"no read before the sheet opens")
        if i==0:verify(b.cork_seated and desk.audio.last_clip!="cork_pop","preview is silent")
        if i!=2:
            await desk_click("BottleNext")
            await settle(.55)
    await key(KEY_ESCAPE)
    verify(node("Drift0")!=null,"Back without a drag returns to the tide")
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(desk.coast),"second Back returns to writing")

func reply_after_sending(desk)->void:
    if not await desk_click("Mail") or not await desk_click("Read0"):return
    await settle(.4)
    for step in 4:
        if not await desk_click("BottleNext"):return
        await settle(.8)
    if not verify(desk.reading and desk.page_index()==0 and not is_instance_valid(desk.bottle),"open the actual sent copy"):return
    if not await desk_click("NextPage"):return
    if not verify(desk.page_index()==1 and desk.draft().current==0,"archived bookmark stays separate from live paper"):return
    var save:="user://postal_writing_desk.json"
    var digest:=FileAccess.get_sha256(save)
    var before:Dictionary=desk.state.duplicate(true)
    var blocker:=ProjectSettings.globalize_path(save+".tmp")
    if not verify(not digest.is_empty() and DirAccess.make_dir_absolute(blocker)==OK,"interrupt only the isolated reply write"):return
    var clicked:=await desk_click("Reply")
    if not verify(DirAccess.remove_absolute(blocker)==OK,"restore reply writes") or not clicked:return
    verify(FileAccess.get_sha256(save)==digest and desk.state==before,"failed reply neither archives nor loses a draft")
    if not verify(desk.reading and desk.page_index()==1 and desk.status.visible,"stay on the same page with retry available"):return
    await shot("reply-retry")
    if not await desk_click("Reply"):return
    if not verify(desk.active_letter()=="own" and desk.draft().has("reply_to") and not desk.draft().has("sea_source"),"private reply starts outside the sea slot"):return
    desk.editor.insert_text_at_caret("A private reply.")
    await settle(.4)
    if not await desk_click("SaveDraft"):return
    var disk=JSON.parse_string(FileAccess.get_file_as_string(save))
    verify(disk.active_letter=="own" and disk.draft.pages[0].text=="A private reply." and disk.draft.reply_to==int(before.archive[0].created),"reply stored as personal mail")
    var snapshot:Dictionary=JSON.parse_string(JSON.stringify(before))
    verify(disk.archive.size()==1 and disk.archive[0].work==snapshot.archive[0].work and disk.shelved.sea_personal==snapshot.draft,"no extra draft or edits to the bottle after rereading")
    if not await desk_click("DeskSeaMail") or not await desk_click("WriteSeaBottle"):return
    verify(desk.active_letter()=="sea_personal" and desk.editor.text.is_empty() and desk.state.shelved.own.pages[0].text=="A private reply.","fresh bottle cannot acquire private text")

func check_send(desk,line:String)->void:
    await desk_click("CampaignFinish")
    await settle(.4)
    var b=desk.bottle
    if not verify(is_instance_valid(b),"launch from a real personal draft"):return
    var count:int=b.tray.get_child_count()
    var roll_prompt:String=node("BottleHint").text if node("BottleHint")!=null else ""
    await desk_click("Glass3")
    for attempt in 2:await desk_click("BottleNext")
    verify(b.phase==0 and b.tray.get_child_count()==count and node("BottleHint")!=null and node("BottleHint").text!=roll_prompt,"two pages cannot fit in the small bottle, one explanation")
    verify(node("BottleHint")!=null and node("BottleHint").size.x<=652,"capacity hint stays on its slip")
    await shot("too-small")
    await desk_click("Glass0")
    verify(node("BottleHint")!=null and node("BottleHint").text==roll_prompt,"fitting glass restores the rolling instruction")
    for step in 3:
        var start:Vector2=b.grip(step).get_center()
        var end:Vector2=start+[Vector2(0,-195),Vector2(-375,0),Vector2(0,-160)][step]
        await hold(b,start,end)
        if step==2:verify(not b.cork_seated and desk.audio.last_clip!="cork_close","cork does not seat in the hand")
        await interrupt(b,end,"escape" if step==1 else "right")
        if not verify(is_instance_valid(b) and b.phase==step and is_equal_approx(b.progress,float(step)),"cancel packing step %d"%step):return
        verify(not b.cork_seated and desk.work().pages[0].text==line and desk.editor.text=="Anne","keep the same letter and loose cork")
        await desk_click("BottleNext")
        await settle(.88)
    verify(b.cork_seated and desk.audio.last_clip=="cork_close","seat once after committing")
    await desk_click("BottleSea")
    await settle(.5)
    var save:String=desk.SAVE
    var prior:=FileAccess.get_sha256(save)
    var children:int=b.tray.get_child_count()
    var blocker:=ProjectSettings.globalize_path(save+".tmp")
    if not verify(not prior.is_empty() and DirAccess.make_dir_absolute(blocker)==OK,"block only this isolated temporary file"):return
    for attempt in 2:
        await desk_click("ShorePush")
        verify(not b.released and desk.state.get("archive",[]).is_empty() and FileAccess.get_sha256(save)==prior,"a failed send leaves no copy")
        verify(b.tray.get_child_count()==children and node("ShoreHint")!=null,"reuse one line for failures")
    var notice:=node("ShoreHint") as Label
    verify(notice!=null and notice.text.contains(desk.t("保存","save")) and notice.size.x<=674 and notice.size.y<=55,"save error fits the original line")
    await shot("retry")
    if not verify(DirAccess.remove_absolute(blocker)==OK,"restore writes"):return
    for how in ["right","escape","system","focus","lost"]:
        var start:Vector2=b.sea_center(0.0)
        var end:=start+Vector2(3,-140)
        await hold(b,start,end)
        if how=="right":await shot("held")
        await interrupt(b,end,how)
        print("SHORE ",how," released=",b.released," archive=",desk.state.get("archive",[]).size())
        if how=="right":await shot("after-right")
        if not verify(b.at_sea and not b.released and is_zero_approx(b.distance) and is_instance_valid(node("ShorePush")),how+" leaves the bottle on shore"):return
        verify(FileAccess.get_sha256(save)==prior and desk.state.get("archive",[]).is_empty(),how+" cannot send or write")
    await key(KEY_ESCAPE)
    verify(not b.at_sea and b.phase==3 and b.cork_seated,"ordinary Back keeps the sealed bottle")
    await desk_click("BottleSea")
    await settle(.45)
    var a:Vector2=b.sea_center(0.0)
    var z:=a+Vector2(5,-132)
    await hold(b,a,z)
    await pointer(z,"up")
    await settle(.24)
    var stored=JSON.parse_string(FileAccess.get_file_as_string(save))
    if verify(b.released and stored.get("archive",[]).size()==1,"deliberate release creates one copy"):
        var copy:Dictionary=stored.archive[0]
        verify(copy.meta.adrift and copy.work.pages.size()==2 and copy.work.pages[0].text==line and copy.work.pages[1].text=="Anne","both pages make it into the saved bottle")
    await settle(4.65)
    verify(node("ShoreDone")!=null and Tide.load_log().opened.is_empty(),"end at the water with incoming mail untouched")
    await shot("sent")

func run()->void:
    if not OS.get_user_data_dir().contains("workshop-qa") or FileAccess.file_exists(Tide.SAVE) or FileAccess.file_exists("user://postal_writing_desk.json"):
        quit(2);return
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var en:bool="--english" in OS.get_cmdline_user_args()
    var width:=960 if en else 1280
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(width,width*9/16)
    await process_frame
    verify(root.size.x==width,"window width")
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/sea-cancel.json"
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated campaign")
    j.state.intro_seen=true
    host._post_office_room(0)
    await settle(.92)
    host._open_sea_mail()
    await settle(.55)
    if await click("WriteSeaBottle"):
        await settle(.45)
        var desk=host.modal.desk
        var line:="I saw two swallows at the pier." if en else "今天在码头看见两只燕子。"
        desk.editor.insert_text_at_caret(line)
        await settle(.35)
        await desk_click("NewPage")
        desk.editor.insert_text_at_caret("Anne")
        await settle(.5)
        verify(desk.work().pages.size()==2,"both pages on the desk")
        await check_send(desk,line)
        if is_instance_valid(desk.bottle) and node("ShoreDone")!=null:
            await desk_click("ShoreDone")
            await settle(.42)
            var mailed:Dictionary=desk.state.archive.back()
            var before_page:int=desk.page_index()
            if await desk_click("PreviousPage"):
                verify(before_page==1 and desk.page_index()==0,"look at the first sheet again")
                verify(desk.keep("bottle",mailed.meta.duplicate()) and desk.state.archive.size()==1,"viewing the first page cannot duplicate the bottle")
                verify(mailed.work.current==1 and desk.draft().current==0,"comparison does not change either page")
                var revised:Dictionary=desk.draft().duplicate(true)
                revised.pages[1].text+="!"
                verify(not preload("res://modules/letter_office/atelier/shore_mail.gd").bottled(desk.state,revised),"a real edit still counts")
            await check_mail(desk)
            if errors.is_empty():await reply_after_sending(desk)
    await retire_fixture()
    print("SEA CANCEL ",root.size," checks=",checks," errors=",errors)
    quit(0 if errors.is_empty() else 1)

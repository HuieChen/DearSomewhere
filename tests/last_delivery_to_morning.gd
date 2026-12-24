extends "res://tests/loft_bedtime_input.gd"
## Start before the final dispatch on day four. From the radio through to
## the next counter, every action uses the game's actual controls.
var recording := false
var night_seen := false
var black_seen := false

func _record() -> void:
    if sequence.size()>=2200:return
    var stamp:=Time.get_ticks_msec()-started
    var surface:=node("SceneTransition")
    var progress:=0.0
    if is_instance_valid(surface) and surface.bedtime and surface._falling_asleep:
        progress=surface._sleep_progress
    var light:=root.find_child("PillowLight",true,false) as Node2D
    var image:=root.get_texture().get_image()
    var path:="frame-%04d.jpg"%sequence.size()
    if image.save_jpg(evidence+path,.94)!=OK:
        push_error("Cannot write "+path)
        return
    if progress>.53 and progress<.69:night_seen=true
    if progress>=.999 and image.get_pixel(10,10).v<.02 and image.get_pixel(800,450).v<.02:black_seen=true
    sequence.append({"path":path,"ms":stamp,"phase":phase,"sleep":progress,
        "day":host.campaign.journey.state.day,"view":host.view,"busy":host.busy,
        "surface":str(host.modal.name) if is_instance_valid(host.modal) else "",
        "light":light.modulate.a if light!=null and light.is_visible_in_tree() else 0.0})

func _stop_frames()->void:
    if not recording:return
    RenderingServer.frame_post_draw.disconnect(_record)
    recording=false
    var out:=FileAccess.open(evidence+"frames.json",FileAccess.WRITE)
    out.store_string(JSON.stringify(sequence))
    out.close()
    verify(night_seen and black_seen,"sleep animation and a completely dark frame")
    verify(not sequence.is_empty() and sequence.back().phase=="morning","capture through dawn")

func _visit(label:String,interval:=.65)->void:
    phase=label
    await settle(interval)
    await shot(label)
    print("ROUTE ",label," ",host.view," ",host.campaign.task_hud_text.replace("\n"," / ")," frames=",sequence.size())

func _route()->void:
    var j=host.campaign.journey
    _day_state(4,true)
    # Reopen only the dispatch about to be played, with no evening observations.
    j.state.events.radio.step=3
    j.state.events.radio.done=false
    j.state.events.radio.collected=true
    j.state.selected="radio"
    j.state.attic.erase("4")
    j.state.minute=j.progress_minute()
    host.core.state.day=4
    host.core.state.location="post_office"
    await host._post_office_room(0)
    await wait_ready()
    if not verify(j.token()=="radio:3" and not j.day_complete(),"one dispatch remains"):return
    if not await open_current():return
    var radio:=node("ArthurRadioTuner")
    if not verify(radio!=null,"Arthur receives the radio at the chess stall"):return
    var dial:Rect2=radio.get_global_transform()*radio.SCALE
    await click_at(dial.position+dial.size*Vector2(.73,.5))
    await settle(.9)
    if not await click("ConfirmRadioStation"):return
    if not verify(j.work("radio").get("radio_tuned",false),"station confirmed before handoff"):return
    if "--frames" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
        phase="hand"
        started=Time.get_ticks_msec()
        recording=true
        RenderingServer.frame_post_draw.connect(_record)
    for i in 16:
        if j.token()!="radio:3":break
        if not verify(is_instance_valid(node("AdvanceDialogue")),"speaker for the final handoff"):return
        await read_spoken_line()
        await settle(.5)
        await click("AdvanceDialogue")
    var until:=Time.get_ticks_msec()+3000
    while node("DeliveryContinue")==null and Time.get_ticks_msec()<until:await process_frame
    if not verify(j.day_complete() and not j.delivery_record("radio:3").is_empty() and node("DeliveryContinue")!=null,"a saved, signed receipt ends work"):return
    await _visit("signed",.95)
    phase="file"
    await click("DeliveryContinue")
    await _visit("home",1.8)
    if not verify(host.campaign.task_hud_text==host._tr("回邮局\n上阁楼休息","Post office\nRest upstairs"),"the slip points home after filing"):return
    await click("OpenTasks")
    await _visit("slip")
    if not verify(node("TasksToMap")!=null,"return route away from the door"):return
    await click("FollowTask")
    await _visit("map",.86)
    if not verify(node("Map_post_office")!=null,"the marked post office is selectable"):return
    phase="travel"
    await click("Map_post_office")
    await wait_ready()
    await _visit("door")
    verify(host.campaign.task_hud_text==host._tr("进邮局\n上阁楼休息","Enter the\npost office"),"the slip changes at the entrance")
    if not verify(host.campaign.at("post_office_door") and node("PostOfficeEntryHint").is_visible_in_tree(),"painted door and sign match"):return
    if english:
        await click("OpenTasks")
        await _visit("door-slip")
        if not verify(node("TasksEnterOffice")!=null and node("TasksToMap")==null,"a second click offers entry, no map loop"):return
        await click("FollowTask")
    else:
        await click("PostOfficeEntryHint")
    await wait_ready()
    if not verify(host.view=="post_office_room" and host.post_office_room_index==0,"evening counter"):return
    await _visit("counter",.92)
    if not await click("ToWorkroom"):return
    await settle(.65)
    await _visit("right")
    verify(host.campaign.task_hud_text==host._tr("右上角\n点「二楼」","Top right\nSelect Upstairs"),"the slip names the visible control")
    if not verify(host.post_office_room_index==1 and node("AtticEntry").is_visible_in_tree(),"upstairs is now available"):return
    phase="upstairs"
    await click("AtticEntry")
    await wait_ready()
    if not verify(host.view=="postal_loft" and not j.can_sleep(),"cannot miss Rae's picture"):return
    await _visit("loft",1.0)
    if not await click("AtticObject_0"):return
    await _visit("print",.85)
    await click("SheetAction_0")
    await _visit("gap",1.55)
    if not await click("AtticObject_1"):return
    await _visit("read",1.25)
    phase="return"
    await click("ReturnAtticObject")
    await _visit("ready",1.96)
    if not verify(j.can_sleep() and j.state.day==4 and j.state.minute>=1200,"only the finished night permits sleep"):return
    var bed:=node("CampaignSleep")
    if not verify(bed.has_focus() and bed.get_node_or_null("BedtimeLabel")==null,"only the painted bed is selected"):return
    var point:=Vector2(692,462)
    _motion(point)
    await _visit("hover",.46)
    if not verify(root.gui_get_hovered_control()==bed,"pointer on the quilt"):return
    phase="press"
    _button(point,true)
    await settle(.18)
    phase="sleep"
    _button(point,false)
    await settle(.15)
    await wait_ready()
    await _visit("morning")
    _stop_frames()
    verify(int(j.state.day)==5 and host.view=="post_office_room" and int(host.core.state.minute)==540,"day five at the post office")
    verify(node("OpeningMossnerBubble")!=null and not is_instance_valid(host.modal),"morning belongs to the player")

func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var j=host.campaign.journey
    j.path=evidence+"qa/campaign.json"
    host.core.save_path=evidence+"qa/legacy.json"
    host.preferences.path=evidence+"qa/preferences.json"
    host.core.new_game()
    if normal_text:host.preferences.values.text_speed="normal"
    host.preferences.values.language="en" if english else "zh"
    verify(j.new_journey(),"private delivery checkpoint")
    fresh=j.state.duplicate(true)
    await _route()
    _stop_frames()
    if not errors.is_empty():await shot("failure")
    print("LAST_DELIVERY checks=%d frames=%d failures=%d "%[checks,sequence.size(),errors.size()],errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

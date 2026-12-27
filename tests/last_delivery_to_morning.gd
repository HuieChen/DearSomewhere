extends "res://tests/loft_bedtime_input.gd"
## Start before the final dispatch on day four. From the radio through to
## the next counter, every action uses the game's actual controls.
var recording := false
var night_seen := false
var curl_seen := false
var in_task_slip := true
var black_seen := false
var dim_seen := false
var room_hidden := true
var filing_audio:=AudioEffectCapture.new()
var filing_cues:Array[String]=[]
var filing_start:=0
var filing_bus:=-1
var last_paper_ms:=-10000

func _hear_filing(kind:String,file:String)->void:
    var now:=Time.get_ticks_msec()
    if kind=="paper":last_paper_ms=now
    if kind=="task_check":verify(now-last_paper_ms>260,"do not stack the pencil on the closing sound")
    print("FILING ",now-filing_start," ",kind," ",file)
    if kind in ["task_check","task_arrive"] or (filing_bus>=0 and kind=="paper"):filing_cues.append(kind)

func _listen()->void:
    filing_bus=AudioServer.get_bus_index("SolmereFoley")
    filing_audio.buffer_length=5
    AudioServer.add_bus_effect(filing_bus,filing_audio)
    host.sound.cue_played.connect(_hear_filing)
    filing_start=Time.get_ticks_msec()
    print("FILING_START ",filing_start-started)

func _heard()->void:
    host.sound.cue_played.disconnect(_hear_filing)
    var frames:=filing_audio.get_buffer(filing_audio.get_frames_available())
    AudioServer.remove_bus_effect(filing_bus,AudioServer.get_bus_effect_count(filing_bus)-1)
    verify(filing_cues==["task_check","task_arrive"],"one pencil then one paper movement")
    var pcm:=PackedByteArray()
    pcm.resize(frames.size()*2)
    var peak:=0.0
    for i in frames.size():
        var value:float=(frames[i].x+frames[i].y)*.5
        peak=maxf(absf(value),peak)
        pcm.encode_s16(2*i,roundi(clampf(value,-1,1)*32767))
    verify(peak>.001 and peak<.98,"audible effects without clipping")
    print("FILING_PEAK ",peak," rate=",AudioServer.get_mix_rate()," samples=",frames.size())
    var sound:=AudioStreamWAV.new()
    sound.format=AudioStreamWAV.FORMAT_16_BITS
    sound.mix_rate=int(AudioServer.get_mix_rate())
    sound.data=pcm
    verify(sound.save_to_wav(evidence+"filing.wav")==OK,"capture only the game's effects bus")

func _record() -> void:
    if sequence.size()>=2200:return
    var stamp:=Time.get_ticks_msec()-started
    var surface:=node("SceneTransition")
    var progress:=0.0
    if is_instance_valid(surface) and surface.bedtime and surface._falling_asleep:
        progress=surface._sleep_progress
    var light:=root.find_child("PillowLight",true,false) as Node2D
    var image:=root.get_texture().get_image()
    var on_black:=progress>=.4
    var path:=("frame-%04d"%sequence.size())+(".png" if on_black else ".jpg")
    if (image.save_png(evidence+path) if on_black else image.save_jpg(evidence+path,.94))!=OK:
        push_error("Cannot write "+path)
        return
    var slip:=node("OpenTasks")
    var curl:=node("TaskPaperCurl")
    var elapsed:=0.0
    var height:=0.0
    var ink:=0.0
    if slip!=null:
        elapsed=slip.turn_seconds
        height=slip.size.y
        ink=slip.rows[0].modulate.a
        if elapsed>0:
            in_task_slip=in_task_slip and slip.get_node("TaskCaption").position.x==37.0
        if elapsed>0 and not slip.checked:
            for line:Label in slip.rows:
                if not line.text.is_empty() and line.modulate.a>.001:
                    in_task_slip=in_task_slip and line.get_rect().end.y<=height-37.0+.01
    if curl!=null:
        curl_seen=true
        in_task_slip=in_task_slip and curl.get_parent()==slip and slip.get_global_rect().encloses(curl.get_global_rect()) and curl.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED
    in_task_slip=in_task_slip and node("HomewardNote")==null
    if on_black:
        room_hidden=room_hidden and surface.coverage==1.0 and image.get_pixel(690,374).v==0.0 and image.get_pixel(50,128).v==0.0
        if progress<.432 and image.get_pixel(800,450).v==0:dim_seen=true
        if progress>.69 and progress<.76:night_seen=true
        if progress>=.999 and image.get_pixel(800,450).v==0:black_seen=true
    sequence.append({"path":path,"ms":stamp,"phase":phase,"sleep":progress,
        "turn":elapsed,"height":height,"ink":ink,"curl":curl!=null,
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
    verify(curl_seen and in_task_slip,"all paper motion stays inside OpenTasks")
    verify(dim_seen and night_seen and black_seen and room_hidden,"black before, during and after the letters")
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
    var keep:=node("DeliveryContinue") as Button
    var paper_ui:=preload("res://scripts/ui/paper_ui.gd")
    var face:=keep.get_theme_stylebox("normal") as StyleBoxTexture
    verify(face!=null and face.texture==paper_ui.CONTROL_PAPER and (face.modulate_color*paper_ui.LABEL_FACE).is_equal_approx(Color("cee1cf")) and keep.get_theme_color("font_color")==paper_ui.ACTION_INK,"keep receipt uses original green on the plain cut")
    verify(keep.size==Vector2(213,54) and keep.has_focus(),"same receipt target and keyboard focus")
    verify(node("HomewardNote")==null,"no guidance over a signature")
    var target:=keep.get_global_rect()
    _motion(target.get_center())
    await settle(.22)
    await shot("receipt-hover")
    _button(target.get_center(),true)
    await settle(.12)
    await shot("receipt-held")
    verify(keep.get_global_rect()==target and keep.button_pressed,"holding does not move the paper target")
    phase="file"
    _listen()
    _button(target.get_center(),false)
    await settle(.25)
    await _visit("message",.51)
    var slip:=node("OpenTasks")
    if not verify(slip!=null and not slip.home_text.is_empty(),"the slip owns the evening direction"):return
    verify(slip.home_text==host.campaign._task_summary() and slip.home_route,"next route is accessible throughout")
    verify(not host.busy and not is_instance_valid(host.modal) and node("HomewardNote")==null,"no central overlay or wait")
    await _visit("filing",.69)
    _check_route(slip)
    await _visit("home",1.53)
    _heard()
    verify(node("HomewardNote")==null and not node("OpenTasks").checked and node("OpenTasks").transition==null,"the new direction remains on the slip")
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
    verify(node("HomewardNote")==null and node("TaskPaperCurl")==null and node("OpenTasks").home_text.is_empty(),"no replay at the door")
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
    verify(host.campaign.task_hud_text==host._tr("二楼\n和 Rae 的合照","Upstairs\nRae’s photo"),"the slip names the floor and the unread keepsake")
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

func _check_route(slip:Control)->void:
    verify(not slip.checked and slip.home_route and slip.shown_task==host.campaign.task_hud_text,"the live direction replaces the completed job")
    verify(slip.accessibility_description==host.campaign._task_summary(),"the full instruction is available on this same button")
    verify(node("HomewardNote")==null and node("TaskPaperCurl")==null,"no floating banner or lingering curl")
    var actual:=""
    for line:Label in slip.rows:
        if line.text.is_empty():continue
        actual+=line.text
        verify(line.modulate.a>.98 and line.get_rect().end.y<=slip.size.y and line.get_rect().end.x<slip.tick.position.x,"readable ink clear of the arrow")
    verify(actual.replace(" ","")==slip.shown_task.replace("\n","").replace(" ",""),"no truncated instruction")
    var heading:=slip.get_node("TaskCaption") as Label
    verify(heading.position.x==37.0 and heading.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER,"original centered title above the direction")

# Each shift ends in a different place. Start each fixture one
# conversation before clocking off and leave the real handovers intact.
func _earlier_night(day:int,id:String)->void:
    _day_state(day,true)
    var j=host.campaign.journey
    var entry:Dictionary=j.event(id)
    var stage:Dictionary=j.state.events[id]
    stage.step=entry.steps.size()-1
    stage.done=false
    stage.collected=true
    j.state.selected=id
    j.state.attic.erase(str(day))
    if day==1:j.state.evidence.erase("attic_key")
    j.state.minute=j.progress_minute()
    host.campaign.sync_time()
    host.core.state.location="post_office"
    await host._post_office_room(0)
    await wait_ready()
    var token:String=j.token()
    if not verify(token.begins_with(id+":") and not j.day_complete(),"last conversation on day %d"%day):return
    if not await open_current():return
    var muted:=english and day==2
    host.sound.set_muted(muted)
    filing_cues.clear()
    filing_start=Time.get_ticks_msec()
    host.sound.cue_played.connect(_hear_filing)
    for page in 24:
        if j.token()!=token:break
        if not await click("AdvanceDialogue"):return
    if not verify(j.day_complete() and node("HomewardNote")==null,"no paper on top of the last conversation"):return
    if day==2:
        if not await answer_invitation("later"):return
    else:
        if not await click("SheetAction_0"):return
    var slip:=node("OpenTasks")
    if not verify(slip!=null and slip.home_route and not slip.home_text.is_empty(),"direction on day %d"%day):return
    verify(("workroom" in slip.home_text or "工作间" in slip.home_text) if day==1 else ("post office" in slip.home_text or "邮局" in slip.home_text),"appropriate direction inside and outside")
    if day==1 and not english:
        var until:=Time.get_ticks_msec()+1600
        while slip.turn_seconds<.10 and Time.get_ticks_msec()<until:await process_frame
        verify(filing_cues==["task_check"],"interrupt after the check and before the curl sound")
        await key(KEY_T)
        verify(node("CampaignTasks")!=null and node("TaskPaperCurl")==null,"the player can act during the turn")
        await key(KEY_ESCAPE)
    await settle(2.1)
    _check_route(slip)
    await shot("day-%d-route"%day)
    if day==1 and english:
        await key(KEY_T)
        verify(node("CampaignTasks")!=null,"enter from the completed slip")
        await key(KEY_ESCAPE)
    await settle(.56)
    verify(node("HomewardNote")==null and not node("OpenTasks").checked,"the slip settles once")
    var expected:=[] if muted else (["task_check"] if day==1 and not english else ["task_check","task_arrive"])
    verify(filing_cues==expected,"no extra sound on dismissal or mute")
    host.sound.cue_played.disconnect(_hear_filing)
    host.sound.set_muted(false)
    print("DAY_END ",day," ",host.view," ",host.campaign.task_hud_text.replace("\n"," / ")," ",filing_cues)
    if day==3:
        verify(j.save_with_mark("step:anonymous:3"),"save an optional impression")
        await settle(.59)
        verify(node("TaskPaperCurl")==null and slip.home_text.is_empty(),"optional work does not send Anne home again")

func _private_paper()->void:
    host.campaign._build_loft()
    await settle(.6)
    if not await click("PersonalStationery"):return
    var words:=node("PrivateWords") as TextEdit
    var keep:=node("KeepPrivateSheet") as Button
    if not verify(words!=null and keep!=null,"Anne's paper is available"):return
    var face:=keep.get_theme_stylebox("normal") as StyleBoxTexture
    verify(face!=null and face.texture==preload("res://scripts/ui/paper_ui.gd").CONTROL_PAPER and (face.modulate_color*Color("fff4e9")).is_equal_approx(Color("cee1cf")),"personal stationery uses the same green cut")
    words.insert_text_at_caret("A".repeat(2001))
    await settle()
    verify(keep.disabled,"overlong letter remains disabled")
    words.select_all()
    await key(KEY_BACKSPACE)
    verify(words.text.is_empty() and not keep.disabled,"the paper is usable again after deleting the selection")
    await shot("private-paper")
    await click("CancelPrivateSheet")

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
    if "--other-nights" in OS.get_cmdline_user_args():
        for id:String in ["music_found","tarot_damage","maya_fracture"]:
            await _earlier_night(int(j.event(id).day),id)
            if not errors.is_empty():break
        if errors.is_empty():await _private_paper()
    else:
        await _route()
    _stop_frames()
    if not errors.is_empty():await shot("failure")
    print("LAST_DELIVERY checks=%d frames=%d failures=%d "%[checks,sequence.size(),errors.size()],errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

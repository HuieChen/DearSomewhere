extends "res://tests/five_day_playthrough.gd"
## Focused checkpoints in the production room. --frames captures successive
## viewport draws during the first put-back, bed interaction and morning.
var sequence: Array[Dictionary] = []
var phase := ""
var started := 0
var english := false
var fresh: Dictionary

func _record() -> void:
    if sequence.size()>=600:return
    var stamp:=Time.get_ticks_msec()-started
    var light:=root.find_child("PillowLight",true,false) as Node2D
    var alpha:=light.modulate.a if light!=null and light.is_visible_in_tree() else 0.0
    var image:=root.get_texture().get_image()
    var path:="frame-%04d.jpg"%sequence.size()
    if image.save_jpg(evidence+path,.96)!=OK:
        push_error("Cannot write "+path)
        return
    sequence.append({"path":path,"ms":stamp,"phase":phase,"alpha":alpha,
        "day":host.campaign.journey.state.day,"view":host.view,"busy":host.busy})

func _day_state(day:int,evening:bool)->void:
    var journey=host.campaign.journey
    journey.state=fresh.duplicate(true)
    journey.state.day=day
    journey.state.intro_seen=true
    journey.state.briefings={}
    journey.state.evidence.attic_key="阁楼钥匙"
    journey.state.evidence.notebook="外婆的笔记本"
    for n in range(1,day+1):
        journey.state.briefings[str(n)]=true
        if n<day:journey.state.attic[str(n)]=[0,1]
    for event:Dictionary in journey.catalog.events:
        if int(event.day)<day or (evening and int(event.day)==day):
            journey.state.events[event.id].done=true
            journey.state.events[event.id].step=event.steps.size()
    if evening and day<5:journey.state.attic[str(day)]=[0]
    journey.state.minute=journey.progress_minute()
    host.campaign.sync_time()

func _checkpoint(day:int,evening:bool)->void:
    _day_state(day,evening)
    host.campaign._build_loft()
    await settle(1.2)

func _motion(point:Vector2)->void:
    var move:=InputEventMouseMotion.new()
    move.position=root.get_final_transform()*point
    move.global_position=move.position
    Input.parse_input_event(move)

func _button(point:Vector2,pressed:bool)->void:
    var event:=InputEventMouseButton.new()
    event.position=root.get_final_transform()*point
    event.global_position=event.position
    event.button_index=MOUSE_BUTTON_LEFT
    event.pressed=pressed
    Input.parse_input_event(event)

func _night(day:int)->void:
    var journey=host.campaign.journey
    await _checkpoint(day,true)
    var bed:=node("CampaignSleep")
    var light:=bed.get_node("PillowLight") as Node2D
    verify(journey.state.minute>=1200 and journey.next_evening_object()==1 and not journey.can_sleep(),"evening with one observation still pending")
    verify(not light.is_visible_in_tree(),"no premature invitation")
    if day==1:
        await shot("waiting")
        await click("CampaignSleep")
        verify(node("ReadDialogue")!=null and not light.is_visible_in_tree(),"early click explains remaining work")
        await key(KEY_ESCAPE)
        await settle(.3)
        verify(node("AtticObject_1").has_focus(),"early click directs focus to the note")
    var capture:=day==1 and "--frames" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
    if capture:
        phase="waiting"
        started=Time.get_ticks_msec()
        RenderingServer.frame_post_draw.connect(_record)
        await settle(.45)
    phase="reading"
    await click("AtticObject_1")
    await settle(.8 if capture else .35)
    if not verify(node("AtticReflection")!=null and not light.is_visible_in_tree(),"reading is uninterrupted"):return
    phase="return"
    await click("ReturnAtticObject")
    await settle(1.45)
    phase="ready"
    verify(journey.can_sleep() and day==int(journey.state.day),"no automatic day change")
    verify(light.is_visible_in_tree() and light.modulate.a>.10 and light.modulate.a<.30 and bed.has_focus(),"settled pillow light and keyboard focus")
    verify(bed.accessibility_name==("Select the bed to sleep until morning." if english else "点床铺，睡到明早。"),"bed names its result")
    verify(host.campaign.task_hud_text==("Select the bed\nto sleep until\nmorning" if english else "点床铺\n睡到明早"),"task slip explains the action")
    await shot("night-%d"%day)
    if capture:await settle(.30)
    if day==4:
        await click("PillowSlip")
        verify(node("PillowSlip")==null and not host.busy and int(journey.state.day)==4,"slip above the pillow cannot cause sleep")
    if day==2:
        host.campaign.show_tasks()
        await settle(.2)
        verify(not light.is_visible_in_tree(),"task sheet suspends the invitation")
        await key(KEY_ESCAPE)
        await settle(1.2)
        verify(light.is_visible_in_tree(),"returning to the room restores the light")
    var idle:=light.modulate.a
    var point:=light.global_position
    for offset in [Vector2(-100,0),Vector2.ZERO,Vector2(100,0)]:
        verify(bed._has_point(light.position+offset),"the light stays on the active duvet")
    if day==3:
        await key(KEY_ENTER)
    else:
        phase="hover"
        _motion(point)
        await settle(.45)
        verify(root.gui_get_hovered_control()==bed and light.modulate.a>idle+.06,"the quilt acknowledges the pointer")
        phase="pressed"
        _button(point,true)
        await settle(.18)
        verify(light.modulate.a<idle,"press softens the pillow light")
        verify(day==int(journey.state.day) and not host.busy,"press alone doesn't advance the day")
        phase="fade"
        _button(point,false)
        await settle(.15)
    await wait_ready()
    phase="morning"
    await settle(.4)
    if capture:
        RenderingServer.frame_post_draw.disconnect(_record)
        var out:=FileAccess.open(evidence+"frames.json",FileAccess.WRITE)
        out.store_string(JSON.stringify(sequence))
        out.close()
        verify(sequence.back().phase=="morning","the frame strip includes arrival")
    verify(int(journey.state.day)==day+1 and int(journey.state.minute)==540 and int(host.core.state.minute)==540,"next morning at 09:00")
    verify(host.view=="post_office_room" and host.post_office_room_index==0 and node("CampaignSleep")==null,"only one crossing to the counter")
    await shot("morning-%d"%(day+1))
    print("LOFT_NIGHT ",day," -> ",journey.state.day," ",journey.state.minute," ",host.view," errors=",errors.size())

func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var journey=host.campaign.journey
    journey.path=evidence+"qa/campaign.json"
    host.core.save_path=evidence+"qa/legacy.json"
    host.preferences.path=evidence+"qa/preferences.json"
    host.core.new_game()
    host.preferences.values.language="en" if english else "zh"
    verify(journey.new_journey(),"private campaign")
    fresh=journey.state.duplicate(true)
    await _checkpoint(3,false)
    await click("CampaignSleep")
    verify(journey.state.minute<1200 and not journey.can_sleep() and node("ReadDialogue")!=null,"daytime sleep is blocked")
    verify(not node("CampaignSleep").cue.is_visible_in_tree(),"no light on daytime hover or click")
    await shot("daytime")
    await key(KEY_ESCAPE)
    await settle(.35)
    for day in range(1,5):
        await _night(day)
        if host.view!="post_office_room":break
    await _checkpoint(5,false)
    verify(node("CampaignSleep")==null and not journey.can_sleep(),"no sixth day")
    await shot("day-five")
    print("LOFT_BEDTIME checks=%d frames=%d failures=%d "%[checks,sequence.size(),errors.size()],errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

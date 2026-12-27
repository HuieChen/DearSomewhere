extends "res://tests/five_day_playthrough.gd"
## Rendered input regression. For the full campaign also pass --qa-sky-flow.
var notes: Array[int] = []
var _last := Vector2.ZERO
var _receipts := 0

func click(id: String) -> bool:
    if id == "DeliveryContinue":
        _receipts += 1
        verify(not is_instance_valid(node("FoldoutPocket")), "no souvenir in receipt")
        var j = host.campaign.journey
        verify(not j.state.has("scenic_foldouts"),"no new puzzle metadata")
        if j.token()=="offer:0":
            var en: bool = host.preferences.values.language == "en"
            var marks := {}
            var text: String = host.campaign._letter_history(en,marks)
            verify(not marks.has(-2) and marks.has(1) and text.contains("Star South" if en else "南星"),"paw signature is in the first day’s completed mail")
            print("RECEIPT_HEADING ",text.get_slice("\n",0))
        if _receipts == 1: await super.shot("receipt")
    return await super.click(id)

func shot(label: String) -> void:
    if label in ["cover", "saturday-comic", "ending"]: await super.shot(label)

func _button(point: Vector2, down: bool, index := MOUSE_BUTTON_LEFT) -> void:
    var e := InputEventMouseButton.new()
    e.position = point
    e.global_position = point
    e.button_index = index
    e.pressed = down
    e.button_mask = MOUSE_BUTTON_MASK_LEFT if down and index == MOUSE_BUTTON_LEFT else 0
    root.push_input(e, true)
    _last = point

func _move(point: Vector2, down := true) -> void:
    var e := InputEventMouseMotion.new()
    e.position = point
    e.global_position = point
    e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
    e.relative = point - _last
    root.push_input(e, true)
    _last = point

func _seek(road) -> Vector2:
    # Probe the real GUI so a button, the task slip or a roof cannot start it.
    for y in [120, 84, 51, 180, 211, 32]:
        for x in [1450, 1510, 1340, 1150, 1050, 480, 100, 260, 860]:
            var at := Vector2(x, y)
            var local: Vector2 = road.world.get_global_transform_with_canvas().affine_inverse() * at
            if not road.sky._sky_at(local): continue
            _move(at, false)
            if root.gui_get_hovered_control() == road.world: return at
    return Vector2.ZERO

func _glide(end: Vector2, count: int) -> void:
    var from := _last
    for i in range(1, count+1):
        _move(from.lerp(end, float(i)/count))
        await process_frame
    await settle(.29)

func _day(day: int, place: String) -> void:
    var j = host.campaign.journey
    j.new_journey()
    j.state.day = day
    j.state.intro_seen = true
    for item in j.catalog.events:
        if int(item.day)<day and not item.get("optional",false):
            j.state.events[item.id].done = true
            j.state.events[item.id].step = item.steps.size()
    j.state.briefings = {str(day):true}
    j.state.minute = j.progress_minute()
    j.state.location = place
    host.core.state.location = host.campaign._district(place)
    host._world(place)
    await wait_ready()
    await settle(.65)
    var road = host._street_road
    var sky = road.sky
    if not verify(sky != null and sky._mask != null, place+" sky mask"): return
    var at := _seek(road)
    var before: float = road.display_minute
    var token: String = j.token()
    var originally: int = j.state.minute
    var foot: Vector2 = host.walker.foot
    print("SKY ", day, " ", place, " start=", at, " minute=", before, " token=", token)
    if not verify(at != Vector2.ZERO, place+" exposed sky"):
        await super.shot("issue-"+place)
        return
    var direction := -1.0 if at.x > 800 else 1.0
    var high: Vector2 = road.world.get_global_transform_with_canvas().affine_inverse() * Vector2(at.x,14)
    verify(sky._sky_at(high), place+" clear sky at the upper edge")
    notes.clear()
    _button(at,true)
    _move(at+Vector2(3,2))
    _button(_last,false)
    _button(at,true)
    _move(at+Vector2(1,40))
    _move(at+Vector2(280*direction,60))
    _button(_last,false)
    _button(Vector2(800,412),true)
    _move(Vector2(695,412))
    _button(_last,false)
    await settle(.08)
    verify(not sky.active and notes.is_empty(), place+" taps, vertical drags and buildings stay silent")
    var record := AudioEffectRecord.new()
    var bus := AudioServer.get_bus_index(host.sound.SFX_BUS)
    if day == 1 and bus >= 0:
        AudioServer.add_bus_effect(bus, record)
        record.set_recording_active(true)
    _move(at,false)
    _button(at,true)
    verify(sky._held, place+" actual sky GUI press")
    var start: float = sky._clock_phase()
    var span := direction * 232.0
    var anchors := {}
    for i in 4:
        var target := posmod((floori(start) if direction < 0 else ceili(start)) + int(direction)*i,4)
        var travel := fposmod((float(target) - start)*direction,4.0) * span
        if absf(travel)<10.0:
            if day == 1: await super.shot(place+"-"+["morning","noon","sunset","night"][target])
            continue
        var goal := at+Vector2(travel,0)
        if goal.x<8 or goal.x>1592: break
        await _glide(goal, maxi(10,roundi(absf(goal.x-_last.x)/14.0)))
        verify(sky.active and absf(wrapf(sky._phase - target,-2.0,2.0)) < .035, place+" reaches "+str(target))
        anchors[target]=true
        if day == 1 or target == 2: await super.shot(place+"-"+["morning","noon","sunset","night"][target])
    print("LIGHT ", place, " paints=", anchors, " notes=", notes)
    var hud:=host.stage.get_node("AuthoredQuickbar") as Control
    verify(hud.modulate.a<.2 and hud.visible,place+" held sky clears the view without taking controls away")
    verify(anchors.size() >= 2 and notes.size() >= 3, place+" plays as you move")
    var count := notes.size()
    var last := _last
    for i in 10: _move(last + Vector2((-1 if i%2 else 1),0))
    await settle(.18)
    verify(notes.size()==count, place+" rest and jitter are silent")
    verify(road.display_minute==before and j.state.minute==originally and j.token()==token and host.walker.foot==foot, place+" wall clock, story and feet unchanged")
    _button(_last,false)
    await settle(1.85)
    verify(is_equal_approx(hud.modulate.a,1.0),place+" paper and tools return")
    verify(not sky.active and count==notes.size(),place+" silent return")
    var pair := preload("res://scripts/rebuild/street_atmosphere.gd").time_pair(before)
    verify(road._time_ids==Vector2i(int(pair.x),int(pair.y)) and is_equal_approx(road.atmosphere_material.get_shader_parameter("light_mix"),pair.z),place+" actual light restored")
    if day == 1 and bus >= 0:
        record.set_recording_active(false)
        var wav := record.get_recording()
        if wav: wav.save_to_wav(evidence+"street-notes.wav")
        AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
    host.sound.set_muted(true)
    _move(at,false)
    _button(at,true)
    await _glide(at+Vector2(180*direction,0),8)
    verify(sky.active and count==notes.size(),place+" mute keeps the light")
    if day==1:
        await key(KEY_ESCAPE)
    elif day==2:
        _button(_last,true,MOUSE_BUTTON_RIGHT)
        _button(_last,false,MOUSE_BUTTON_RIGHT)
    elif day==3:
        _move(_last,false)
    elif day==4:
        sky.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    else:
        host.campaign.show_mail_records()
        await settle(.28)
        verify(not is_instance_valid(node("FoldoutPocket")) and not sky.active,"notes replace sky interaction")
        await super.shot("records")
    _button(_last,false)
    await settle(1.8)
    verify(not sky.active and not sky._held and (day==5 or not is_instance_valid(host.modal)), place+" cancel recovers")
    if day==5: await key(KEY_ESCAPE)
    if day==1:
        _move(at,false)
        _button(at,true)
        await _glide(at+Vector2(direction*260,0),7)
        var preview: float = sky._phase
        _button(_last,false)
        await settle(.07)
        _move(at,false)
        _button(at,true)
        verify(absf(sky._phase-preview)<.04 and sky.active,"catch the light before it returns")
        _move(at+Vector2(30*direction,0))
        road.transition_time_of_day(1080.0)
        await settle(.43)
        verify(road.display_minute!=before and sky.active,"real lighting clock advances under the gesture")
        _button(_last,false)
        await settle(1.85)
        verify(is_equal_approx(road.display_minute,1080.0) and road._time_ids==Vector2i(2,3),"restore to updated clock")
        road.set_time_of_day(before)
    host.sound.set_muted(false)

func run() -> void:
    if not Array(OS.get_cmdline_user_args()).any(func(s: String):return s.begins_with("--final-save=user://qa/")):
        quit(2)
        return
    if "--qa-sky-flow" in OS.get_cmdline_user_args():
        await super.run()
        return
    var en := "--qa-language=en" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.size = Vector2i(960,540) if en else Vector2i(1440,810)
    root.content_scale_size = Vector2i(1600,900)
    root.title = "Dear Somewhere · Street light"
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.core.save_path = evidence+"qa/legacy.json"
    host.campaign.journey.path = evidence+"qa/campaign.json"
    host.preferences.path = evidence+"qa/preferences.json"
    host.preferences.set_value("language","en" if en else "zh")
    host.core.new_game()
    host.sound.set_muted(false)
    host.sound.cue_played.connect(func(kind: String, sample: String):
        if kind == "sky_note": notes.append(int(sample)))
    for day in range(1,6):
        await _day(day, ["community_center","record_store","bus_stop","chess_stall","food_truck"][day-1])
        if errors.size() or "--qa-quick" in OS.get_cmdline_user_args():break
    print("SKY_END checks=",checks," errors=",errors)
    host.queue_free()
    await process_frame
    await process_frame
    quit(int(not errors.is_empty()))

extends "res://tests/five_day_playthrough.gd"

var last_tick:=0
var on_dial:=false
func measure_open()->void:
    var now:=Time.get_ticks_usec()
    var visible:bool=is_instance_valid(host) and is_instance_valid(host.modal) and host.modal.name==&"ArthurRadioTuner"
    if visible and not on_dial and last_tick>0:print("DIAL_OPEN_US ",now-last_tick)
    last_tick=now
    on_dial=visible

func run() -> void:
    if not OS.get_user_data_dir().contains("radio"):
        quit(2)
        return
    var english := "--english" in OS.get_cmdline_user_args()
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    print("RADIO_INITIAL ",root.size," ",host.size)
    host.size=Vector2(1600,900)
    print("RADIO_SIZE ",root.size," ",host.size)
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1024,768) if english else Vector2i(1280,720)
    await process_frame
    if not verify(root.size==(Vector2i(1024,768) if english else Vector2i(1280,720)),"radio test viewport"):quit(1);return
    host.preferences.values.language="en" if english else "zh"
    var j=host.campaign.journey
    verify(j.new_journey(),"isolated delivery save opens")
    j.state.day=4
    j.state.intro_seen=true
    j.state.selected="radio"
    j.state.briefings={"4":true}
    for dependency:String in j.event("radio").get("after",[]):
        j.state.events[dependency].step=j.event(dependency).steps.size()
        j.state.events[dependency].done=true
    j.state.events.radio.step=3
    j.state.events.radio.collected=true
    host._post_office_room(0)
    await wait_ready()
    process_frame.connect(measure_open)
    if not await open_current():quit(1);return
    var board := node("ArthurRadioTuner")
    if not verify(is_instance_valid(board),"Arthur offers the object before the end of his delivery dialogue"):quit(1);return
    var bank:Dictionary=host.campaign._radio_bank
    var original_station:AudioStream=board._audio[2].stream
    var original_player_id:int=board._audio[2].get_instance_id()
    verify(bank.has("noise") and original_station==bank[2],"station uses day four's prepared audio")
    var rng:=RandomNumberGenerator.new()
    rng.seed=321
    var expected:=PackedByteArray()
    expected.resize(48000)
    var avg:=0.0
    for frame in 24000:
        avg=lerpf(avg,rng.randf_range(-1.,1.),.21)
        expected.encode_s16(frame*2,roundi(avg*15000))
    verify(board._noise.stream.data==expected,"static is unchanged across preparation boundaries")
    var cabinet := node("RadioScale")
    var body := node("RadioCabinet") as TextureRect
    if not verify(body!=null and body.texture is AtlasTexture,"the painted radio is mounted"):quit(1);return
    var art:Image=body.texture.get_image()
    var factor:Vector2=body.size/body.texture.get_size()
    verify(is_equal_approx(factor.x,factor.y),"the radio face is not stretched")
    verify(cabinet.get_rect().has_point(board.SCALE.position) and cabinet.get_rect().has_point(board.SCALE.end),"both scale endpoints are reachable")
    verify(node("TuneRadioDial").get_rect().get_center().distance_to(board.KNOB)<.1,"the rotary input is centered on the marker")
    for point:Vector2 in [board.SCALE.position,board.SCALE.end,board.KNOB,board.KNOB+Vector2.RIGHT*60,board.KNOB+Vector2.UP*60]:
        var at:=Vector2i((point-body.position)/factor)
        var pigment:=art.get_pixelv(at)
        verify(pigment.a>.97 and pigment.r>.78 and pigment.r>pigment.g and pigment.g>pigment.b and pigment.s<.31,"the moving indicator stays on the pale parchment at "+str(at))
    var enamel:=art.get_pixel(766,615)
    verify(enamel.a>.97 and enamel.g>enamel.r and enamel.g>enamel.b and enamel.s<.22,"the cabinet uses muted sage")
    var foot:=art.get_pixel(576,750)
    verify(foot.a>.97 and foot.r>foot.g and foot.g>foot.b and foot.r<.72,"the walnut trim stays darker than the dial")
    verify(art.get_pixel(520,115).a<.02,"the opening inside the handle shows the table")
    var scale:Rect2 = board.get_global_transform()*board.SCALE
    var knob:Vector2=board.get_global_transform()*board.KNOB
    var replay:=node("ReplayArthurTune") as Button
    verify(replay!=null and not replay.accessibility_name.is_empty(),"reference can be read or replayed on the paper")
    verify(board._audio.size()==5 and board._sample.stream!=null,"five tunable stations and a separate reference")
    var before:float=board.frequency
    await click("ReplayArthurTune")
    verify(board._sample.playing and board.frequency==before,"replay neither moves the needle nor records a station")
    var sample:AudioStreamWAV=board._sample.stream
    var guitar:AudioStreamWAV=board._audio[2].stream
    var from:=roundi(board.SAMPLE_AT*guitar.mix_rate)*2
    verify(sample.data==guitar.data.slice(from,from+sample.data.size()),"the paper plays the real opening of a complete four-second bar")
    await shot("reference-playing")
    for station in [3,4]:
        await click_at(scale.position+scale.size*Vector2(board.STATIONS[station],.5))
        await settle(.48)
        # This is a dial with its own audio, not a story recording. The
        # dialogue can start with no recording owner on a fresh day four.
        verify(host.sound._music_gain>0.0 and host.sound._music_gain<.035,
            "tuner lowers the room guitar without needing a live recording")
        verify(not board._sample.playing and board._receiving and board._station==station,"tuning cuts off the example and brings in another guitarist")
        var other:AudioStreamWAV=board._audio[station].stream
        verify(other!=null and board._audio[station].playing and other.data!=sample.data,"alternate guitar can actually be heard")
        var stride:=roundi(board.STEP*guitar.mix_rate)*2
        for i in 6:
            var offset:int=board.PHRASES[station-2][i]*stride
            verify(other.data.slice(i*stride+600,i*stride+1700)==sample.data.slice(offset+600,offset+1700),"printed contour matches pluck "+str(i))
        verify(board._status.text.is_empty() and not board._status.accessibility_name.is_empty(),"muted players get a second readable phrase")
        await shot("guitar-"+str(station))
        await click("ConfirmRadioStation")
        verify(j.token()=="radio:3" and not j.work("radio").get("radio_tuned",false) and not board._status.text.is_empty(),"similar songs cannot turn into a false delivery")
    # A drag coalesced to down and up still ends where the user let go.
    var down:=InputEventMouseButton.new()
    down.position=root.get_final_transform()*(scale.position+scale.size*Vector2(.73,.5))
    down.button_index=MOUSE_BUTTON_LEFT
    down.pressed=true
    Input.parse_input_event(down)
    await process_frame
    var up:=down.duplicate() as InputEventMouseButton
    up.pressed=false
    up.position=root.get_final_transform()*(scale.position+scale.size*Vector2(.08,.5))
    Input.parse_input_event(up)
    await settle(.13)
    verify(absf(board.frequency-.08)<.01 and board._held==-1,"fast release leaves the needle at the last scale position")
    before=board.frequency
    await slide_on_desk(knob+Vector2(0,-35),knob+Vector2(35,0))
    verify(board.frequency>before+.17,"a circular drag moves the same printed needle")
    await click_at(scale.position+scale.size*Vector2(.48,.5))
    await settle(.78)
    verify(board._receiving and board._station==1 and board._audio[1].stream!=null,"the bell can be tuned and heard as a separate station")
    await click("ConfirmRadioStation")
    verify(j.token()=="radio:3" and not j.work("radio").get("radio_tuned",false),"choosing the time bell does not finish the radio")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(not is_instance_valid(node("ArthurRadioTuner")),"put the radio down without advancing the day")
    if not await open_current():quit(1);return
    board=node("ArthurRadioTuner")
    if not verify(is_instance_valid(board) and absf(board.frequency-.48)<.02,"the original station is still dialed in on return"):quit(1);return
    verify(board._audio[2].stream==original_station and board._audio[2].get_instance_id()!=original_player_id,"same recording and fresh playback on the second visit")
    node("TuneRadioDial").grab_focus()
    await key(KEY_RIGHT)
    verify(board.frequency>.49,"keyboard uses the same dial position as the mouse")
    await click_at(scale.position+scale.size*Vector2(.73,.5))
    await settle(.81)
    verify(board._receiving and board._station==2 and board._audio[2].playing,"the same afternoon tune used at the chess table is playing on the radio")
    var directions:=node("RadioDirections") as Label
    var hand:=directions.get_theme_font("font")
    for row:String in directions.text.split("\n"):
        verify(hand.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,directions.get_theme_font_size("font_size")).x<=directions.size.x,"each line stays on the tuning note")
    verify(directions.get_line_count()*directions.get_line_height()<=directions.size.y,"both lines fit the tuning note")
    verify(board._status.accessibility_name==("low, middle, high, low, middle, high" if english else "低, 中, 高, 低, 中, 高"),"correct arpeggios can be identified with no sound")
    await shot("arthur-radio-verified")
    await click("ConfirmRadioStation")
    verify(j.work("radio").get("radio_tuned",false) and is_instance_valid(node("AdvanceDialogue")),"a verified tune is saved before Arthur’s original conversation continues")
    for i in 45:
        if j.token()!="radio:3":break
        await key(KEY_SPACE)
    verify(j.state.events.radio.done,"the tuned radio remains part of the normal delivery")
    verify(j.state.events.radio.choices["3"].get("radio_tuned",false),"the tuned broadcast survives the completed conversation")
    var notes:Array=host.campaign._observed_facts("radio",english)
    verify(notes.any(func(line:String):return "radio is set" in line or "收音机调好了" in line),"the local tune is in Anne’s field notes after delivery")
    process_frame.disconnect(measure_open)
    print("RADIO_INPUT checks=",checks," failures=",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

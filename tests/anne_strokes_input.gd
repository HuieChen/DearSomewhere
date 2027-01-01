extends "res://tests/five_day_playthrough.gd"
## Exercise both actual compositions without sending any system input.
const Film = preload("res://scripts/ui/opening_cinematic.gd")
const Reel = preload("res://scripts/campaign/ending_reel.gd")

func run()->void:
    var args:=OS.get_cmdline_user_args()
    for arg in args:
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    var english:="--english" in args
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/ink46/legacy.json"
    host.campaign.journey.path="user://qa/ink46/campaign.json"
    host.preferences.path="user://qa/ink46/preferences.json"
    host.preferences.values.language="en" if english else "zh"
    await settle(.48)
    var bus:=AudioServer.get_bus_index(&"SolmereFoley")
    verify(bus>0,"the existing adjustable effects bus is present")
    var monitor:=AudioEffectCapture.new()
    monitor.buffer_length=9.0
    var effect:=AudioServer.get_bus_effect_count(bus)
    AudioServer.add_bus_effect(bus,monitor)
    var film:=Film.new()
    film.locale="en" if english else "zh"
    host.add_child(film)
    film.size=Vector2(1600,900)
    film.modulate.a=1
    film._backdrop.show()
    film.z_index=220
    film.text_speed="normal"
    film._closing_title=true
    film._writing_anne=true
    film._write_anne()
    await key(KEY_ENTER)
    verify(not film._finish_line,"the incoming sheet does not inherit Enter from the film")
    var deadline:=Time.get_ticks_msec()+6000
    while not film._pen_ready and Time.get_ticks_msec()<deadline:await process_frame
    var ink=film._scripted_ink
    if not verify(film._pen_ready and ink.visible and ink.brushes.size()>1 and node("AnneQuill")==null,"ink on the actual page without a pen"):
        await retire_fixture()
        quit(1)
        return
    monitor.clear_buffer()
    var started:=Time.get_ticks_msec()
    var target:=0
    var marks:=[.25,.72,1.6,4.5,12.2,31.3] if not english else [.5,1.5,4.2,9.2,19.2,37.4]
    var peak:=-200.0
    while target<marks.size() and Time.get_ticks_msec()-started<7800:
        await process_frame
        peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(bus,0))
        if ink.cursor>=marks[target]:
            print("STROKE ",target," ",ink.cursor," ",ink.contacts)
            await shot("manuscript-"+str(target))
            target+=1
    verify(target==marks.size(),"opening strokes advance without a tap")
    verify(ink.contacts>=5 and ink.players[0].bus==&"SolmereFoley","audible contact on the effects bus")
    verify(peak > -72,"recorded pencil reaches the mixer")
    check_sound(monitor,"letter")
    await key(KEY_SPACE)
    var stop:float=ink.cursor
    var sounds:int=ink.contacts
    await settle(.4)
    verify(film._pen_paused and ink.cursor==stop and sounds==ink.contacts and not ink.players[0].playing and not ink.players[1].playing,"stopping mid stroke holds both the image and the sound")
    await check_pen_release(film,ink)
    await key(KEY_SPACE)
    await settle(.43)
    verify(ink.cursor>stop and ink.contacts>sounds,"motion and sound resume together")
    if english:await key(KEY_ENTER)
    else:await click_at(Vector2(603,410))
    await settle(.25)
    var label:Label=film._anne_ink
    verify(ink.cursor==label.text.length() and label.visible_characters==label.text.length(),"instant reveal leaves a complete manuscript")
    verify(not ink.players[0].playing and not ink.players[1].playing,"last contact has stopped")
    verify(label.get_visible_line_count()==label.get_line_count() and label.text.count("Solmere")==1,"all lines and Solmere")
    print("PAGE ",label.text.length()," lines ",label.get_line_count()," peak ",peak," contacts ",ink.contacts)
    await shot("letter")
    film._request_skip()
    await settle(.15)
    film.queue_free()
    await process_frame
    var reel:=Reel.new()
    host.add_child(reel)
    reel.size=Vector2(1600,900)
    reel.z_index=220
    reel.game=host
    reel.flight=Reel.Flight.new()
    reel.add_child(reel.flight)
    reel.flight.hide()
    reel.cards=Reel.Closing.layer(reel,"CaptionLayer")
    reel._titles()
    reel.fade.hide()
    reel.cover.scale=Vector2.ONE*1.105
    reel.cover.position=Vector2(-53,-33)
    reel.cover.modulate.a=1
    var signature=reel.salutation
    monitor.clear_buffer()
    var seconds:=0.0
    var times:=[1.13,1.35,1.67,1.92,2.27,2.58,2.90,3.15]
    target=0
    peak=-200
    while seconds<3.3:
        await process_frame
        seconds+=minf(reel.get_process_delta_time(),.033)
        var last:float=signature.cursor
        signature.write_name(seconds)
        verify(signature.cursor>=last,"wet ink does not retreat")
        if seconds>1:peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(bus,0))
        if target<times.size() and seconds>=times[target]:
            print("SALUTATION ",target," ",signature.cursor," ",signature.contacts)
            await shot("sign-"+str(target))
            target+=1
    verify(signature.accessibility_name=="Dear Somewhere," and signature.cursor==1 and signature.contacts>=9,"body and comma fully written")
    verify(peak > -72 and signature.players[0].bus==&"SolmereFoley","signature pencil reaches the mixer")
    verify(not signature.players[0].playing and not signature.players[1].playing,"silence on the held final frame")
    check_sound(monitor,"signature")
    AudioServer.remove_bus_effect(bus,effect)
    print("SIGNED ",signature.contacts," peak ",peak," checks ",checks," ",errors)
    reel.queue_free()
    await settle(.25)
    await retire_fixture()
    quit(0 if errors.is_empty() else 1)

func pen_button(point:Vector2,pressed:bool,cancelled:=false)->void:
    var button:=InputEventMouseButton.new()
    button.button_index=MOUSE_BUTTON_LEFT
    button.pressed=pressed
    button.canceled=cancelled
    button.position=root.get_final_transform()*point
    button.global_position=button.position
    Input.parse_input_event(button)
    Input.flush_buffered_events()

func check_pen_release(film:Film,ink:Control)->void:
    var start:=Vector2(505,370)
    var end:=start+Vector2(96,10)
    for interruption in ["same-frame drag","missing release","cancel","application","window","pause key"]:
        pen_button(start,true)
        verify(film._pen_down and not film._pen_paused,"take up writing before "+interruption)
        if interruption!="same-frame drag":await settle(.09)
        match interruption:
            "same-frame drag":
                pen_button(end,false)
            "missing release":
                var hover:=InputEventMouseMotion.new()
                hover.position=root.get_final_transform()*end
                hover.global_position=hover.position
                hover.relative=end-start
                Input.parse_input_event(hover)
                Input.flush_buffered_events()
            "cancel":
                pen_button(start,false,true)
            "application":
                film.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
            "window":
                film.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
            "pause key":
                await key(KEY_SPACE)
        verify(not film._pen_down and film._pen_paused and not film._finish_line,"no accidental reveal or stuck pen after "+interruption)
        var held:float=ink.cursor
        var heard:int=ink.contacts
        if interruption not in ["cancel","same-frame drag"]:pen_button(start,false)
        await settle(.12)
        verify(film._pen_ready and not film._finish_line and ink.cursor==held and heard==ink.contacts and not ink.players[0].playing and not ink.players[1].playing,"release stays quiet after "+interruption)

func check_sound(monitor:AudioEffectCapture,which:String)->void:
    var audio:=monitor.get_buffer(monitor.get_frames_available())
    var left:=0.0
    var right:=0.0
    for sample in audio:
        left=maxf(left,absf(sample.x))
        right=maxf(right,absf(sample.y))
    print("PENCIL ",which," ",audio.size()," samples L=",left," R=",right)
    verify(minf(left,right)>.002 and maxf(left,right)<1.0,"stereo writing level "+which)
    verify(monitor.get_discarded_frames()==0,"no missing audio samples")
    if "--qa-ink-audio" in OS.get_cmdline_user_args():
        var f:=FileAccess.open(evidence+which+".f32",FileAccess.WRITE)
        f.store_32(int(AudioServer.get_mix_rate()))
        f.store_buffer(audio.to_byte_array())

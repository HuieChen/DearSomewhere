extends SceneTree
var host:Control
var output:="D:/CodexDeliveries/QA-FrameRoot-1212/native-final"
var events:Array=[]
var monitor:Node
var english:=false
var start_place:="post_office"
func _initialize()->void:
    for argument:String in OS.get_cmdline_user_args():
        if argument.begins_with("--qa-out="):output=argument.trim_prefix("--qa-out=")
        if argument=="--english":english=true
        if argument=="--start=residential":start_place="residential"
    begin.call_deferred()
func begin()->void:
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1120,630)
    root.content_scale_size=Vector2i(1600,900)
    root.position=Vector2i(30,40)
    root.unfocusable=false
    root.always_on_top=false
    Engine.max_fps=60
    DirAccess.make_dir_recursive_absolute(output)
    host=load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes=false
    root.add_child(host);host.size=Vector2(1600,900)
    current_scene=host
    await create_timer(.5).timeout
    host.core.new_game()
    host.preferences.values.language="en" if english else "zh"
    host.campaign.journey.new_journey()
    host.campaign.journey.state.intro_seen=true
    host.campaign.journey.state.briefings={"1":true}
    # Isolated midday setup permits both the street and normal walk-in kitchen.
    # The separate story replay starts from the unmodified New Game screen.
    host.campaign.journey.state.minute=780
    host.core.state.minute=780
    host.campaign.journey.state.location=start_place
    host.core.state.location=start_place
    await load("res://scripts/rebuild/final_walker.gd").prepare_street(self)
    await load("res://scripts/rebuild/street_texture_cache.gd").prepare_arrival(self,"postal")
    host._world(start_place)
    root.title="Dear Somewhere - Native response check"
    root.always_on_top=false
    monitor=InputMonitor.new()
    monitor.host=host
    monitor.output=output
    var capture:=AudioEffectRecord.new()
    AudioServer.add_bus_effect(0,capture)
    capture.set_recording_active(true)
    monitor.capture=capture
    monitor.recording_started=Time.get_ticks_usec()
    root.add_child(monitor)
    host.sound.cue_played.connect(func(kind:String,sample:String):monitor.entries.append({"kind":"cue","cue":kind,"sample":sample,"time_us":Time.get_ticks_usec()}))
    FileAccess.open(output+"/scope.json",FileAccess.WRITE).store_string(JSON.stringify({"setup":"Isolated day-one midday street; native input check, not a new-save story replay","start_place":start_place,"language":"en" if english else "zh","window_size":str(root.size),"render_size":str(root.get_texture().get_size()),"audio_driver":AudioServer.get_driver_name()},"  "))
    FileAccess.open(output+"/ready.txt",FileAccess.WRITE).store_string(Time.get_datetime_string_from_system(true))
class InputMonitor extends Node:
    var host:Control
    var output:String
    var entries:Array=[]
    var keys:Dictionary={}
    var pending:=0
    var origin:=Vector2.ZERO
    var first_motion:=false
    var last_dump:=0
    var pending_instance:=0
    var pending_view:=""
    var capture:AudioEffectRecord
    var recording_started:=0
    var stopping:=false
    var capturing:=false
    func _notification(what:int)->void:
        if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
            entries.append({"kind":"window_focus","focused":what==NOTIFICATION_WM_WINDOW_FOCUS_IN,"time_us":Time.get_ticks_usec(),"foot":str(host.walker.foot) if is_instance_valid(host) and is_instance_valid(host.walker) else "none","walking":host.walker.walking if is_instance_valid(host) and is_instance_valid(host.walker) else false})
    func arm(now:int)->void:
        if not is_instance_valid(host.walker):return
        pending=now;origin=host.walker.foot;first_motion=false
        pending_instance=host.walker.get_instance_id();pending_view=host.view
    func _input(event:InputEvent)->void:
        var now:=Time.get_ticks_usec()
        if event is InputEventKey and not event.echo:
            var code:Key=event.physical_keycode if event.physical_keycode in [KEY_A,KEY_D,KEY_W,KEY_S] else event.keycode
            if event.pressed:
                keys[code]=now
                if code in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
                    arm(now)
            entries.append({"kind":"key","code":OS.get_keycode_string(code),"logical":OS.get_keycode_string(event.keycode),"physical":OS.get_keycode_string(event.physical_keycode),"unicode":event.unicode,"down":event.pressed,"time_us":now,"held_ms":(now-int(keys.get(code,now)))/1000.0,"view":host.view})
        elif event is InputEventMouseButton and event.pressed:
            arm(now)
            entries.append({"kind":"pointer","time_us":now,"position":str(event.position),"view":host.view})
    func _process(_delta:float)->void:
        var now:=Time.get_ticks_usec()
        if pending>0 and (not is_instance_valid(host.walker) or pending_instance!=host.walker.get_instance_id() or pending_view!=host.view):pending=0
        if pending>0 and not first_motion and is_instance_valid(host.walker) and host.walker.foot.distance_to(origin)>.01:
            entries.append({"kind":"motion","event_to_motion_ms":(now-pending)/1000.0,"foot":str(host.walker.foot),"time_us":now})
            first_motion=true
        if now-last_dump>1000000:
            last_dump=now
            FileAccess.open(output+"/input.json",FileAccess.WRITE).store_string(JSON.stringify({"events":entries,"recording_started_us":recording_started,"audio_driver":AudioServer.get_driver_name(),"view":host.view,"foot":str(host.walker.foot) if is_instance_valid(host.walker) else "none","focus":get_window().has_focus()},"  "))
        if not stopping and FileAccess.file_exists(output+"/stop.txt"):
            stopping=true;finish.call_deferred()
        elif not capturing and FileAccess.file_exists(output+"/capture.txt"):
            capturing=true;capture_frame.call_deferred()
    func capture_frame()->void:
        var label:=FileAccess.get_file_as_string(output+"/capture.txt").strip_edges().validate_filename().left(64)
        await RenderingServer.frame_post_draw
        get_tree().root.get_texture().get_image().save_png(output+"/"+label+".png")
        DirAccess.remove_absolute(output+"/capture.txt")
        capturing=false
    func finish()->void:
        FileAccess.open(output+"/input.json",FileAccess.WRITE).store_string(JSON.stringify({"events":entries,"recording_started_us":recording_started,"recording_ended_us":Time.get_ticks_usec(),"audio_driver":AudioServer.get_driver_name(),"view":host.view,"foot":str(host.walker.foot) if is_instance_valid(host.walker) else "none","focus":get_window().has_focus()},"  "))
        capture.set_recording_active(false)
        var recorded:=capture.get_recording()
        recorded.save_to_wav(output+"/native-mix.wav")
        for index in range(AudioServer.get_bus_effect_count(0)-1,-1,-1):
            if AudioServer.get_bus_effect(0,index)==capture:AudioServer.remove_bus_effect(0,index)
        host.sound.shutdown()
        var deadline:=Time.get_ticks_msec()+1500
        while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await get_tree().process_frame
        host.queue_free()
        await get_tree().process_frame
        get_tree().quit()


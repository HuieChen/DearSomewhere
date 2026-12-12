extends "res://tests/five_day_playthrough.gd"
var english:=false
func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.title="Dear Somewhere telescope town QA"
    root.unfocusable=not "--native" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720);root.position=Vector2i(-14000,-14000)
    if not root.unfocusable:root.position=Vector2i(60,60)
    root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var prefix:="user://qa/telescope-town/%s/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"legacy.json";host.campaign.journey.path=prefix+"campaign.json";host.preferences.path=prefix+"prefs.json"
    host.preferences.values.language="en" if english else "zh";host.preferences.values.text_speed="instant"
    host.core.new_game();host.campaign.journey.new_journey()
    var journey=host.campaign.journey
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--day="):journey.state.day=clampi(int(argument.trim_prefix("--day=")),1,5)
    journey.state.intro_seen=true;journey.state.events.grandmother.collected=true;journey.state.events.grandmother.done=true;journey.state.events.grandmother.step=4
    journey.state.location="lookout";journey.save();host.core.state.location="lookout"
    host._world("lookout");await settle(.5)
    verify(node("LookoutTelescope")!=null,"authored lookout has a telescope entry")
    if "--native" in OS.get_cmdline_user_args():return
    var before:Dictionary=journey.state.events.duplicate(true)
    var day:int=journey.state.day
    await shot("lookout-entry")
    var departure:Vector2=host.walker.foot
    await click("TelescopeLens");await settle(4)
    verify(node("TelescopeObservation")!=null,"click actual telescope walks over and opens view")
    if node("TelescopeObservation")==null:finish();return
    var here:Vector2=host.walker.foot
    verify(here.distance_to(departure)>1 and host.walker._walk_keys.size()==12,"Anne crosses the lookout using her supplied walk on day %d"%journey.state.day)
    var facing:float=host.walker._facing
    var object:Control=host._observation
    verify(host.view=="observatory" and not is_instance_valid(host.modal),"full-screen scene leaves global tools usable")
    verify(not node("OpenTasks").visible,"tasks absent from observation")
    for id in ["OpenBag","OpenMap","OpenCamera","OpenRecorder","OpenSettings"]:
        verify(node(id).is_visible_in_tree(),"global tool available "+id)
    var lens:float=object.distance
    var travel_event:=InputEventKey.new()
    travel_event.keycode=KEY_W;travel_event.pressed=true
    root.push_input(travel_event);await settle(.5)
    travel_event=travel_event.duplicate();travel_event.pressed=false;root.push_input(travel_event);await settle(1.0)
    verify(object.station>1.0 and object.distance==lens,"day %d uses the physical route from the actual lookout"%day)
    var held_station:float=object.station
    await click("TrackSky")
    verify(object.fixed_mount and not object.gliding,"day %d anchors the mount"%day)
    travel_event=travel_event.duplicate();travel_event.pressed=true;root.push_input(travel_event);await settle(.3)
    travel_event=travel_event.duplicate();travel_event.pressed=false;root.push_input(travel_event)
    verify(object.station==held_station,"day %d ignores travel while observing"%day)
    if day>1:
        var station:float=object.station
        await key(KEY_ESCAPE);await settle(.4)
        verify(host.view=="world" and journey.state.day==day,"day %d returns to the lookout"%day)
        await key(KEY_E);await settle(.6)
        verify(host._observation!=null and is_equal_approx(host._observation.station,station),"day %d restores the same station"%day)
        verify(host._observation.fixed_mount,"day %d keeps the mount set on return"%day)
        await click("TrackSky")
        verify(not host._observation.fixed_mount,"day %d returns to travel"%day)
        await key(KEY_ESCAPE);await settle(.5);finish();return
    await click("TrackSky")
    verify(not object.fixed_mount,"day one releases the mount")
    await click("HideObservationUI");await settle(4)
    verify(object.ui_hidden and not object.restore_hint.visible,"hint fades to unobstructed sky")
    verify(not node("AuthoredQuickbar").visible and not object.chrome.visible,"all global and local UI hidden")
    for forbidden in [KEY_C,KEY_R,KEY_B,KEY_M,KEY_T]:
        await key(forbidden)
        verify(not is_instance_valid(host.modal),"hidden tool shortcut cannot expose UI "+str(forbidden))
    var hidden_angle:float=object.yaw
    await drag_sky(Vector2(700,420),Vector2(900,470))
    verify(absf(angle_difference(hidden_angle,object.yaw))>.2,"hidden view still follows mouse")
    var restore:=InputEventKey.new();restore.keycode=KEY_E;restore.physical_keycode=KEY_PAUSE;restore.pressed=true
    Input.parse_input_event(restore);await settle(.3)
    restore=InputEventKey.new();restore.keycode=KEY_E;restore.physical_keycode=KEY_PAUSE;restore.pressed=false;Input.parse_input_event(restore)
    verify(not object.ui_hidden and node("AuthoredQuickbar").visible and object.chrome.visible,"native E restores all tools")
    verify(not node("OpenTasks").visible,"restore keeps task UI absent")
    await click("ExplainNebula");await settle(.2)
    verify(is_instance_valid(object.explanation),"optional note opens only on request")
    await native_escape();verify(not is_instance_valid(object.explanation) and host._observation==object,"Escape dismisses only note")
    await drag_sky(Vector2(700,420),Vector2(1080,470))
    var angle:float=object.yaw
    verify(absf(angle)>.4,"real mouse drag rotates 3D view")
    await key(KEY_T);verify(not is_instance_valid(host.modal),"task shortcut stays inactive")
    await key(KEY_B);verify(is_instance_valid(host.modal),"B opens normal bag")
    await key(KEY_ESCAPE);await settle(.4)
    verify(host._observation==object and is_equal_approx(object.yaw,angle),"bag returns to exact orbit")
    await key(KEY_M);verify(is_instance_valid(host.modal),"M opens normal map")
    await key(KEY_ESCAPE);await settle(.4)
    verify(host._observation==object and is_equal_approx(object.yaw,angle),"map cancellation keeps orbit")
    await key(KEY_R);verify(node("FieldRecorder")!=null,"recorder uses existing global tool")
    verify("观景台" in node("RecordingLocation").text or "Lookout" in node("RecordingLocation").text,"recording retains lookout location")
    await click("RecordToggle");await settle(1.0);await click("RecordToggle");await settle(.4)
    var recorder=node("FieldRecorder")
    verify(not recorder.last_path.is_empty() and FileAccess.file_exists(recorder.last_path),"recorder saves a real ambient clip from the telescope")
    verify(not host.walker.manual_enabled,"recording cannot move hidden courier")
    await native_escape()
    verify(not is_instance_valid(host.modal) and host._observation==object,"native logical Escape closes recorder despite mismatched physical key")
    await key(KEY_C);await settle(.4)
    verify(node("FieldCamera")!=null,"C opens normal camera over nebula")
    verify(not object.mount_action.is_visible_in_tree() and not object.object_title.is_visible_in_tree(),"finder is clear of telescope controls")
    verify(node("ZoomIn")==null and node("ZoomOut")==null,"observatory camera has no zoom steppers")
    await click("CameraShutter")
    await host.modal.wait_for_pending_save()
    await settle(1.5)
    var paths:Array=preload("res://scripts/ui/field_camera.gd").photo_paths(host._photo_directory())
    verify(paths.size()==1,"one shutter creates one real saved photo")
    if not paths.is_empty():
        var pixels:=Image.load_from_file(paths[0])
        verify(pixels.get_size()==Vector2i(3840,2160),"saved landscape photograph is native 4K")
        print("SAVED_PHOTO ",paths[0])
        var meta:Dictionary=preload("res://scripts/ui/field_camera.gd").photo_metadata(paths[0])
        verify(meta.get("telescope",false) and meta.get("sources",[]).size()==100 and not str(meta.get("credit","")).is_empty(),"saved photo retains sources and reconstruction attribution")
    await native_escape()
    if is_instance_valid(host.modal):await native_escape()
    verify(not is_instance_valid(host.modal) and host._observation==object,"camera closes to original telescope")
    verify(not host.walker.manual_enabled,"courier stays still behind tools")
    verify(object.mount_action.is_visible_in_tree() and object.object_title.is_visible_in_tree(),"camera returns to the same controls")
    await click("FindStarChart");await click("ChooseNebula_casa");await settle(.4)
    verify(object.selected==4,"find chart switches nebula")
    await shot("full-screen-observation")
    await key(KEY_ESCAPE);await settle(.4)
    verify(host.view=="world" and not is_instance_valid(host._observation),"Esc restores original street")
    verify(host.walker.foot.distance_to(here)<1 and host.walker._facing==facing,"street position and facing unchanged")
    verify(journey.state.events==before and journey.state.day==day,"observation neither awards mail nor changes day")
    verify(journey.load_journey(),"cold reload succeeds")
    await key(KEY_E);await settle(.4)
    verify(host._observation.selected==4,"selected nebula survives reload")
    await key(KEY_ESCAPE);await settle(.4)
    var hotspot:=node("LookoutTelescope")
    var walker=host.walker
    walker.foot.x=hotspot.FOOT.x-315.0
    await settle(.5)
    var start:Vector2=walker.foot
    var hover:=InputEventMouseMotion.new()
    hover.position=root.get_final_transform()*hotspot.hit.get_global_rect().get_center()
    hover.global_position=hover.position
    root.push_input(hover,true)
    await process_frame
    await process_frame
    verify(not hotspot.near() and hotspot.hint.is_visible_in_tree(),"E prompt is available while still away from the lens")
    await key(KEY_E)
    verify(host.view=="observatory" and walker.foot.distance_to(start)<1.0,"one E opens directly from the visible prompt")
    await key(KEY_ESCAPE);await settle(.4)
    verify(host.view=="world" and host.walker.foot.distance_to(start)<1.0,"direct entry returns to the same street spot")
    finish()
func native_escape()->void:
    # Observed Windows input: the logical Escape is correct while the
    # physical scan code maps to Pause. Keep the actual pair in this regression.
    var event:=InputEventKey.new()
    event.keycode=KEY_ESCAPE;event.physical_keycode=KEY_PAUSE;event.pressed=true
    Input.parse_input_event(event);await process_frame
    event=InputEventKey.new()
    event.keycode=KEY_ESCAPE;event.physical_keycode=KEY_PAUSE;event.pressed=false
    Input.parse_input_event(event);await settle(.5)
func drag_sky(start:Vector2,end:Vector2)->void:
    var previous:=root.get_final_transform()*start
    var down:=InputEventMouseButton.new();down.position=previous;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;Input.parse_input_event(down)
    await process_frame
    for i in range(1,13):
        var point:Vector2=root.get_final_transform()*start.lerp(end,i/12.0)
        var move:=InputEventMouseMotion.new();move.position=point;move.relative=point-previous;move.button_mask=MOUSE_BUTTON_MASK_LEFT;Input.parse_input_event(move)
        previous=point;await process_frame
    var up:=InputEventMouseButton.new();up.position=previous;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false;Input.parse_input_event(up)
    await settle(.4)
func finish()->void:
    DirAccess.make_dir_recursive_absolute(evidence)
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors},"\t"))
    print("TELESCOPE_TOWN ",checks," ",JSON.stringify(errors))
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

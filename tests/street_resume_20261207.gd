extends "res://tests/five_day_playthrough.gd"
## Continue must restore the walk, not perform a fresh map arrival.
const Arrival=preload("res://scripts/rebuild/street_arrival.gd")
var samples:Array=[]

func run()->void:
    create_timer(240).timeout.connect(func():printerr("STREET RESUME TIMEOUT");quit(2))
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var channel:="user://qa/street-resume-%d/"%Time.get_ticks_usec()
    host.core.save_path=channel+"exploration.json";host.preferences.path=channel+"prefs.json"
    var journey=host.campaign.journey;journey.path=channel+"campaign.json"
    host.core.new_game();verify(journey.new_journey(),"isolated journey")
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant";journey.state.intro_seen=true
    for route:Array in [["community_center","market"],["post_office","bookstore"],["tarot_shop","statue"],["residential","bus_stop"]]:
        host.core.state.location=route[0];host._world(route[1]);await settle(.7)
        var initial:Vector2=host.walker.foot
        await click_at(host._street_road.world.global_position+initial+Vector2(-240,0))
        await settle(2.0)
        var before:Vector2=host.walker.foot
        var facing:float=host.walker._facing
        var family:String=host._street_road.family
        verify(before.distance_to(initial)>100,route[1]+": floor input walks away from landmark")
        var token:String=journey.token()
        var events:Dictionary=journey.state.events.duplicate(true)
        var minute:int=host.core.state.minute
        await shot(route[1]+"-before")
        await return_to_title()
        await resume_from_cover();await wait_ready()
        var after:Vector2=host.walker.foot if is_instance_valid(host.walker) else Vector2.ZERO
        verify(host.view=="world" and host._street_road.family==family,route[1]+": same street")
        verify(before.distance_to(after)<1,route[1]+": same standing position")
        verify(host.walker._facing==facing,route[1]+": same facing")
        verify(host.walker.target==after and not host.walker.walking,route[1]+": no abandoned walking command resumes")
        verify(journey.token()==token and journey.state.events==events,route[1]+": letter ownership and work unchanged")
        verify(host.core.state.minute==minute,route[1]+": same time of day")
        var camera_x:float=host._street_road.world.position.x
        var expected_x:float=-clampf(after.x-650,0,host._street_road.world.size.x-1600)
        verify(absf(camera_x-expected_x)<1,route[1]+": camera already frames restored position")
        await settle(.6)
        verify(host.walker.foot.distance_to(after)<1 and absf(camera_x-host._street_road.world.position.x)<1,route[1]+": stays still after reveal")
        await shot(route[1]+"-after")
        samples.append({"street":family,"before":[before.x,before.y],"after":[after.x,after.y],"facing":facing})
    # Legacy and damaged optional coordinates keep a safe, existing map arrival.
    for saved:Variant in [null,{"family":"community","x":9320},{"family":"residential","x":"bad"},{"family":"residential","x":-800},{"family":"residential","x":999999}]:
        await return_to_title()
        if saved==null:journey.state.erase("street_checkpoint")
        else:journey.state.street_checkpoint=saved
        verify(journey.save(),"write compatibility fixture")
        await resume_from_cover();await wait_ready()
        verify(host.view=="world" and host._street_road.family=="residential","legacy/damaged checkpoint keeps correct street")
        verify(absf(host.walker.foot.x-(Arrival.SOURCE_X.bus_stop*1.5-180))<1,"legacy/damaged checkpoint uses valid landmark")
    # A failed save cannot replace the previous successfully saved position.
    var good_path:String=journey.path
    var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(good_path))
    var blocker:=channel+"blocked"
    FileAccess.open(blocker,FileAccess.WRITE).store_string("not a directory")
    journey.path=blocker+"/campaign.json"
    await key(KEY_ESCAPE);await click("SheetAction_2");await settle(.5)
    verify(host.view=="world","save failure keeps the player in the street")
    verify(JSON.parse_string(FileAccess.get_file_as_string(good_path))==disk,"failed save does not replace earlier journey")
    journey.path=good_path
    await click("SheetAction_2");await wait_ready()
    verify(host.view=="title","same pause page retries save successfully")
    await resume_from_cover();await wait_ready()
    # Indoor saves must never carry a previous outdoor checkpoint into a new day.
    host._post_office_room(1);await settle(.5)
    verify(host.campaign.persist() and not journey.state.has("street_checkpoint"),"entering workroom clears stale street checkpoint")
    await return_to_title();await resume_from_cover();await wait_ready()
    verify(host.view=="post_office_room" and host.post_office_room_index==1,"continue keeps the right-hand workroom")
    host.campaign._build_loft();await settle(.5)
    await return_to_title();await resume_from_cover();await wait_ready()
    verify(host.view=="postal_loft" and not journey.state.has("street_checkpoint"),"loft continue stays upstairs without an outdoor warp")
    var report:={"checks":checks,"failures":errors,"locale":host.preferences.values.language,"samples":samples}
    FileAccess.open(evidence.path_join("result.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("STREET_RESUME ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    var drain_deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<drain_deadline:
        await process_frame
    if host.sound.has_pending_playbacks():push_error("Audio still playing during teardown")
    host.queue_free();await process_frame;await process_frame
    quit(0 if errors.is_empty() else 1)

func return_to_title()->void:
    await key(KEY_ESCAPE);await click("SheetAction_2");await wait_ready()
    verify(host.view=="title","pause save returns to title")

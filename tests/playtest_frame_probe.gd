extends "res://tests/first_visit_playtest.gd"
## Wall-clock intervals between game frames. Run alone, without --fixed-fps.
var mark:=""
var prev:=0
var samples:Array[float]=[]
func tick():
    var t:=Time.get_ticks_usec()
    if prev>0:samples.append((t-prev)/1000.0)
    prev=t
func section(label:String):
    if not samples.is_empty():
        var n:=samples.size()
        var elapsed:=0.0
        var slow:=0
        for t in samples:
            elapsed+=t
            if t>33.4:slow+=1
        samples.sort()
        print("METRIC ",mark," total %.2f  n %d  p95 %.1f max %.1f >33 %d"%[elapsed,n,samples[int(.95*n)],samples[-1],slow])
    mark=label;samples.clear();prev=Time.get_ticks_usec()
func run()->void:
    root.mode=Window.MODE_WINDOWED;root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    Engine.max_fps=60
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    await settle(.6)
    var j=host.campaign.journey
    host.core.save_path="user://qa/perf/s.json";host.core.new_game()
    j.path="user://qa/perf/j.json";j.new_journey()
    while j.token()!="mayor:3":
        var step=j.current_step()
        var err=j.submit(j.token(),Solver.solve(step),step.place)
        if err!="":print("seed ",j.token(),err);quit(2);return
    j.state.intro_seen=true;j.state.events.mayor.collected=true
    host._post_office_room(0);await wait_ready()
    process_frame.connect(tick)
    section("exit")
    await click("PostOfficeExit");await wait_ready()
    for place in ["food_truck","residential","post_office"]:
        section("walk-"+place)
        host.walker.walk_to(host.walker.foot+Vector2(600,0))
        await settle(1.15)
        section("map-"+place)
        await click("OpenMap")
        section("travel-"+place)
        if not await click("Map_"+place):break
        await wait_ready()
        if place=="food_truck":
            for action in ["OpenBook","OpenBag","OpenBook","OpenBag"]:
                section(action)
                await click(action);await settle(.33)
                section("close-"+action);await key(KEY_ESCAPE);await settle(.28)
    section("done")
    print("PERF_ERRORS ",errors)
    process_frame.disconnect(tick)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

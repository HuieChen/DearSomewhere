extends "res://tests/choice_branches.gd"
## Input queue to renderer submission in a real window. This excludes monitor latency.
const Cards=preload("res://scripts/chess_corner/square_table.gd")
const Puzzle=preload("res://scripts/campaign/parcel_puzzles.gd")
const Loft=preload("res://scripts/campaign/loft_table.gd")
var report:={}
var route_id:=""

func run()->void:
    var args:=OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english="--english" in args
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,800) if english else Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/handling/world.json"
    host.preferences.path="user://qa/handling/prefs.json"
    host.preferences.values.language=en_locale
    journey=host.campaign.journey
    journey.path="user://qa/handling/game.json"
    await start_route("radio",3,4)
    journey.state.events.radio.done=true
    journey.state.events.radio.step=4
    journey.state.selected="dog_gift"
    journey.save()
    await visit("chess_stall")
    for pass_id in 2:
        Cards.open(host)
        await settle(.45)
        var cards:=host.modal.get_child(-1) as Cards
        if not verify(cards!=null,"table opens"):break
        cards.model.start(31)
        for i in [0,2,4,6]:cards.model.place(0,i)
        cards.repaint()
        await settle(.48)
        var b:=node("Hand0")
        var src:=b.get_global_rect().get_center()+Vector2(15,41)
        var old:=cards.model.data.duplicate(true)
        route_id="cards"+str(pass_id)
        await drag_test(src,Vector2(800,326),Vector2(270,200),func():return b.global_position)
        verify(cards.pressed==-1 and old==cards.model.data,"cancel without placing")
        await key(KEY_ESCAPE)
        await settle(.32)
        verify(not is_instance_valid(cards),"cards retire between visits")
    await start_route("dog_gift",0,5)
    host._post_office_room(1)
    await settle(.63)
    if await click("ParcelJob"):
        await settle(.6)
        var box:=node("PackingPuzzle") as Puzzle
        if verify(box!=null,"parcel opens"):
            await click("BoxLid")
            await settle(.38)
            var i:int=box.stack.back()
            var old:=box.snapshot()
            route_id="parcel"
            var grab:=func()->Vector2:return box.table.get_global_transform()*box.tiles[i].p
            await drag_test(grab.call(),Vector2(830,393),Vector2(365,90),grab)
            verify(box.held==-1 and box.snapshot()==old,"cancel without snapping")
            await key(KEY_ESCAPE)
            await settle(.3)
    await start_route("music_found",2,1)
    journey.state.evidence.attic_key="key"
    journey.state.evidence.young_photo="portrait"
    journey.state.attic["1"]=[0,1]
    journey.save()
    host.campaign._render_loft()
    await settle(.54)
    if await click("SortPrints"):
        var table:=host.modal as Loft
        if verify(table!=null,"photographs open"):
            var top:Control=table.prints[table.chosen]
            var old:=table.entries.duplicate(true)
            route_id="loft"
            await drag_test(top.global_position+top.size*.5+Vector2(-28,10),Vector2(950,355),Vector2(329,162),func():return top.global_position)
            verify(table.dragging=="" and table.entries==old,"cancel without rearranging")
            await key(KEY_ESCAPE)
            await settle(.35)
    var file:=FileAccess.open(evidence.path_join("handling-"+en_locale+".json"),FileAccess.WRITE)
    file.store_string(JSON.stringify(report))
    file.close()
    verify(report.size()==4,"four sampling windows")
    await retire_fixture()
    print("CIP HANDLING ",checks," ",errors)
    quit(int(not errors.is_empty()))

func button(at:Vector2,down:bool,cancel:=false)->void:
    var event:=InputEventMouseButton.new()
    event.position=root.get_final_transform()*at
    event.global_position=event.position
    event.button_index=MOUSE_BUTTON_LEFT
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    event.pressed=down
    event.canceled=cancel
    Input.parse_input_event(event)

func drag_test(start:Vector2,middle:Vector2,reach:Vector2,location:Callable)->void:
    var grip:Vector2=start-location.call()
    button(start,true)
    await process_frame
    var last:=start
    var durations:=[]
    var submissions:=[]
    var peak:=0.0
    var previous:=0
    var before:=OS.get_static_memory_usage()
    for i in 180:
        var t:=TAU*i/90.
        last=middle+reach*Vector2(cos(t),sin(t*2.))
        var move:=InputEventMouseMotion.new()
        move.position=root.get_final_transform()*last
        move.global_position=move.position
        move.button_mask=MOUSE_BUTTON_MASK_LEFT
        var now:=Time.get_ticks_usec()
        Input.parse_input_event(move)
        Input.flush_buffered_events()
        await RenderingServer.frame_post_draw
        var finish:=Time.get_ticks_usec()
        if previous>0:durations.append(finish-previous)
        submissions.append(finish-now)
        previous=finish
        var delta:Vector2=location.call()+grip-last
        peak=maxf(peak,delta.length())
        await process_frame
    var after:=OS.get_static_memory_usage()
    button(last,false,true)
    await settle(.32)
    verify(peak<1.1,route_id+" grip offset "+str(peak))
    report[route_id]={"interval_us":durations.duplicate(),"submission_us":submissions.duplicate(),"grip_error":peak,"memory":[before,after],"size":[root.size.x,root.size.y]}
    submissions.sort()
    durations.sort()
    print("HELD ",route_id," p95_us=",durations[170]," peak_us=",durations.back()," queue_draw_p95_us=",submissions[171]," offset=",peak," bytes=",after-before)

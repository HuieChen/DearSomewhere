extends SceneTree
var host:Control
var game:Control
var out:=OS.get_environment("RESPONSE_QA_OUT")
var failures:Array[String]=[]
var checks:=0
var english:=false
var native:=OS.get_environment("CUT_NATIVE")=="1"
var recorder:=AudioEffectRecord.new()
var entries:Array=[]
var monitor:Node
var finishing:=false
var recording_started_us:=0

func _initialize()->void:
    english="--english" in OS.get_cmdline_user_args()
    run.call_deferred()

func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);printerr("MISS ",label)

func mouse(view:Control,p:Vector2,down:bool)->void:
    var e:=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    e.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
    e.global_position=e.position
    root.push_input(e,true)

func click(view:Control,button:Control)->void:
    var p:=button.get_global_transform_with_canvas()*(button.size*.5)
    mouse(view,p,true);await process_frame;mouse(view,p,false)
    await create_timer(.25).timeout

func swipe(view:Control,a:Vector2,b:Vector2,cancel:=false)->void:
    mouse(view,a,true)
    var e:=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.canceled=cancel
    e.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*b
    e.global_position=e.position
    root.push_input(e,true)

func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(out+"/"+name+".png")==OK,"screenshot "+name)

func run()->void:
    root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.position=Vector2i(30,40);root.unfocusable=false
    Engine.max_fps=60
    host=load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900);current_scene=host
    await create_timer(.4).timeout
    host.core.new_game();host.preferences.values.language="en" if english else "zh"
    host.campaign.journey.new_journey()
    host.campaign.journey.state.intro_seen=true
    host.campaign.journey.state.minute=780;host.core.state.minute=780
    host.campaign.journey.state.location="food_truck";host.core.state.location="food_truck"
    host._world("food_truck")
    await create_timer(.3).timeout
    host._open_food_truck_kitchen(true)
    var deadline:=Time.get_ticks_msec()+20000
    while Time.get_ticks_msec()<deadline:
        if is_instance_valid(host.modal) and str(host.modal.name)=="FoodTruckKitchen" and is_instance_valid(host.modal.kitchen.truck_room):break
        await process_frame
    if not is_instance_valid(host.modal):quit(2);return
    var view:Control=host.modal
    game=view.kitchen
    game._start_shift()
    await create_timer(.3).timeout
    var board:Control=game.board_closeup
    board.enter();await create_timer(.4).timeout
    root.title="Dear Somewhere - Cutting review "+("EN" if english else "ZH")
    AudioServer.add_bus_effect(0,recorder);recorder.set_recording_active(true)
    recording_started_us=Time.get_ticks_usec()
    FileAccess.open(out+"/ready.txt",FileAccess.WRITE).store_string("cutting review")
    if native:
        # Only the isolated location/order is seeded. Selecting and cutting food are OS input.
        monitor=NativeMonitor.new()
        root.add_child(monitor)
        root.auto_accept_quit=false
        root.close_requested.connect(finish)
        while not FileAccess.file_exists(out+"/stop.txt"):
            await create_timer(.2).timeout
        await finish()
        return
    var Cutting=load("res://modules/restaurant/domain/cutting_material.gd")
    var expected:={"mushroom":"mushroom","carrot":"root","potato":"root","onion":"crisp","cucumber":"crisp","zucchini":"crisp","tomato":"juicy","lettuce":"leaf","chicken":"protein","tofu":"delicate"}
    for id:String in expected:
        var profile:Dictionary=Cutting.profile(game._definition(id))
        check(profile.kind==expected[id],id+" material profile")
    check(Cutting.profile(game._definition("carrot"),{"softness":.9}).kind=="juicy","cooked root loses brittle snap")
    var hashes:={}
    for bank:String in Cutting.BANKS:
        for path:String in game.world.audio.banks[bank]:
            var stream:AudioStreamWAV=load(path)
            check(stream!=null and stream.mix_rate==48000 and stream.get_length()>.25,"load PCM "+path)
            var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(stream.data)
            var hash:=digest.finish().hex_encode()
            check(not hashes.has(hash),"separate contact take "+path);hashes[hash]=true
    for direction:Vector2 in [Vector2.DOWN,Vector2.RIGHT,Vector2(1,1),Vector2(-1,1)]:
        var axis:Vector2=(board.EDGE_TIP-board.EDGE_HEEL).rotated(board.cut_angle(direction)).normalized()
        check(absf(axis.cross(direction.normalized()))<.001,"edge follows actual slice")
        check(absf(angle_difference(board.cut_angle(direction),board.cut_angle(-direction)))<.001,"reverse swipe keeps blade face")
    for id:String in ["mushroom","carrot","cucumber","tomato","onion"]:
        for body in game.world._foods.get_children():body.queue_free()
        await process_frame;await process_frame
        await click(view,board.get_node("BoardStock"))
        var slot:Button=game._pantry_grid.get_node_or_null("Pantry_"+id)
        if slot==null:check(false,"visible pantry "+id);continue
        slot.get_parent().get_parent().ensure_control_visible(slot)
        await process_frame;await click(view,slot)
        await create_timer(.6).timeout
        check(board.visible and board.faces.size()==1,"menu places one "+id)
        if board.faces.size()!=1:continue
        var body:RigidBody2D=board.faces.values()[0].body
        var center:Vector2=board.project(body.position)
        var mass:float=body.mass
        var before:Dictionary=game.world.audio._last_effect.duplicate()
        swipe(view,center+Vector2(0,-220),center+Vector2(0,220),true)
        await create_timer(.1).timeout
        check(board.faces.size()==1 and not game.world.audio.last_cut_profile.get("ingredient","")==id,"cancel does not slice or play cut")
        swipe(view,center+Vector2(-240,-240),center+Vector2(-170,-240))
        await create_timer(.1).timeout
        check(board.faces.size()==1,"empty board swipe does not slice")
        swipe(view,center+Vector2(0,-220),center+Vector2(0,220))
        # The immediate post-draw captures real contact, not a forced pose.
        await snap(id+"-contact")
        var axis:Vector2=(board.EDGE_TIP-board.EDGE_HEEL).rotated(board._angle).normalized()
        check(absf(axis.dot(Vector2.UP))>.99,"knife edge points through "+id)
        await create_timer(.42).timeout
        await snap(id+"-cut")
        check(board.faces.size()==2,"real split "+id)
        var total:=0.0
        for face in board.faces.values():
            total+=face.body.mass
            var art:Node=face.body.get_node("FoodArt")
            check(not art.has_method("_build_cut_edges"),"no generated cut-edge extrusion "+id)
        check(absf(total-mass)<.00001,"mass conserved "+id)
        check(game.world.audio.last_cut_profile.get("ingredient","")==id,"cut cue belongs to real contact "+id)
        entries.append({"ingredient":id,"profile":game.world.audio.last_cut_profile.duplicate(),"milliseconds":Time.get_ticks_msec()})
        if id=="mushroom":
            board.leave();await create_timer(.24).timeout;await snap("mushroom-normal-view")
            board.enter();await create_timer(.24).timeout
    await finish()

func finish()->void:
    if finishing:return
    finishing=true
    recorder.set_recording_active(false)
    var clip:=recorder.get_recording()
    if clip!=null:clip.save_to_wav(out+"/cutting-mix.wav")
    if is_instance_valid(monitor):
        FileAccess.open(out+"/native-input.json",FileAccess.WRITE).store_string(JSON.stringify(monitor.entries,"  "))
    FileAccess.open(out+"/report.json",FileAccess.WRITE).store_string(JSON.stringify({"recording_started_us":recording_started_us,"checks":checks,"failures":failures,"native_seed_only":native,"language":"en" if english else "zh","contacts":entries},"  "))
    print("CUTTING_RESULT ",checks," ",failures)
    quit(0 if failures.is_empty() else 1)

class NativeMonitor extends Node:
    var entries:Array=[]
    func _input(event:InputEvent)->void:
        if event is InputEventMouseButton:
            entries.append({"kind":"pointer","position":str(event.position),"down":event.pressed,"button":event.button_index,"time_us":Time.get_ticks_usec()})
        elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
            entries.append({"kind":"drag","position":str(event.position),"time_us":Time.get_ticks_usec()})
        elif event is InputEventKey and not event.echo:
            entries.append({"kind":"key","code":event.keycode,"down":event.pressed,"time_us":Time.get_ticks_usec()})

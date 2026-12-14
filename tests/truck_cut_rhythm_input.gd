extends SceneTree
## Isolated noon checkpoints, one real board per run. Set CUT_OUT, CUT_DAY,
## CUT_LANG and DRY_ONLY externally. SLOW=1 is the pre-fix comparison.
## Capture the actual master bus. Never change bus or system volume.

var game
var checks := 0
var failed:Array[String]=[]
var events:Array=[]
var start_us:int
var recorder:=AudioEffectRecord.new()
var output:=OS.get_environment("CUT_OUT")
var english:=OS.get_environment("CUT_LANG")=="en"
var dry:=OS.get_environment("DRY_ONLY")=="1"
var day:=clampi(OS.get_environment("CUT_DAY").to_int(),1,5)

func _initialize():
    call_deferred("run")

func expect(ok:bool,msg:String)->bool:
    checks+=1
    if not ok:
        failed.append(msg)
        print("CHECK MISS ",msg)
    return ok

func mouse(view:Control,p:Vector2,down:bool,cancel:=false):
    var e:=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT
    e.pressed=down
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    e.canceled=cancel
    e.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
    e.global_position=e.position
    root.push_input(e,true)

func swipe(view:Control,a:Vector2,b:Vector2,cancel:=false):
    mouse(view,a,true)
    mouse(view,b,false,cancel)

func move_away(view:Control):
    var motion:=InputEventMouseMotion.new()
    motion.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*Vector2(1180,685)
    motion.global_position=motion.position
    root.push_input(motion,true)

func run():
    if output.is_empty():
        output="user://cut-audio"
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
    var target:=Vector2i(960,540) if english else Vector2i(1280,720)
    root.mode=Window.MODE_WINDOWED
    root.size=target
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var host=load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    current_scene=host
    await create_timer(.4).timeout
    host.core.new_game()
    host.preferences.values.language="en" if english else "zh"
    host.campaign.journey.new_journey()
    host.campaign.journey.state.intro_seen=true
    host.campaign.journey.state.day=day
    host.campaign.journey.state.minute=780
    host.core.state.minute=780
    host.campaign.journey.state.location="food_truck"
    host.core.state.location="food_truck"
    host._world("food_truck")
    await create_timer(.3).timeout
    host._open_food_truck_kitchen(true)
    var deadline:=Time.get_ticks_msec()+18000
    while Time.get_ticks_msec()<deadline:
        if is_instance_valid(host.modal) and str(host.modal.name)=="FoodTruckKitchen" and is_instance_valid(host.modal.kitchen.truck_room):break
        await process_frame
    if not is_instance_valid(host.modal):quit(2);return
    var view:Control=host.modal
    game=view.kitchen
    game._start_shift()
    await create_timer(.3).timeout
    if is_instance_valid(game.service):
        game.service.front.hide()
        game.service.phase="board"
        if game.modal.visible:game._close_modal()
    var board:Control=game.board_closeup
    board.enter()
    await create_timer(.4).timeout
    var w=game.world
    expect(root.size==target,"render dimensions "+str(root.size))
    var sound=w.audio
    sound._rng.seed=84126
    print("AUDIO ",sound.truck_mix," ",sound.focused," ",sound.muted," ",w.simulation_running)
    expect(sound.truck_mix and sound.focused and not sound.muted,"audio active")
    var seed_food
    if not dry:
        w.spawn_ingredient(game._definition("tomato"))
        seed_food=w._held
        w.drop_into_pan()
        await create_timer(.6).timeout
        game.session.set_heating(true)
        expect(game.session.set_heat_level("high"),"set high heat")
        w.set_heat_level("high")
        w.set_cooking(true)
        await create_timer(.1).timeout
        w.reactions.pan_c=159.0
        seed_food.set_meta("cooking_heat",2.0)
        var hot:Dictionary=w.reactions.ensure_state(seed_food)
        hot.faces_c=[135.0,115.0]
        await create_timer(.48).timeout
    AudioServer.add_bus_effect(0,recorder)
    recorder.set_recording_active(true)
    start_us=Time.get_ticks_usec()
    var modes=["mushroom","carrot","cucumber","tomato","lettuce","chicken","tofu"]
    var material={"mushroom":"mushroom","carrot":"root","cucumber":"crisp","tomato":"juicy","lettuce":"leaf","chicken":"protein","tofu":"delicate"}
    for id:String in modes:
        for body in w._foods.get_children():
            if body!=seed_food:body.queue_free()
        await process_frame
        await process_frame
        board.stop_gesture()
        if not expect(w.spawn_ingredient(game._definition(id)),"spawn "+id):continue
        game.prep.place_held()
        await create_timer(.58).timeout
        if not expect(board.visible and board.faces.size()==1,"one item "+id+" "+str(board.faces.size())):continue
        var body:RigidBody2D=board.faces.values()[0].body
        var mass:float=body.mass
        var center:Vector2=board.project(body.position)
        var previous:Dictionary=sound._last_effect.duplicate()
        var grab:bool=board.has_method("handle_point")
        if grab:
            swipe(view,center+Vector2(0,-215),center+Vector2(0,215))
            await create_timer(.1).timeout
            expect(board.faces.size()==1,"no free cut "+id)
            var grip:Vector2=board.handle_point()
            mouse(view,grip,true)
            await process_frame
            mouse(view,grip,false)
            await create_timer(.12).timeout
            expect(board._armed,"held knife "+id)
        swipe(view,center+Vector2(0,-220),center+Vector2(0,220),true)
        await create_timer(.115).timeout
        expect(board.faces.size()==1,"cancel "+id)
        if grab:
            var grip:Vector2=board.handle_point()
            mouse(view,grip,true)
            await process_frame
            mouse(view,grip,false)
            await create_timer(.12).timeout
        swipe(view,center+Vector2(-240,-240),center+Vector2(-170,-240))
        await create_timer(.24).timeout
        for key:String in sound.banks:
            if key.begins_with("chop"):expect(previous.get(key)==sound._last_effect.get(key),"no false contact "+id+key)
        var from:=Time.get_ticks_usec()
        var dir:=-220 if english else 220
        swipe(view,center-Vector2(0,dir),center+Vector2(0,dir))
        var us:=Time.get_ticks_usec()-from
        await create_timer(.065).timeout
        var row:Dictionary=sound.last_cut_profile.duplicate()
        if not expect(row.get("ingredient")==id,"contact "+id):continue
        expect(row.bank=="chop_"+material[id],"correct material "+id)
        if board.faces.size()==2:
            var fresh=board.faces.values()[0].body
            if w._time-float(fresh.get_meta("last_cut_time",-1.0))<float(row.contact):
                expect(not w._board_cut_candidate(fresh),"no re-cut during contact "+id)
        var voice:AudioStreamPlayer=sound.effects[row.bank]
        var board_db:float=sound.effects.board_contact.volume_db
        var profile:=str(sound.loop_banks.get("sizzle",""))
        var actual_hot:bool=sound.loops.flame.playing and w.heat_level=="high"
        if not dry:expect(actual_hot and sound.loops.flame.volume_db>=8.9,"high flame "+id)
        else:expect(not sound.loops.flame.playing and not sound.loops.sizzle.playing,"quiet stove "+id)
        if sound.has_method("_cut_trim_db"):
            var trim:float=sound._cut_trim_db(row.bank)
            expect(is_zero_approx(trim) if dry else trim>0.0 and trim<=7.0,"bounded stove compensation "+id)
        var event:={"id":id,"at":(from-start_us)*.000001,"gesture_us":us,"food_db":voice.volume_db,"pitch":voice.pitch_scale,"bank":row.bank,"source":voice.stream.resource_path,"flame":sound.loops.flame.playing,"flame_db":sound.loops.flame.volume_db,"sizzle":sound.loops.sizzle.playing,"sizzle_db":sound.loops.sizzle.volume_db,"pan":profile}
        events.append(event)
        event["wood_db"]=board_db
        print("CHOP ",JSON.stringify(event))
        await create_timer(.34 if OS.get_environment("SLOW")=="1" else .165).timeout
        expect(board.faces.size()==2,"split "+id)
        if board.faces.size()==2:
            var piece=board.faces.values()[0]
            var next:Vector2=board.project(piece.body.position)
            var before:int=sound._last_effect.get(row.bank,-1)
            event["blade_recoil"]=board._bounce
            event["since_cut"]=w._time-float(piece.body.get_meta("last_cut_time",-1.0))
            event["eligible"]=w._board_cut_candidate(piece.body)
            print("BLADE ",id, " ",event.blade_recoil," ",event.since_cut," ",event.eligible)
            expect(event.blade_recoil<=0.0,"recoil finished "+id)
            if OS.get_environment("SLOW")!="1":expect(event.since_cut<.3,"early second stroke "+id)
            var again:=Time.get_ticks_usec()
            swipe(view,next-Vector2(dir,0),next+Vector2(dir,0))
            await create_timer(.065).timeout
            event["second"]=(again-start_us)*.000001
            event["second_source"]=voice.stream.resource_path
            event["second_pitch"]=voice.pitch_scale
            event["second_db"]=voice.volume_db
            expect(sound._last_effect.get(row.bank,-1)>before,"second contact "+id)
            expect(event.second_source!=event.source,"alternate take "+id)
            await create_timer(.21).timeout
            move_away(view)
            await create_timer(.16).timeout
            expect(board.faces.size()==3,"second split "+id)
            var remaining:=0.0
            for part in board.faces.values():remaining+=float(part.body.mass)
            expect(absf(remaining-mass)<.0001,"mass preserved "+id)
        if not dry and id in ["mushroom","lettuce","tofu"]:
            await RenderingServer.frame_post_draw
            var frame:=root.get_texture().get_image()
            expect(frame.get_size()==target,"frame size "+id+" "+str(frame.get_size()))
            expect(frame.save_png(output+"/"+id+".png")==OK,"frame saved "+id)
    await create_timer(.24).timeout
    recorder.set_recording_active(false)
    var clip:=recorder.get_recording()
    expect(clip!=null and clip.save_to_wav(output+"/master.wav")==OK,"master captured")
    AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
    var last:Dictionary=sound._last_effect.duplicate()
    sound.muted=true
    sound.play_chop(game._definition("lettuce"))
    expect(sound._last_effect==last,"silent when muted")
    sound.muted=false
    sound.focused=false
    sound.play_chop(game._definition("carrot"))
    expect(sound._last_effect==last,"silent when unfocused")
    sound.focused=true
    expect(events.size()==7,"all seven kinds")
    expect(host.campaign.journey.state.day==day,"day unchanged")
    FileAccess.open(output+"/result.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failed":failed,"events":events,"language":"en" if english else "zh","dry":dry,"day":day},"  "))
    print("END_CUT ",checks," ",failed)
    quit(0 if failed.is_empty() else 1)

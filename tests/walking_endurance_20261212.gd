extends SceneTree
## Real wall-time GPU soak. Chapter setup is explicit; this is not a story replay
## or a claim of operating-system/human input. Production handlers receive events.
var host:Control
var output:=""
var seconds:=3600.0
var pointer_only:=false
var started:=0
var phase:="startup"
var checks:=0
var failures:Array[String]=[]
var visits:=0
var kitchen_visits:=0
var days:Array[int]=[]
var day_languages:Dictionary={}
var input_samples:Array=[]
var kitchen_entry_samples:Array=[]
var monitor:FrameMonitor
var capture_frames:=false
var kitchen_pressed:=false
var pointer_pressed:=false
var failure_capture_taken:=false
var trail_visits:=0
func debug_state(label:String)->Dictionary:
    var w=host.walker if is_instance_valid(host) else null
    var focused:Control=root.gui_get_focus_owner()
    var data:Dictionary={"label":label,"phase":phase,"ticks_us":Time.get_ticks_usec(),"visit":visits,"window_focus":root.has_focus(),"unfocusable":root.unfocusable,"view":host.view if is_instance_valid(host) else "none","modal":str(host.modal.name) if is_instance_valid(host) and is_instance_valid(host.modal) else "none","busy":host.busy if is_instance_valid(host) else false,"dismissing":host.get("_modal_dismissing_id") if is_instance_valid(host) else -1,"gui_focus":str(focused.get_path()) if is_instance_valid(focused) else "none","walker":w.get_instance_id() if is_instance_valid(w) else 0,"foot":str(w.foot) if is_instance_valid(w) else "none","target":str(w.target) if is_instance_valid(w) else "none","bounds":str(w.walk_bounds) if is_instance_valid(w) else "none","velocity":str(w.velocity) if is_instance_valid(w) else "none","manual":w.manual_enabled if is_instance_valid(w) else false,"walker_focus":w.get("_window_focused") if is_instance_valid(w) else false,"fresh":w.get("_fresh_movement_keys").duplicate() if is_instance_valid(w) else {},"blocked":w.get("_blocked_movement_keys").duplicate() if is_instance_valid(w) else {},"tool":w.get("_tool_movement_keys").duplicate() if is_instance_valid(w) else {},"A":Input.is_physical_key_pressed(KEY_A),"D":Input.is_physical_key_pressed(KEY_D),"delta":w.get_process_delta_time() if is_instance_valid(w) else 0.0}

    data["process_frames"]=Engine.get_process_frames()
    data["processing"]=w.is_processing() if is_instance_valid(w) else false
    data["command"]=w.get("_command") if is_instance_valid(w) else -1
    var held:Dictionary={}
    var active:Dictionary={}
    for code:Key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
        held[code]=Input.is_physical_key_pressed(code) if code in [KEY_W,KEY_A,KEY_S,KEY_D] else Input.is_key_pressed(code)
        var blocked:bool=data.blocked.has(code) and held[code]
        active[code]=(held[code] or data.fresh.has(code) or data.tool.has(code)) and not blocked
    data["held"]=held
    data["raw_axes"]=str(Vector2(float(active[KEY_D] or active[KEY_RIGHT])-float(active[KEY_A] or active[KEY_LEFT]),float(active[KEY_S] or active[KEY_DOWN])-float(active[KEY_W] or active[KEY_UP])))
    return data

func _initialize()->void:
    for argument:String in OS.get_cmdline_user_args():
        if argument.begins_with("--qa-out="):output=argument.trim_prefix("--qa-out=")
        if argument.begins_with("--qa-duration="):seconds=float(argument.trim_prefix("--qa-duration="))
        if argument=="--qa-capture":capture_frames=true
        if argument=="--qa-pointer-only":pointer_only=true
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);push_error(label)
func settle(amount:float)->void:await create_timer(amount).timeout
func ready()->bool:
    var deadline:=Time.get_ticks_usec()+30000000
    while host.busy and Time.get_ticks_usec()<deadline:await process_frame
    check(not host.busy,"scene transition completes")
    return not host.busy
func key(code:Key,down:bool)->void:
    var event:=InputEventKey.new()
    event.keycode=code;event.physical_keycode=code;event.pressed=down;event.set_meta("qa_synthetic",true)
    if phase=="resume-short-tap":monitor.note("before-key-%s-%s"%[code,down])
    Input.parse_input_event(event)
    if phase=="resume-short-tap":monitor.note("parsed-key-%s-%s"%[code,down])
    await process_frame
func tap(code:Key)->void:
    await key(code,true);await key(code,false);await settle(.45)
func click(point:Vector2)->void:
    point=root.get_final_transform()*point
    var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
    Input.parse_input_event(motion)
    for pressed:bool in [true,false]:
        var event:=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
        event.position=point;event.global_position=point
        Input.parse_input_event(event);await process_frame
func pointer(point:Vector2,kind:String)->void:
    point=root.get_final_transform()*point
    var event:InputEventMouse
    if kind=="move":event=InputEventMouseMotion.new()
    else:
        pointer_pressed=kind=="down"
        var button:=InputEventMouseButton.new();button.button_index=MOUSE_BUTTON_LEFT;button.pressed=pointer_pressed;event=button
    event.position=point;event.global_position=point
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if pointer_pressed else 0
    Input.parse_input_event(event);await process_frame
func screenshot(label:String)->void:
    if not capture_frames:return
    var previous:=phase;phase="evidence-capture"
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(output+"/"+label+".png")
    # Monitor._process follows process_frame. Keep the screenshot sample
    # labelled until it has been measured, before starting another action.
    await process_frame
    await RenderingServer.frame_post_draw
    phase=previous
func seed_day(day:int)->void:
    phase="chapter-setup"
    var locale:="zh" if day%2 else "en"
    host.preferences.values.language=locale
    day_languages[str(day)]=locale
    var journey=host.campaign.journey
    journey.new_journey();journey.state.day=day;journey.state.intro_seen=true
    for event:Dictionary in journey.catalog.events:
        if int(event.day)<day and not event.get("optional",false):
            journey.state.events[event.id].done=true
            journey.state.events[event.id].step=event.steps.size()
    journey.state.briefings={str(day):true}
    journey.state.minute=journey.progress_minute()
    journey.state.location="post_office";host.core.state.location="post_office"
    # The map must carry a real, previously inspected mail item so its new
    # preview voice and cancellation lifecycle participate in the soak.
    for route:String in host.campaign.ROUND_LEADS:
        var id:=route.get_slice(":",0)
        var event:Dictionary=journey.event(id)
        if int(event.day)!=day:continue
        for dependency:String in event.get("after",[]):
            journey.state.events[dependency].done=true
            journey.state.events[dependency].step=journey.event(dependency).steps.size()
        journey.state.selected=id
        var mail:Dictionary=journey.state.events[id]
        mail.collected=true;mail.step=int(route.get_slice(":",1))
        mail.choices["0"]={"seen":[0,1],"return_disposition":"signed_return"}
        if id=="cici_forward":mail.choices["1"]={"entry":2,"boundary":3,"door":2,"peeled":true}
        break
    check(host.campaign.has_mail_to_present(),"the staged day carries an inspected letter")
    host._world("post_office");await ready();await settle(.5)
    days.append(day)
    await screenshot("staged-day-"+str(day))
func visit(destination:String)->bool:
    phase="map-open"
    await tap(KEY_M)
    var pin:=root.find_child("Map_"+destination,true,false) as Control
    check(is_instance_valid(pin) and pin.is_visible_in_tree(),"visible map destination "+destination)
    if not is_instance_valid(pin):return false
    phase="letter-trail-preview-cancel"
    var letter:=root.find_child("TraceLetter",true,false) as Control
    var trail:=root.find_child("LetterTrail",true,false) as Control
    check(is_instance_valid(letter) and is_instance_valid(trail),"map mounts the current physical letter")
    if not is_instance_valid(letter) or not is_instance_valid(trail):return false
    var token:String=host.campaign.journey.token()
    var hunch:String=host.campaign.current_hunch()
    var home:Vector2=letter.get_global_rect().get_center()
    await pointer(home,"down")
    await pointer(pin.get_global_rect().get_center(),"move");await settle(.3)
    check(trail.held and trail.place==destination,"held letter previews the destination")
    await tap(KEY_ESCAPE);await pointer(home,"up");await settle(.2)
    check(is_instance_valid(trail) and not trail.held and is_instance_valid(host.modal),"Escape returns the letter while keeping the map")
    check(host.campaign.journey.token()==token and host.campaign.current_hunch()==hunch,"preview cancellation changes no delivery or inference")
    trail_visits+=1
    phase="map-travel"
    await click(pin.get_global_rect().get_center());await ready();await settle(.5)
    check(host.view=="world" and not is_instance_valid(host.modal),"map arrives outside "+destination)
    return host.view=="world"
func exercise()->void:
    var walker:Control=host.walker
    if not is_instance_valid(walker):check(false,"live street courier");return
    var origin:Vector2=walker.foot
    var sign_x:float=-1.0 if origin.x>walker.walk_bounds.get_center().x else 1.0
    var code:Key=KEY_D if sign_x>0 else KEY_A
    phase="pointer-arrival-walk" if pointer_only else "keyboard-walk"
    var command_at:=Time.get_ticks_usec()
    var stamps:=[0,0]
    var movement:=func(at:Vector2)->void:
        if stamps[0]==0 and at.distance_to(origin)>=1.0:
            stamps[0]=Time.get_ticks_usec()
            RenderingServer.frame_post_draw.connect(func():stamps[1]=Time.get_ticks_usec(),CONNECT_ONE_SHOT)
    walker.foot_position_changed.connect(movement)
    if pointer_only:
        var onward:Vector2=origin+Vector2(sign_x*280,0)
        onward.x=clampf(onward.x,walker.walk_bounds.position.x+20,walker.walk_bounds.end.x-20)
        await click(host._street_road.world.get_global_transform()*onward)
        await settle(1.9)
    else:
        await key(code,true);await settle(1.5);await key(code,false);await settle(.4)
    walker.foot_position_changed.disconnect(movement)
    check(absf(walker.foot.x-origin.x)>50,"pointer destination moves after map arrival" if pointer_only else "fresh key moves after map arrival")
    check(stamps[0]>0 and stamps[1]>0,"new movement renders its first world pixel")
    input_samples.append({"visit":visits,"event_us":command_at,"first_pixel_update_ms":(stamps[0]-command_at)/1000.0,"first_pixel_draw_ms":(stamps[1]-command_at)/1000.0,"method":"routed engine pointer to first world pixel and GPU post-draw" if pointer_only else "routed engine key to first world pixel and GPU post-draw"})
    phase="pointer-walk"
    var target:Vector2=walker.foot+Vector2(-sign_x*260,0)
    target.x=clampf(target.x,walker.walk_bounds.position.x+20,walker.walk_bounds.end.x-20)
    await click(host._street_road.world.get_global_transform()*target)
    await settle(2)
    phase="bag-open-close"
    await tap(KEY_B)
    check(is_instance_valid(host.modal),"satchel opens")
    await tap(KEY_ESCAPE)
    check(not is_instance_valid(host.modal),"satchel closes")
    phase="resume-pointer" if pointer_only else "resume-short-tap"
    var before:Vector2=walker.foot
    if pointer_only:
        var onward:Vector2=before+Vector2(sign_x*50,0)
        onward.x=clampf(onward.x,walker.walk_bounds.position.x+20,walker.walk_bounds.end.x-20)
        await click(host._street_road.world.get_global_transform()*onward)
        await settle(.45)
    else:await tap(code)
    check(walker.foot.distance_to(before)>.01,"pointer input resumes after paper closes" if pointer_only else "short input resumes after paper closes")
    monitor.note("resume-checked")
    if walker.foot.distance_to(before)<=.01:
        FileAccess.open(output+"/resume-failure.json",FileAccess.WRITE).store_string(JSON.stringify(debug_state("failure"),"  "))
        failure_capture_taken=true
        phase="failure-capture"
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(output+"/resume-failure.png")
    phase="save"
    host._save()
    check(host.campaign.journey.has_save() and host.campaign.journey.last_error.is_empty(),"isolated campaign persists without a save error")
    visits+=1
    phase="idle"
    await settle(3)
func kitchen_pointer(view:Control,point:Vector2,kind:String)->void:
    point=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*point
    var event:InputEventMouse
    if kind=="move":event=InputEventMouseMotion.new()
    else:
        kitchen_pressed=kind=="down"
        var button:=InputEventMouseButton.new();button.button_index=MOUSE_BUTTON_LEFT;button.pressed=kitchen_pressed;event=button
    event.position=point;event.global_position=point
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if kitchen_pressed else 0
    root.push_input(event,true);await process_frame
func kitchen_click(view:Control,control:Control,fraction:=Vector2(.5,.5))->void:
    var point:Vector2=control.get_global_transform_with_canvas()*(control.size*fraction)
    for kind:String in ["move","down","up"]:await kitchen_pointer(view,point,kind)
    await settle(.5)
func exercise_kitchen()->void:
    phase="kitchen-entry-staged-invitation"
    # The endurance fixture seeds permission, not a story milestone. The
    # separate new-save replay must enter through the authored conversation.
    var before_front:Dictionary=host._shop_fronts.get("food_truck",{})
    var before_sign:Label=before_front.get("door").get_node_or_null("TruckDoorSign") if is_instance_valid(before_front.get("door")) else null
    var previous_sign_text:String=before_sign.text if is_instance_valid(before_sign) else ""
    if "--qa-truck-cancel" in OS.get_cmdline_user_args() and kitchen_visits==0:
        var route:String=host.campaign.journey.token()
        var street=host._street_road
        phase="kitchen-cancel"
        host._open_food_truck_kitchen(true)
        await process_frame
        check(host._truck_opening and host.busy,"first door starts loading")
        await key(KEY_ESCAPE,true)
        await key(KEY_ESCAPE,false)
        check(not host._truck_opening and not host.busy and not is_instance_valid(host.modal),"cancel during load releases the street")
        check(host._street_road==street and route==host.campaign.journey.token(),"cancellation preserves the same street and delivery")
        if is_instance_valid(before_sign):check(before_sign.text==previous_sign_text,"original door restored before retry")
        if not failures.is_empty():return
        phase="kitchen-entry-staged-invitation"
    var entry_at:=Time.get_ticks_usec()
    host._open_food_truck_kitchen(true)
    var returned_ms:float=(Time.get_ticks_usec()-entry_at)/1000.0
    var feedback_at:=0
    var feedback_text:=""
    var ready_at:=0
    var deadline:=entry_at+15000000
    while Time.get_ticks_usec()<deadline:
        await RenderingServer.frame_post_draw
        var front:Dictionary=host._shop_fronts.get("food_truck",{})
        var sign:CanvasItem=front.get("door").get_node_or_null("TruckDoorSign") if is_instance_valid(front.get("door")) else null
        var kitchen_ready:bool=not host.busy and is_instance_valid(host.modal) and host.modal.name=="FoodTruckKitchen" and is_instance_valid(host.modal.kitchen.service) and host.modal.kitchen.service.phase=="order" and host.modal.kitchen.modal.has_node("GuestConversation")
        if feedback_at==0 and (kitchen_ready or (host.get("_truck_opening")==true and sign is Label and sign.is_visible_in_tree() and sign.text!=previous_sign_text)):
            feedback_at=Time.get_ticks_usec()
            feedback_text=sign.text if sign is Label else "kitchen-ready"
        if kitchen_ready:ready_at=Time.get_ticks_usec();break
    kitchen_entry_samples.append({"visit":kitchen_visits,"call_return_ms":returned_ms,"visible_response_ms":(feedback_at-entry_at)/1000.0 if feedback_at else -1.0,"ready_draw_ms":(ready_at-entry_at)/1000.0 if ready_at else -1.0,"feedback_text":feedback_text})
    check(ready_at>0,"kitchen becomes operable within fifteen real seconds")
    check(feedback_at>0 and (feedback_at-entry_at)<150000,"entry paints its first response within 150ms")
    if ready_at==0:return
    await settle(.5)
    var view:Control=host.modal
    check(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounts")
    if not is_instance_valid(view):return
    # The serving hatch now opens on a customer's order. The old room's
    # fridge is intentionally disabled during service.
    phase="kitchen-order"
    var game=view.kitchen
    var flow=game.service
    check(host.find_children("FoodTruckKitchen","",true,false).size()==1,"a single kitchen owns input after entry")
    if is_instance_valid(flow.basket):
        check(not flow.basket.visible and flow.basket.selected.is_empty(),"preparation never obstructs the order or picks food")
    for i in 6:
        if flow.phase!="order":break
        var talk=game.modal.get_node_or_null("GuestConversation")
        if not is_instance_valid(talk):break
        await kitchen_click(view,talk.get_node(talk.advance_name))
    await settle(.35)
    check(flow.phase=="ready" and flow.start.is_visible_in_tree(),"the guest leaves a playable order")
    if not failures.is_empty():return
    await kitchen_click(view,flow.start)
    await settle(.35)
    var basket=flow.basket
    check(flow.phase=="basket" and is_instance_valid(basket) and basket.visible and basket.next.disabled,"empty basket waits for food")
    if not failures.is_empty():return
    phase="kitchen-fridge"
    if kitchen_visits<5:await screenshot("kitchen-fridge-"+str(kitchen_visits+1))
    var item:String=["carrot","tomato","potato","onion","mushroom"][int(host.campaign.journey.state.day)-1]
    check(basket.slots.has_node(item),"today's ingredient is available "+item)
    if not failures.is_empty():return
    if "--qa-truck-cancel" in OS.get_cmdline_user_args():
        var initial:Array=basket.slots.get_children().map(func(button):return button.name)
        await kitchen_click(view,basket.get_node("Cupboard"))
        check(basket.tab==1 and basket.selected.is_empty() and basket.next.disabled,"opening the cupboard leaves the basket untouched")
        await kitchen_click(view,basket.get_node("Fridge"))
        check(basket.tab==0 and initial==basket.slots.get_children().map(func(button):return button.name),"all shelf items return in the original order")
    phase="kitchen-ingredient"
    await kitchen_click(view,basket.slots.get_node(item))
    check(item in basket.selected and not basket.next.disabled,"basket receives "+item)
    if not failures.is_empty():return
    await kitchen_click(view,basket.next)
    await settle(.55)
    check(flow.phase=="board" and game.board_closeup.is_visible_in_tree() and not game.world._held,"unpack at the board")
    check(game.board_closeup.faces.values().any(func(face):return face.body.get_meta("id","")==item),"board shows the selected ingredient")
    if not failures.is_empty():return
    if kitchen_visits<5:await screenshot("kitchen-board-"+str(kitchen_visits+1))
    phase="kitchen-pause-exit"
    await click(view.get_node("CloseCooking").get_global_rect().get_center())
    await settle(.4)
    check(is_instance_valid(view) and view.kitchen._modal_kind=="pause","corner close opens safe pause")
    if not is_instance_valid(view):return
    var leave:=game.modal_body.get_node_or_null("EndShift") as Button
    check(is_instance_valid(leave) and leave.is_visible_in_tree(),"visible end shift action")
    if not is_instance_valid(leave):return
    await kitchen_click(view,leave)
    if is_instance_valid(view) and game._modal_kind=="result":
        await click(view.get_node("CloseCooking").get_global_rect().get_center())
    await settle(1.0)
    check(not is_instance_valid(host.modal) and Engine.physics_ticks_per_second==60,"exit restores street and physics")
    kitchen_visits+=1
func run()->void:
    if output.is_empty() or DisplayServer.get_name()=="headless":push_error("GPU output directory required");quit(2);return
    if not is_equal_approx(Engine.time_scale,1.0):push_error("Real-time soak requires time_scale=1");quit(2);return
    DirAccess.make_dir_recursive_absolute(output)
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1920,1080);root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.title="Dear Somewhere - isolated endurance"
    root.unfocusable=true;Engine.max_fps=60
    monitor=FrameMonitor.new();monitor.owner_tree=self;root.add_child(monitor)
    monitor.open_files(output)
    root.focus_entered.connect(func():monitor.note("window-signal-focus-entered"))
    root.focus_exited.connect(func():monitor.note("window-signal-focus-exited"))
    host=load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    current_scene=host
    var auditor:=InputAudit.new();auditor.monitor=monitor;root.add_child(auditor)
    await settle(.5)
    root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1920,1080);root.position=Vector2i(-12000,-12000)
    await RenderingServer.frame_post_draw
    host.core.new_game()
    await load("res://scripts/rebuild/final_walker.gd").prepare_street(self)
    await load("res://scripts/rebuild/street_texture_cache.gd").prepare_arrival(self,"postal")
    started=Time.get_ticks_usec()
    var day:=0
    var destinations:=["post_office","market","record_store","lookout","food_truck","bookstore","residential","community_center"]
    if "--qa-truck-first" in OS.get_cmdline_user_args():
        destinations = destinations.slice(4) + destinations.slice(0,4)
    while (Time.get_ticks_usec()-started)/1000000.0<seconds and failures.is_empty():
        var desired_day:=mini(5,1+int((Time.get_ticks_usec()-started)/1000000.0/maxf(seconds/5.0,1.0)))
        if day!=desired_day:day=desired_day;await seed_day(day)
        phase="manual-pause" if FileAccess.file_exists(output+"/pause.txt") else phase
        while FileAccess.file_exists(output+"/pause.txt"):await settle(.5)
        if not await visit(destinations[visits%destinations.size()]):break
        if destinations[visits%destinations.size()]=="food_truck":await exercise_kitchen()
        if not failures.is_empty():break
        await exercise()
        monitor.progress({"elapsed_seconds":(Time.get_ticks_usec()-started)/1000000.0,"day":day,"visits":visits,"failures":failures})
    phase="shutdown"
    var elapsed:float=(Time.get_ticks_usec()-started)/1000000.0
    check(elapsed>=seconds,"requested real wall duration completed")
    monitor.finish()
    FileAccess.open(output+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({
        "checks":checks,"failures":failures,"elapsed_seconds":elapsed,"requested_seconds":seconds,
        "visits":visits,"kitchen_visits":kitchen_visits,"trail_visits":trail_visits,"days":days,"day_languages":day_languages,"time_scale":Engine.time_scale,"renderer":RenderingServer.get_video_adapter_name(),
        "method":"Real wall-time GPU soak, staged chapters, routed engine inputs; separate from native input and new-save story replay",
        "movement_input":"background pointer only" if pointer_only else "keyboard and pointer",
        "foreground_keyboard_acceptance":false,
        "framebuffer_readbacks_enabled":capture_frames or failure_capture_taken,"failure_capture_taken":failure_capture_taken,
        "window_size":str(root.size),"render_target_size":str(root.get_texture().get_size()),
        "qa_user_data_dir":OS.get_user_data_dir(),"qa_save_path":host.core.save_path,
        "audio_driver":AudioServer.get_driver_name(),
        "frames":monitor.summary,"input_samples":input_samples,"kitchen_entry_samples":kitchen_entry_samples
    },"  "))
    host.sound.shutdown();host.queue_free();await process_frame;await process_frame
    print("WALK_ENDURANCE ",checks," / ",failures.size()," wall_seconds=",elapsed)
    quit(0 if failures.is_empty() else 1)
class FrameMonitor extends Node:
    var owner_tree:SceneTree
    var inputs:FileAccess
    var frames:FileAccess
    var slow:FileAccess
    var log:FileAccess
    var last:=0
    var next_flush:=0
    var last_phase:="startup"
    var summary:Dictionary={}
    func open_files(folder:String)->void:
        inputs=FileAccess.open(folder+"/resume-trace.jsonl",FileAccess.WRITE)
        frames=FileAccess.open(folder+"/frames.csv",FileAccess.WRITE)
        slow=FileAccess.open(folder+"/slow-frames.jsonl",FileAccess.WRITE)
        log=FileAccess.open(folder+"/progress.jsonl",FileAccess.WRITE)
        frames.store_line("ticks_us,wall_ms,phase_at_start,phase_at_end,static_memory_bytes,nodes,objects")
        last=Time.get_ticks_usec();next_flush=last+30000000
    func _process(_delta:float)->void:
        if frames==null:return
        var now:=Time.get_ticks_usec()
        var ms:float=(now-last)/1000.0;last=now
        if owner_tree.phase=="resume-short-tap":
            note("process-before-walker")
            RenderingServer.frame_post_draw.connect(func():note("postdraw-after-walker"),CONNECT_ONE_SHOT)
        var phase:String=owner_tree.phase
        var row:Dictionary=summary.get(phase,{"count":0,"total_ms":0.0,"max_ms":0.0,"over_33ms":0,"over_100ms":0})
        row.count+=1;row.total_ms+=ms;row.max_ms=maxf(row.max_ms,ms)
        if ms>33.34:row.over_33ms+=1
        if ms>100:row.over_100ms+=1;slow.store_line(JSON.stringify({"ticks_us":now,"wall_ms":ms,"phase":phase}))
        summary[phase]=row
        frames.store_line("%d,%.3f,%s,%s,%d,%d,%d"%[now,ms,last_phase,phase,OS.get_static_memory_usage(),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_COUNT)])
        last_phase=phase
        if now>=next_flush:
            frames.flush();slow.flush();log.flush();next_flush=now+30000000
    func progress(value:Dictionary)->void:
        log.store_line(JSON.stringify(value));log.flush()
    func finish()->void:
        frames.flush();slow.flush();log.flush();set_process(false)

    func note(label:String)->void:
        if inputs==null:return
        inputs.store_line(JSON.stringify(owner_tree.debug_state(label)))
        if label=="resume-checked":inputs.flush()

    func _notification(what:int)->void:
        if what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:note("focus-notification-"+str(what))

class InputAudit extends Node:
    var monitor:Node
    func _input(event:InputEvent)->void:
        if event is InputEventKey and event.keycode in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not event.echo:
            monitor.note("event-%s-%s-synthetic=%s"%[event.keycode,event.pressed,event.get_meta("qa_synthetic",false)])

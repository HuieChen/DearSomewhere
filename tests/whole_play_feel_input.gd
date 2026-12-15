extends "res://tests/five_day_playthrough.gd"
## Short, repeatable changes of intent in the native viewport, not a full playthrough.
var arrivals:=0

func _mouse(point:Vector2,down:bool,button:=MOUSE_BUTTON_LEFT)->void:
    var event:=InputEventMouseButton.new()
    event.position=point
    event.global_position=point
    event.button_index=button
    event.pressed=down
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT and down else 0
    root.push_input(event,true)

func _drag(point:Vector2,by:Vector2)->void:
    var motion:=InputEventMouseMotion.new()
    motion.position=point
    motion.global_position=point
    motion.relative=by
    motion.button_mask=MOUSE_BUTTON_MASK_LEFT
    root.push_input(motion,true)

func _arrival()->void:
    arrivals+=1

func _people_match(alpha:float)->bool:
    var courier:Control=host.walker
    var anne:=courier.self_modulate.a if courier.is_visible_in_tree() else 0.0
    if absf(anne+alpha-1.0)>.01 or absf(courier.modulate.a-1.0)>.01:return false
    var chef:=node("Resident_chef")
    if chef:
        var resident:=chef.modulate.a if chef.is_visible_in_tree() else 0.0
        if absf(resident+alpha-1.0)>.01:return false
    return true

func _sample_bag(day:int)->void:
    if not is_instance_valid(host.modal) or DisplayServer.get_name()=="headless":return
    var frames:Array[Image]=[]
    var curve:=PackedFloat32Array()
    var smooth:=true
    var people:=_people_match(host.modal.modulate.a)
    var last_shot:=-1.0
    var deadline:=Time.get_ticks_msec()+1000
    while Time.get_ticks_msec()<deadline:
        await RenderingServer.frame_post_draw
        if not is_instance_valid(host.modal):break
        var alpha:float=host.modal.modulate.a
        if curve.size()>0 and alpha<curve[-1]:smooth=false
        if not _people_match(alpha):people=false
        curve.append(alpha)
        if day==1 and curve.size()==1:frames.append(root.get_texture().get_image())
        if day==5 and (alpha-last_shot>.10 or alpha>=.999):
            frames.append(root.get_texture().get_image())
            last_shot=alpha
        if alpha>=.999:break
    verify(smooth and not curve.is_empty() and curve[-1]>=.999,"bag reveal never flashes back to clear")
    verify(people,"the bag takes over from Anne and the chef in the same frames")
    print("BAG_INK ",day," ",curve)
    for i in frames.size():frames[i].save_png(evidence+("bag-ink-%02d.png"%i if day==5 else "bag-first.png"))

func _recorder_key(pressed:bool, modified:=false, repeated:=false)->void:
    var event:=InputEventKey.new()
    event.keycode=KEY_D
    event.physical_keycode=KEY_D
    event.pressed=pressed
    event.ctrl_pressed=modified
    event.echo=repeated
    root.push_input(event,true)

func _recorder_shortcut(day:int)->void:
    host._recorder()
    await settle(.32)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="FieldRecorder","recorder on day "+str(day)):return
    var walker=host.walker
    var start:Vector2=walker.foot
    _recorder_key(true,true)
    # Ctrl comes up before D. A long-held D now repeats without a modifier.
    _recorder_key(true,false,true)
    await settle(.14)
    _recorder_key(false)
    verify(walker.foot==start,"recorder ignores the tail of a shortcut on day "+str(day))
    var after_shortcut:Vector2=walker.foot
    _recorder_key(true)
    await settle(.14)
    _recorder_key(false)
    verify(walker.foot.x>after_shortcut.x,"recorder still forwards a fresh direction on day "+str(day))
    host._close()
    await settle(.28)

func _walk(day:int)->void:
    var j=host.campaign.journey
    j.state.day=day
    j.state.intro_seen=true
    j.state.briefings={str(day):true}
    j.state.location="food_truck"
    j.state.minute=780
    host.core.state.location="food_truck"
    host.core.state.minute=780
    host._world("food_truck")
    await settle(.45)
    var road=host._street_road
    var walker=host.walker
    var marker=road.world.get_node("WalkTarget")
    var origin:Vector2=walker.foot
    var start:=Vector2(965,865)
    _mouse(start,true)
    var initial:Vector2=walker.target
    verify(walker.walking and marker.active and initial.x>origin.x,"ground tap shows its destination day "+str(day))
    _drag(start+Vector2(3,0),Vector2(3,0))
    verify(walker.target==initial,"hand jitter does not move a destination")
    await process_frame
    _drag(Vector2(360,865),Vector2(-608,0))
    verify(walker.target.x<origin.x and marker.target==walker.target,"steer across Anne without releasing")
    var release:=Vector2(1110,870)
    var destination:Vector2=road.world.get_global_transform_with_canvas().affine_inverse()*release
    _mouse(release,false)
    verify(absf(walker.target.x-destination.x)<1 and not marker.holding_ground,"release point wins after a fast flick")
    await settle(.09)
    if day in [1,5]:
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        var point:Vector2=root.get_final_transform()*(road.world.get_global_transform_with_canvas()*walker.target)
        print("FALL_MARK day=",day," foot=",walker.foot," target=",walker.target," point=",point," active=",marker.active," visible=",marker.is_visible_in_tree()," alpha=",marker.alpha)
        frame.save_png(evidence+"street-"+str(day)+".png")
        if verify(marker.active and Rect2(Vector2.ZERO,Vector2(frame.get_size())).has_point(point),"in-frame destination"):
            var core:=frame.get_pixelv(Vector2i(point))
            verify(core.r<.69 and core.g<.56,"dark ink visible against the sunlit ground")
    var before:=arrivals
    walker.walk_to(walker.foot-Vector2(325,0),_arrival)
    await settle(.08)
    verify(marker.active and marker.target==walker.target,"resident approach replaces the ground marker")
    var door:Button=host._shop_fronts.food_truck.door
    var over_door:=door.get_global_rect().get_center()
    _mouse(over_door,true,MOUSE_BUTTON_RIGHT)
    _mouse(over_door,false,MOUSE_BUTTON_RIGHT)
    var ink:float=marker.alpha
    var fading:=true
    for i in 12:
        await process_frame
        if marker.alpha>ink:fading=false
        ink=marker.alpha
        if ink<=0.0:break
    verify(fading,"stopping never brightens the destination")
    await settle(.18)
    verify(not walker.walking and not marker.active and marker.alpha<.01,"cancel over a door clears destination")
    verify(arrivals==before and not is_instance_valid(host.modal),"cancel discards the pending interaction")
    walker.walk_to(walker.foot+Vector2(58,0),_arrival)
    var limit:=Time.get_ticks_msec()+2000
    while walker.walking and Time.get_ticks_msec()<limit:await process_frame
    verify(arrivals==before+1,"new arrival runs its own action exactly once")
    walker.walk_to(walker.foot-Vector2(270,0),_arrival)
    await settle(.06)
    walker.cancel()
    await settle(.18)
    verify(not marker.active and marker.alpha<.01 and before+1==arrivals,"interrupted walk leaves no marker")
    var bag:=node("OpenBag")
    if not verify(bag!=null and bag.is_visible_in_tree(),"bag available day "+str(day)):return
    var bag_hit:=bag.get_global_rect()
    _mouse(bag_hit.get_center(),true)
    verify(bag.get_global_rect()==bag_hit,"press keeps a fixed hit area")
    _mouse(bag_hit.get_center(),false)
    await _sample_bag(day)
    await settle(.35)
    verify(is_instance_valid(host.modal) and host.modal.name in ["MailBag","CampaignSatchel"],"single click opens bag")
    if is_instance_valid(host.modal):
        var old_target:Vector2=walker.target
        verify(not walker.visible and not walker.manual_enabled,"fully open bag covers the small courier and blocks movement")
        _mouse(Vector2(320,868),true)
        _mouse(Vector2(320,868),false)
        verify(walker.target==old_target and not marker.active,"bag blocks ground clicks")
        if day in [1,5]:await shot("bag-"+str(day))
        var page:Control=host.modal
        host._dismiss_modal()
        var dimming:=true
        var restoring:=true
        var previous:=1.0
        var until:=Time.get_ticks_msec()+1000
        while is_instance_valid(host.modal) and Time.get_ticks_msec()<until:
            await process_frame
            if not is_instance_valid(page):break
            if not _people_match(page.modulate.a):restoring=false
            if page.modulate.a>previous:dimming=false
            previous=page.modulate.a
        verify(dimming and not is_instance_valid(host.modal),"dismissal dims once and clears its input shield")
        verify(restoring and _people_match(0.0) and walker.manual_enabled,"closing restores full visibility and input without a flash")
        verify(not is_instance_valid(node("PaperDismissInputShield")),"street regains input")
    await settle(.12)
    await _recorder_shortcut(day)
    print("FEEL_DAY ",day," checks=",checks," errors=",errors)

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if not "--final-save=user://qa/probe.json" in args:quit(2);return
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1280,720) if "--english" in args else Vector2i(960,540)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/core.json"
    host.campaign.journey.path="user://qa/journey.json"
    host.preferences.path="user://qa/prefs.json"
    host.preferences.values.language="en" if "--english" in args else "zh"
    host.core.new_game()
    verify(host.campaign.journey.new_journey(),"isolated journey")
    for day in range(1,6):
        await _walk(day)
        if not errors.is_empty():break
    host._street_road.field_sound.shutdown()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("PLAY_FEEL ",checks," failures ",errors)
    quit(int(not errors.is_empty()))

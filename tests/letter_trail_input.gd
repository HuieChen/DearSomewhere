extends "res://tests/five_day_playthrough.gd"

const Trail=preload("res://scripts/campaign/letter_trail.gd")

func pointer(point:Vector2,action:String)->void:
    var pos:=root.get_final_transform()*point
    var e:InputEventMouse
    if action=="move":
        e=InputEventMouseMotion.new()
        e.button_mask=MOUSE_BUTTON_MASK_LEFT
    else:
        var b:=InputEventMouseButton.new()
        b.button_index=MOUSE_BUTTON_LEFT
        b.pressed=action=="down"
        e=b
    e.position=pos
    e.global_position=pos
    Input.parse_input_event(e)
    await process_frame
    await process_frame

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    if OS.get_environment("MAP_PROFILE")=="small":root.size=Vector2i(800,450)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.core.save_path="user://qa/trail-core.json"
    host.preferences.path="user://qa/trail-prefs.json"
    host.core.new_game()
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/trail.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await wait_ready()
    var fresh:Dictionary=j.state.duplicate(true)
    await _check_history()
    var cues:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_file:String):cues.append(kind))
    var count:=0
    for route:String in c.ROUND_LEADS:
        j.state=fresh.duplicate(true)
        var id:=route.get_slice(":",0)
        var step:=int(route.get_slice(":",1))
        var event:Dictionary=j.event(id)
        j.state.day=int(event.day)
        j.state.briefings={str(event.day):true}
        j.state.selected=id
        for p:String in event.get("after",[]):
            j.state.events[p].done=true
            j.state.events[p].step=j.event(p).steps.size()
        var mail:Dictionary=j.state.events[id]
        mail.collected=true
        mail.step=step
        if id=="cici_forward":mail.choices["1"]={"entry":2,"boundary":3,"door":2,"peeled":true}
        if id=="mayor":
            host._map()
            await settle(.3)
            verify(node("TraceLetter")==null,"missing inspection keeps the old save unexamined")
            host._close()
            await settle(.25)
        mail.choices["0"]={"seen":[0,1],"return_disposition":"signed_return"}
        verify(j.token()==route and c.has_mail_to_present(),"active letter "+route)
        host._map()
        await settle(.34)
        var trail:=node("LetterTrail") as Trail
        if not verify(is_instance_valid(trail),"trace available "+route):break
        count+=1
        var start:=node("TraceLetter").get_global_rect().get_center()
        _clean_map(route)
        verify(node("MapLetterLead")!=null,"keep the source text "+route)
        if id=="mayor":
            await shot("ready")
            verify(node("Map_bookstore").accessibility_description=="","no mark in the spoken description")
        if id in ["cici_forward","returned_mayor"]:await shot("ready-"+id)
        await pointer(start,"down")
        verify(trail.held,"pick up "+route)
        for key:String in Trail.SOUNDS:
            if id!="mayor" and key!=event.steps[step].place:continue
            var spot:=node("Map_"+key).get_global_rect().get_center()
            cues.clear()
            await pointer(spot,"move")
            await settle(.26)
            verify(trail.place==key and trail.moving,"preview "+key)
            verify(str(node("Map_"+key).accessibility_name) in trail.lift.accessibility_name,"the held envelope names the stop "+key)
            verify(c.current_hunch().is_empty() and j.token()==route,"preview never chooses "+key)
            if id=="mayor":
                verify(Trail.SOUNDS[key] in cues and trail.voice.stream!=null,"sound "+key)
                if key in ["community_center","residential"]:await shot(key)
            elif step==1 or id=="music_home":await shot("day-%s-%s"%[event.day,id])
        if count%2==0:
            await pointer(Vector2(447,622),"up")
            await settle(.3)
        else:
            await key(KEY_ESCAPE)
            if is_instance_valid(trail):
                verify(not trail.held and trail.letter.position.distance_to(trail.home)<1,"escape finishes the return "+route)
            await pointer(start,"up")
            # Releasing over the resting paper can raise it again for hover.
            # Leave its hit area before checking the unhovered resting pose.
            var leave:=InputEventMouseMotion.new()
            leave.position=root.get_final_transform()*Vector2(449,632)
            leave.global_position=leave.position
            Input.parse_input_event(leave)
            await settle(.16)
        if not verify(is_instance_valid(trail) and not trail.held and trail.letter.position.distance_to(trail.home)<1,"cancel on map "+route):break
        verify(c.current_hunch().is_empty() and j.token()==route,"no mark or progress on cancel")
        _clean_map("after cancel "+route)
        if id in ["mayor","cat_letter","anonymous","visible","music_home"]:await shot("clear-"+route.replace(":","-"))
        print("TRAIL ",event.day," ",route)
        if count==c.ROUND_LEADS.size():
            var destination:=node("Map_bookstore").get_global_rect().get_center()
            await pointer(start,"down")
            await pointer(destination,"move")
            await pointer(destination,"up")
            await wait_ready()
            verify(host.view=="world" and c.at("bookstore"),"visit another place without forced correction")
            await settle(.8)
            verify(j.load_journey() and c.current_hunch().is_empty() and j.token()==route,"travel does not write a guess")
            host._map()
            await settle(.32)
            _clean_map("after reopening")
            await shot("reopened")
            await click("ClosePaperMap")
            await wait_ready()
            break
        host._close()
        await settle(.2)
    verify(count==16,"all 16 map inquiries exercised")
    print("TRAILS ",checks," failures=",errors.size())
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func _clean_map(where:String)->void:
    verify(is_instance_valid(host.modal) and host.modal.name=="MapInspection" and node("ComparePrints")==null and node("StampBook")==null and node("RoundImprints")==null,"no extra map tools "+where)
    verify(node("MapHunch")==null and node("RoutePencil")==null and not host.modal.has_meta("pinning_hunch"),"no circle tool "+where)
    verify(root.find_child("LetterPencilMark",true,false)==null and not node("Map_bookstore").get_parent().has_signal("draw_route_ink"),"no automatic ink "+where)

func _check_history()->void:
    pass

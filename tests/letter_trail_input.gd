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
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.core.new_game()
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/trail.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await wait_ready()
    var fresh:Dictionary=j.state.duplicate(true)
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
            verify(node("TraceLetter")==null,"missing inspection does not invent a paw print")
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
        var matches:=0
        for key:String in Trail.PLACES:
            if trail.motif in Trail.PLACES[key]:matches+=1
        verify(matches>=2 and trail.motif in Trail.PLACES[event.steps[step].place],"multiple plausible stops "+route)
        verify(not trail.strip.get_global_rect().intersects(node("TraceLetter").get_global_rect()),"ink clear of letter "+route)
        if id=="mayor":await shot("ready")
        if id in ["cici_forward","returned_mayor"]:await shot("ready-"+id)
        await pointer(start,"down")
        verify(trail.held,"pick up "+route)
        for key:String in Trail.PLACES:
            if id!="mayor" and key!=event.steps[step].place:continue
            var spot:=node("Map_"+key).get_global_rect().get_center()
            cues.clear()
            await pointer(spot,"move")
            await settle(.26)
            verify(trail.place==key and trail.moving,"preview "+key)
            verify(trail.caption.get_minimum_size().x<=380,"short caption "+key)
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
            await pointer(start,"up")
        if not verify(is_instance_valid(trail) and not trail.held and trail.letter.position.distance_to(trail.home)<1,"cancel on map "+route):break
        verify(c.current_hunch().is_empty() and j.token()==route,"no mark or progress on cancel")
        print("TRAIL ",event.day," ",route," ",trail.motif," ",matches)
        if count==c.ROUND_LEADS.size():
            var destination:=node("Map_bookstore").get_global_rect().get_center()
            await pointer(start,"down")
            await pointer(destination,"move")
            await pointer(destination,"up")
            await wait_ready()
            verify(host.view=="world" and c.at("bookstore"),"visit another place without forced correction")
            await settle(.8)
            verify(j.load_journey() and c.current_hunch()=="bookstore" and j.token()==route,"only a pencil mark survives")
            break
        host._close()
        await settle(.2)
    verify(count==16,"all 16 map inquiries exercised")
    print("TRAILS ",checks," failures=",errors.size())
    host._close()
    await settle(.3)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

extends "res://tests/loft_bedtime_input.gd"
## Five street checkpoints, not a substitute for playing the story. Each run
## needs a fresh letter-office-qa profile because it tests the bookshop switch.
const LibraryProfile=preload("res://scripts/bookshop/profile.gd")

func run()->void:
    var args:=Array(OS.get_cmdline_user_args())
    if not OS.get_user_data_dir().contains("letter-office-qa") or not args.has("--final-save=user://qa/isolated/legacy.json") or not args.any(func(a:String):return a.begins_with("--qa-out=")):
        printerr("Street recognition requires an isolated profile, QA save and screenshot directory.")
        quit(2)
        return
    for suffix:String in ["",".bak",".tmp",".writing"]:
        if FileAccess.file_exists(LibraryProfile.PATH+suffix):
            printerr("Use a fresh QA directory without an existing library.")
            quit(2)
            return
    english=args.has("--english")
    DirAccess.make_dir_recursive_absolute(evidence)
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/isolated/street.json"
    if verify(j.new_journey(),"new isolated journey"):
        fresh=j.state.duplicate(true)
        await _visit(1,840,"community_center","community","mayor",1,-1)
        await _visit(2,815,"food_truck","chef","food_application",3,1)
        await _visit(3,900,"record_store","guitarist","theo",3,-1)
        await _visit(4,740,"bookstore","bookseller","maya_fracture",1,1)
        await _visit(5,990,"lookout","lookout","rae",2,-1)
        await _market()
    if not errors.is_empty():await shot("failure")
    print("STREET_RECOGNITION checks=",checks," failures=",errors.size()," errors=",errors)
    if errors.is_empty():host._close_window_after_save()
    else:
        host.sound.shutdown()
        host.queue_free()
        await process_frame
        await process_frame
        quit(1)

func _arrive(day:int,minute:int,place:String)->void:
    _day_state(day,true)
    host.campaign.journey.state.minute=minute
    host.core.state.day=day
    # The shop itself is an indoor location. Its threshold is on the postal street.
    host.core.state.location="post_office" if place=="bookstore" else place
    host._world(place)
    await wait_ready()

func _stand(x:float)->void:
    var road:Control=host._street_road
    host.walker.cancel()
    host.walker.foot=Vector2(x,872)
    host.walker.target=host.walker.foot
    road.camera_director.frame_foot(x,road.world.size.x,true)
    road.world.position.x=-road.camera_director.scroll

func _walk(x:float)->void:
    host.walker.walk_to(Vector2(x,872))
    var until:=Time.get_ticks_msec()+4300
    while host.walker.walking and Time.get_ticks_msec()<until:await process_frame
    verify(not host.walker.walking and absf(host.walker.foot.x-x)<2,"Anne reached her original destination")

func _visit(day:int,minute:int,place:String,id:String,event_id:String,index:int,side:int)->void:
    await _arrive(day,minute,place)
    var j=host.campaign.journey
    var actor:=node("Resident_"+id)
    var tag:="d%d-%s"%[day,id]
    if not verify(actor!=null and actor.is_visible_in_tree(),tag+" present on schedule"):return
    var pos:Vector2=actor.foot
    var art:TextureRect=actor.portrait
    var hit:=actor.get_node("TalkToChef") as Button
    var original:Transform2D=art.get_transform()
    var original_hit:=hit.get_rect()
    var original_kind:String=actor.conversation_kind
    var original_image:=art.texture
    var talk:Dictionary=j.event(event_id).steps[index]
    if not verify(talk.kind=="talk" and talk.speaker==host.campaign.ACTORS[id],tag+" real speaker"):return
    verify(not actor._familiar,tag+" day alone does not grant familiarity")
    if day==1:
        _stand(pos.x-460)
        await _walk(pos.x-325)
        verify(not actor._greeted,tag+" stranger walks by")
    # Only the actual saved answer matters. The inherited checkpoints set done
    # and step, but intentionally leave every conversation's choices empty.
    j.state.events[event_id].choices[str(index)]={"heard":true}
    host.campaign.refresh_street_residents()
    if not verify(actor._familiar,tag+" completed talk counts"):return
    _stand(pos.x+side*300)
    await settle(.1)
    verify(not actor._greeted,tag+" no gesture on landing")
    _stand(pos.x+side*460)
    await settle(.1)
    var before:Dictionary=j.state.duplicate(true)
    var profile:Vector4=actor.PASSING[id]
    host.walker.walk_to(Vector2(pos.x+side*178,872))
    var until:=Time.get_ticks_msec()+3600
    while host.walker.walking and actor._lean_time<profile.z and Time.get_ticks_msec()<until:await process_frame
    if not verify(actor._lean_side==side and actor._greeted,tag+" turns toward the approaching courier"):return
    verify(actor.foot==pos and art.get_transform()==original and art.texture==original_image,tag+" unmodified figure and street anchor")
    verify(hit.visible and hit.get_rect()==original_hit and actor.conversation_kind==original_kind,tag+" original invitation and target")
    _stand(host.walker.foot.x)
    await shot(tag+"-greeting")
    await settle(.78)
    verify(actor._lean_side==0 and art.get_transform()==original,tag+" comes to rest")
    if actor._contact:verify(is_zero_approx(actor._contact.rotation),tag+" shadow at rest")
    await shot(tag+"-rest")
    host.campaign.refresh_street_residents()
    var elapsed:float=actor._lean_time
    await _walk(pos.x+side*225)
    verify(actor._lean_side==0 and actor._lean_time==elapsed,tag+" no replay on refresh or another step")
    # The real walk from 460 to 225 crosses TownKeepsakeWalk's 200 px
    # threshold. Require its normal reward and no other state change.
    var expected:=before.duplicate(true)
    expected.heirloom={"words":["Wander"],"order":["Wander"],"open":false,"disc":false,
        "origins":{"Wander":{"source":"walk","day":day}}}
    verify(j.state==expected,tag+" only the earned Wander slip changes")
    verify(not is_instance_valid(host.modal),tag+" no new dialogue")
    if day==1:
        await click_at(hit.get_global_rect().get_center())
        verify(actor.conversation_requested and actor.bubble.is_visible_in_tree(),tag+" original click still offers the conversation")

func _market()->void:
    await _arrive(1,660,"grocery")
    var j=host.campaign.journey
    var ming:=node("Resident_grocer")
    if not verify(ming!=null and ming.is_visible_in_tree(),"Mingming is selling produce"):return
    var opening:Array=host.campaign._habit_words("grocer")
    if not verify(not opening.is_empty(),"morning remark available"):return
    var key:String=host.campaign._news_key("grocer",opening[0])
    j.state.heard_town_news={}
    j.state.heard_town_news[key]=true
    host.campaign.refresh_street_residents()
    verify(ming._familiar,"hearing ordinary street news counts")
    var x:float=ming.foot.x
    _stand(x+330)
    await _walk(x+438)
    verify(not ming._greeted,"walking away is not an approach")
    host.walker.walk_to(Vector2(x+240,872))
    var until:=Time.get_ticks_msec()+3600
    while host.walker.walking and not ming._greeted and Time.get_ticks_msec()<until:await process_frame
    verify(ming._lean_side==1,"market greeting from the right")
    host.walker.cancel()
    host.busy=true
    await settle(.08)
    verify(ming._lean_side==0,"the instant a scene takes over, the pose is clear")
    host.busy=false
    var lib:=LibraryProfile.new()
    if not verify(lib.store("settings","reduce",true),"opt out in isolated bookshop"):return
    host._world("grocery")
    await wait_ready()
    ming=node("Resident_grocer")
    _stand(x-405)
    await _walk(x-240)
    verify(not ming._greeted and j.state.heard_town_news.has(key),"reduced motion preserves the conversation without movement")
    await shot("market-reduced")
    verify(lib.store("settings","reduce",null),"restore isolated preference")

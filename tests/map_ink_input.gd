extends "res://tests/letter_trail_input.gd"
## Replayable input simulations using isolated saves, not a blind playthrough.
const Album = preload("res://scripts/campaign/round_imprints.gd")
var profile:=OS.get_environment("MAP_PROFILE")
var english:bool
var j
var initial:Dictionary
var sounds:Array[String]=[]

func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    if profile=="small":root.size=Vector2i(800,450)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.core.save_path="user://qa/ink-core.json"
    host.preferences.path="user://qa/ink-prefs.json"
    host.core.new_game()
    if profile=="silent":host.sound.set_muted(true)
    host.sound.cue_played.connect(func(cue:String,_file:String):sounds.append(cue))
    j=host.campaign.journey
    j.path="user://qa/ink.json"
    verify(j.new_journey(),"fresh start")
    j.state.intro_seen=true
    host._post_office_room(0)
    await wait_ready()
    initial=j.state.duplicate(true)
    verify(Album.earned(j).is_empty(),"no advance information")
    var prior:=OS.get_environment("MAP_PRIOR_QA")
    if not prior.is_empty():
        verify(DirAccess.copy_absolute(prior,j.path)==OK and j.load_journey(),"read a copy of completed playthrough")
        var actual:Dictionary=Album.earned(j)
        verify(j.state.finished and actual.size()==5 and actual[5]["anonymous:3"].place=="tarot_shop","loaded ending retains late deliveries")
        host._map()
        await settle(.3)
        if verify(node("Print_anonymous_3")!=null,"late blue cloth appears in the right chapter"):
            await click("Print_anonymous_3")
            await click("Map_tarot_shop")
            await settle(.28)
            verify(node("RoundImprints").solved.has("anonymous:3"),"postgame answer lands on the correct table")
            await shot("late-visit")
        host._close()
        await settle(.18)
    if profile=="chapters":
        if verify(not prior.is_empty(),"requires a five-day input save with late anonymous letters"):
            await _reopen_chapters()
    else:
        await _draw_route()
        await _album()
    print("INK_RESULT ",profile," ",root.size," en=",english," checks=",checks," failures=",errors.size())
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func _stage(token:String)->void:
    j.state=initial.duplicate(true)
    var id:=token.get_slice(":",0)
    var index:=int(token.get_slice(":",1))
    var event:Dictionary=j.event(id)
    j.state.day=int(event.day)
    j.state.briefings={str(event.day):true}
    j.state.selected=id
    for p:String in event.get("after",[]):
        j.state.events[p].done=true
        j.state.events[p].step=j.event(p).steps.size()
    var progress:Dictionary=j.state.events[id]
    progress.collected=true
    progress.step=index
    progress.choices["0"]={"seen":[0,1],"return_disposition":"signed_return"}
    if id=="cici_forward":progress.choices["1"]={"entry":2,"boundary":3,"door":2,"peeled":true}

func _loop(center:Vector2,r:Vector2,arc:=TAU)->void:
    var start:=center+r*Vector2.RIGHT
    await pointer(start,"down")
    for k in range(1,11):
        await pointer(center+r*Vector2.from_angle(k*.1*arc),"move")
    await pointer(center+r*Vector2.from_angle(arc),"up")
    await settle(.23)

func _draw_route()->void:
    var count:=0
    for token:String in Album.LABELS:
        _stage(token)
        host._map()
        await settle(.32)
        if not verify(node("RoutePencil")!=null and node("RoundImprints")==null,"only the held letter "+token):break
        await click("MapHunch")
        var target:String=j.current_step().place
        var center:=node("Map_"+target).get_global_rect().get_center()
        if count==0:
            await _loop(center,Vector2(50,45),PI)
            verify(host.campaign.current_hunch()=="" and host.modal.get_meta("pinning_hunch"),"open arc cannot travel or guess")
            var other:=node("Map_record_store").get_global_rect().get_center()
            await _loop((center+other)*.5,Vector2(158,79))
            verify(host.campaign.current_hunch()=="","two roofs need a clearer circle")
            await pointer(center,"down")
            await pointer(center+Vector2(38,40),"move")
            await key(KEY_ESCAPE)
            await pointer(center,"up")
            verify(node("RoutePencil")!=null and host.campaign.current_hunch()=="","Esc stops pencil only")
            await click("MapHunch")
        if count>0 and profile=="keys":
            node("Map_"+target).grab_focus()
            await key(KEY_ENTER)
        elif count>0 and profile=="tap":
            await click_at(center)
        else:
            await _loop(center,Vector2(54,42),-TAU if profile=="silent" else TAU)
        verify(host.campaign.current_hunch()==target and root.find_child("LetterPencilMark",true,false)!=null,"circle on "+token)
        verify(j.token()==token and host.view=="post_office_room" and Album.earned(j).is_empty(),"pin is not a completed visit "+token)
        if count==0:
            await shot("pencil")
            verify(j.load_journey() and host.campaign.current_hunch()==target,"circle survives reload")
            await click("MapHunch")
            await click_at(center)
            verify(host.campaign.current_hunch()=="" and root.find_child("LetterPencilMark",true,false)==null,"tap same roof erases")
            await click("MapHunch")
            await _loop(node("Map_market").get_global_rect().get_center(),Vector2(49,45))
            verify(host.campaign.current_hunch()=="market","a wrong idea is still allowed")
            if verify(j.submit(token,{"heard":true},target).is_empty(),"complete a marked conversation"):
                verify(Album.earned(j)[1][token].guess=="market","real committed stop and old guess kept separately")
        host._close()
        await settle(.2)
        count+=1
    verify(count==16,"all postal stops")

func _album()->void:
    # Reconstruct only committed visits for the layout matrix. Do not treat
    # choosing a first unsigned letter or assigning its address as a visit.
    j.state=initial.duplicate(true)
    j.state.day=5
    j.state.events.anonymous.choices["0"]={"first":3}
    verify(Album.earned(j).is_empty(),"opening the spread grants no prints")
    for token:String in Album.LABELS:
        var id:=token.get_slice(":",0)
        var index:=token.get_slice(":",1)
        var progress:Dictionary=j.state.events[id]
        var step:Dictionary=j.event(id).steps[int(index)]
        progress.choices[index]={"choice":step.correct} if step.kind=="sort" else {"heard":true}
        progress.step=int(index)+1
        progress.work[index]={"hypothesis":"residential" if id=="mayor" else j.event(id).steps[int(index)].place}
    j.state.task_marks={"3":["step:anonymous:3"]}
    var marks:Dictionary=Album.earned(j)
    verify(marks[3]["anonymous:3"].place=="community_center","Wednesday’s table")
    j.state.task_marks={"5":["step:anonymous:3"]}
    marks=Album.earned(j)
    verify(marks[5]["anonymous:3"].place=="tarot_shop" and not marks[3].has("anonymous:3"),"late visit belongs to the shop on day five")
    j.state.task_marks={"3":["step:anonymous:3"]}
    j.state.selected="last_letter"
    for p:String in j.event("last_letter").get("after",[]):j.state.events[p].done=true
    var before:Dictionary=j.state.duplicate(true)
    host._map()
    await settle(.42)
    var book:=node("RoundImprints") as Album
    if not verify(book!=null,"earned book appears between letters"):return
    var count:=0
    for d:int in [5,1,2,3,4]:
        if not verify(book.day==d,"turn to day "+str(d)):return
        verify(book.clue.get_minimum_size().y<=115,"prompt fits page "+str(d))
        await shot("sheet-"+str(d))
        for token:String in book.pages[d]:
            var handle:="Print_"+token.replace(":","_")
            var target:String=book.pages[d][token].place
            var center:=node("Map_"+target).get_global_rect().get_center()
            var source:=node(handle).get_global_rect().get_center()
            var label:=node(handle+"_Name") as Label
            verify(label.get_line_count()==1 and node(handle).get_global_rect().grow(1).encloses(label.get_global_rect()),"label "+token)
            if count==0:
                await click(handle)
                await key(KEY_ESCAPE)
                verify(is_instance_valid(book) and book.picked.is_empty(),"cancel a print without folding the map")
                await click(handle)
                await click("Map_residential")
                verify(book.failed.has(token) and book.solved.is_empty() and host.view=="post_office_room","miss gives a clue, never travels")
                await shot("retry")
            sounds.clear()
            var mode:int={"tap":2,"keys":1,"drag":0}.get(profile,count%3)
            if mode==0:
                await pointer(source,"down")
                var motion:=InputEventMouseMotion.new()
                motion.position=root.get_final_transform()*(source+Vector2(32,3))
                motion.global_position=motion.position
                motion.button_mask=MOUSE_BUTTON_MASK_LEFT
                motion.relative=Vector2(32,3)
                Input.parse_input_event(motion)
                await process_frame
                await process_frame
                verify(book.dragging,"drag began "+token)
                await pointer(center,"move")
                await pointer(center,"up")
            elif mode==1:
                node(handle).grab_focus()
                await key(KEY_ENTER)
                node("Map_"+target).grab_focus()
                await key(KEY_ENTER)
            else:
                await click(handle)
                await click_at(center)
            await settle(.33)
            if not verify(is_instance_valid(book) and book.solved.has(token),"print lands "+token):
                await shot("failed")
                return
            verify(book.slip.get_global_rect().encloses(book.clue.get_global_rect()),"clue contained "+token)
            if profile=="silent":
                verify("stamp" not in sounds and Trail.SOUNDS[target] not in sounds,"muted clue and stamp "+token)
            else:
                verify("stamp" in sounds and Trail.SOUNDS[target] in sounds,"audible clue then stamp "+token+" "+str(sounds))
            verify(book.clue.get_line_count()<=4 and book.clue.get_minimum_size().y<=116,"answer fits paper "+token)
            if token in ["mayor:1","anonymous:3","music_home:2"]:await shot("placed-"+handle)
            count+=1
        if d!=4:await click("TurnPostmarks")
    verify(count==16 and j.state==before,"replay all stamps without rewriting a letter")
    await click("ClosePaperMap")
    await wait_ready()
    verify(host.modal==null,"return to the street")
    host._map()
    await settle(.28)
    verify(node("RoundImprints")!=null and node("RoundImprints").solved.is_empty(),"fresh replay on next map")
    await click("Map_bookstore")
    await wait_ready()
    verify(host.view=="world" and host.campaign.at("bookstore"),"regular map still travels")

# Load the five actual chapters in non-chronological order. No event injection.
func _reopen_chapters()->void:
    var itinerary:={
        1:{"mayor:1":"community_center","offer:1":"residential"},
        2:{"returned_mayor:1":"community_center","cat_letter:1":"residential","food_application:1":"market"},
        3:{"war_letter:2":"chess_stall","cici_forward:2":"community_center","blank:1":"bus_stop"},
        4:{"old_quarrel:1":"chess_stall","visible:1":"community_center","solmere:1":"community_center","rae:1":"lookout"},
        5:{"music_home:2":"chess_stall","anonymous:1":"lookout","anonymous:2":"food_truck","anonymous:3":"tarot_shop"}
    }
    for d:int in [4,1,3,2,5]:
        if not verify(j.select_chapter(d) and j.load_journey() and j.state.day==d,"reload chapter "+str(d)):return
        var before:Dictionary=j.state.duplicate(true)
        host._map()
        await settle(.42)
        var book:=node("RoundImprints") as Album
        if not verify(book!=null and book.day==d and book.pages.size()==d,"no later visits in chapter "+str(d)):return
        for past:int in book.pages:
            verify(book.pages[past].size()==itinerary[past].size(),"only completed visits in chapter "+str(past))
            for token:String in itinerary[past]:
                verify(book.pages[past].get(token,{}).get("place","")==itinerary[past][token],"place in saved route "+token)
        for token:String in itinerary[d]:
            var handle:="Print_"+token.replace(":","_")
            if token=="mayor:1":
                # Navigate from the building to the margin and back without
                # granting the stamp focus programmatically.
                if not await _tab_to(handle):return
                await key(KEY_ENTER)
                if not verify(book.picked==token,"Tab and Enter pick the first stamp"):return
                if not await _tab_to("Map_community_center"):return
                await key(KEY_ENTER)
            else:
                if not await click(handle):return
                if not await click("Map_"+itinerary[d][token]):return
            await settle(.3)
            if not verify(is_instance_valid(book) and book.solved.has(token),"replay from chapter "+token):return
        await shot("recalled-"+str(d))
        await click("ClosePaperMap")
        await wait_ready()
        verify(j.state==before,"reading a past route leaves its checkpoint alone "+str(d))
        print("INK_CHAPTER ",d," prints=",itinerary[d].size())

func _tab_to(control:String)->bool:
    for attempt in 36:
        var target:=node(control)
        if is_instance_valid(target) and target.has_focus():return true
        await key(KEY_TAB)
    return verify(false,"reach "+control+" with Tab")

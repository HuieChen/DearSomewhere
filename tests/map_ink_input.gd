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
            var late:=node("RoundImprints") as Album
            verify(not ("糖" in late.clue.text or "sugar" in late.clue.text),"a late visit does not invent the optional tea conversation")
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
        var target:String=j.current_step().place
        var center:=node("Map_"+target).get_global_rect().get_center()
        var trail:=node("LetterTrail") as Trail
        if not verify(trail!=null and node("ComparePrints")!=null,"comparison on "+token):return
        var before:Dictionary=j.state.duplicate(true)
        if profile=="keys":
            if count==0:
                if not await _tab_to("ComparePrints"):return
            else:trail.compare.grab_focus()
            await key(KEY_ENTER)
        else:await click("ComparePrints")
        var matches:=0
        for place:String in Trail.PLACES:
            var same:bool=trail.motif in Trail.PLACES[place]
            if same:matches+=1
            verify(trail.impressions.has(place)==same,"only visible symbols "+token+" "+place)
        verify(matches>=2 and trail.impressions.has(target) and j.state==before,"no answer or auto travel "+token)
        await settle(.21)
        if DisplayServer.get_name()!="headless":
            await RenderingServer.frame_post_draw
            var frame:=root.get_texture().get_image()
            for name:String in trail.impressions:
                verify(_print_visible(frame,name),"visible stamp on "+name+" / "+token)
        if token in ["mayor:1","war_letter:2","anonymous:3","visible:1","music_home:2"]:
            await shot("matches-"+token.replace(":","-"))
        if profile=="keys":await key(KEY_ENTER)
        else:await click("ComparePrints")
        verify(trail.impressions.is_empty() and not trail.comparing,"put comparison away "+token)
        if count==0:
            if profile=="tap":
                if not await _tab_to("ComparePrints"):return
                await key(KEY_ENTER)
                verify(trail.comparing,"keyboard can bring the matching marks back")
                await key(KEY_ENTER)
                verify(not trail.comparing,"keyboard can hide matching marks again")
                host.sound.set_muted(true)
                sounds.clear()
            var home:=trail.lift.get_global_rect().get_center()
            await pointer(home,"down")
            for candidate:String in ["residential","record_store","market"]:
                await pointer(node("Map_"+candidate).get_global_rect().get_center(),"move")
                await settle(.33)
            await pointer(Vector2(444,610),"up")
            await settle(.34)
            verify(trail.impressions.size()==2 and trail.impressions.has("market") and trail.impressions.has("residential"),"compare two roofs without a third, even muted")
            verify(host.view=="post_office_room" and j.state==before,"comparison is not a guess")
            await shot("sweep")
            if profile=="tap":
                verify("cat" not in sounds and "birds" not in sounds,"the two roof marks appear without audio")
                host.sound.set_muted(false)
        await click("MapHunch")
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

func _drag_print(book:Album,source:Vector2,center:Vector2)->void:
    await pointer(source,"down")
    var motion:=InputEventMouseMotion.new()
    motion.position=root.get_final_transform()*(source+Vector2(32,3))
    motion.global_position=motion.position
    motion.button_mask=MOUSE_BUTTON_MASK_LEFT
    motion.relative=Vector2(32,3)
    Input.parse_input_event(motion)
    await process_frame
    await process_frame
    verify(book.dragging,"drag began "+book.picked)
    await pointer(center,"move")
    await pointer(center,"up")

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
                verify(book.picked==token,"miss keeps the print in hand")
                await click("Map_"+target)
                if not verify(is_instance_valid(book) and book.solved.get(token)==target and host.view=="post_office_room","second click retries without leaving town"):return
                await click(handle)
                await click("Map_residential")
                await key(KEY_ESCAPE)
                verify(book.picked.is_empty() and book.solved.get(token)==target,"Esc after a miss retains the first print")
                if profile in ["drag","tap"]:
                    var wrong:=node("Map_residential").get_global_rect().get_center()
                    await _drag_print(book,source,wrong)
                    if not verify(book.retrying and not book.dragging and book.picked==token,"miss by drag can retry immediately"):return
                    await click_at(Vector2(444,610))
                    if not verify(book.picked.is_empty() and host.view=="post_office_room","tap blank clears a missed stamp"):return
                    await _drag_print(book,source,wrong)
                    for down:bool in [true,false]:
                        var button:=InputEventMouseButton.new()
                        button.button_index=MOUSE_BUTTON_RIGHT
                        button.position=root.get_final_transform()*wrong
                        button.global_position=button.position
                        button.pressed=down
                        Input.parse_input_event(button)
                        await process_frame
                    if not verify(is_instance_valid(book) and book.picked.is_empty() and book.solved.has(token),"right click returns stamp, keeps the day's ink"):return
                    await _drag_print(book,source,wrong)
                    await click_at(center)
                    if not verify(is_instance_valid(book) and book.picked.is_empty() and not book.retrying and book.solved.get(token)==target,"drag miss followed by single tap"):return
            sounds.clear()
            var mode:int={"tap":2,"keys":1,"drag":0}.get(profile,count%3)
            if mode==0:
                await _drag_print(book,source,center)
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
            if token=="anonymous:3":
                var words:="I recognised the blue cloth." if english else "我认得那块蓝布。"
                verify(words in book.clue.text,"only the shared sight of the cloth in the memory")
            if token in ["mayor:1","anonymous:3","music_home:2"]:await shot("placed-"+handle)
            count+=1
        for previous:String in book.pages[d]:
            verify(book.solved.get(previous)==book.pages[d][previous].place,"all marks stay on their own roofs "+previous)
        if d in [3,4]:await shot("page-complete-"+str(d))
        if d!=4:await click("TurnPostmarks")
    verify(count==16 and j.state==before,"replay all stamps without rewriting a letter")
    await click("ClosePaperMap")
    await wait_ready()
    verify(host.modal==null,"return to the street")
    host._map()
    await settle(.28)
    verify(node("RoundImprints")!=null and node("RoundImprints").solved.is_empty(),"fresh replay on next map")
    if profile=="tap":
        host._close()
        await settle(.26)
        host.preferences.values.language="zh" if english else "en"
        host._map()
        await settle(.34)
        var reopened:=node("RoundImprints") as Album
        if not verify(is_instance_valid(reopened),"reread stamps in the other language"):return
        for turn in 3:await click("TurnPostmarks")
        if not verify(reopened.day==3,"find the table in the Wednesday chapter"):return
        await click("Print_anonymous_3")
        await click("Map_community_center")
        await settle(.32)
        var translated:="我认得那块蓝布。" if english else "I recognised the blue cloth."
        verify(translated in reopened.clue.text and reopened.clue.get_minimum_size().y<=116,"blue cloth after changing language")
        verify(j.state==before,"language change and another stamp leave actual visits alone")
        await shot("blue-cloth-other-language")
        host.preferences.values.language="en" if english else "zh"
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

# Check the actual paper and ink in the rendered scene. A collection can be
# correct while the visual animation never starts on a tap-only route.
func _print_visible(frame:Image,place:String)->bool:
    var roof:=node("Map_"+place).get_global_rect()
    var center:=roof.position+roof.size*Vector2(.76,.77)
    if place in ["lookout","post_office"]:center.x-=roof.size.x*.5
    var scale_factor:=frame.get_width()/1600.0
    var point:=Vector2i(center*scale_factor)
    var r:=roundi(23*scale_factor)
    var paper:=0
    var ink:=0
    for dx in range(-r,r):
        for dy in range(-r,r):
            if dx*dx+dy*dy>r*r:continue
            var pixel:=frame.get_pixelv(point+Vector2i(dx,dy))
            if _near(pixel,Color("faebce")):paper+=1
            if _near(pixel,Trail.INK) or _near(pixel,Trail.RED):ink+=1
    return paper>r*r*.45 and ink>r*r*.04

func _near(pixel:Color,ref:Color)->bool:
    return absf(pixel.r-ref.r)<.075 and absf(pixel.g-ref.g)<.075 and absf(pixel.b-ref.b)<.075

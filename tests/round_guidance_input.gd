extends "res://tests/five_day_playthrough.gd"
## Simulated player actions in an isolated, running game. Check the visible HUD,
## not just the text builder, after crossing rooms without a scene reload.
var fresh:Dictionary

func setup_step(id:String,index:int,collected:bool=true)->void:
    var j=host.campaign.journey
    j.state=fresh.duplicate(true)
    var event:Dictionary=j.event(id)
    j.state.day=int(event.day)
    host.core.state.day=int(event.day)
    j.state.selected=id
    j.state.briefings={str(int(event.day)):true}
    for dependency:String in event.get("after",[]):j.state.events[dependency].done=true
    j.state.events[id].collected=collected
    j.state.events[id].step=index
    if id=="maya_truth" and index==1:
        # Only the post-reading interview uses the ordinary numeric token.
        j.state.flags.maya_letter_permission=true
        j.state.flags.maya_letter_read=true
    verify(j.token()==id+":"+str(index),"fixture "+id)

func check_slip(id:String,zh:String,en:String)->void:
    var c=host.campaign
    var slip=node("OpenTasks")
    if not verify(is_instance_valid(slip) and slip.is_visible_in_tree(),"visible slip at "+id):return
    var cue:String=slip.get_meta("current_task","")
    var ink:=""
    for line:Label in slip.rows:ink+=line.text
    print("GUIDE ",id," ",cue," / ",ink," / ",c._task_summary())
    verify(cue==c._task_summary() and cue==slip.accessibility_description,"same current task after "+id)
    verify(host._tr(zh,en).to_lower() in cue.to_lower(),"next action at "+id)
    verify(not ink.strip_edges().is_empty(),"folded slip has ink "+id)
    await shot(id)

func switch_room(right:bool)->void:
    var before:Dictionary=host.campaign.journey.state.duplicate(true)
    if not await click("ToWorkroom" if right else "ToCounter"):return
    await settle(.92)
    verify(host.post_office_room_index==int(right),"physical room switch")
    verify(before==host.campaign.journey.state,"room switch does not advance or record a clue")

func cross_fountain()->void:
    # A new player scanning across the fountain must still be able to
    # select the community centre, even while its neighbour's label is up.
    setup_step("mayor",1)
    await key(KEY_M)
    var fountain:=node("Map_statue") as Button
    var centre:=node("Map_community_center") as Button
    if not verify(fountain!=null and centre!=null,"street map with civic mail"):return
    var move:=InputEventMouseMotion.new()
    move.position=root.get_final_transform()*fountain.get_global_rect().get_center()
    move.global_position=move.position
    Input.parse_input_event(move)
    await settle(.3)
    var caption:=node("DestinationNameHit") as Button
    var roof:=centre.get_global_rect().get_center()
    var area:=caption.get_global_rect()
    print("CROSSING ",area," centre ",roof," resolves ",fountain.get_parent()._hotspot_at(roof).name)
    verify(caption.is_visible_in_tree() and fountain.get_parent()._hotspot_at(area.get_center())==fountain,"fountain label is a real target")
    verify(not area.grow(12).has_point(roof),"leave the community centre clear")
    verify(fountain.get_parent()._hotspot_at(roof)==centre,"hover crosses from fountain to community centre")
    await shot("fountain-to-centre")
    await click_at(roof)
    await wait_ready()
    verify(host.campaign.at("community_center"),"community centre receives the first click")
    await shot("centre-arrival")

func check_pointer(recipient:Control,point:Vector2)->void:
    var motion:=InputEventMouseMotion.new()
    motion.position=root.get_final_transform()*point
    motion.global_position=motion.position
    Input.parse_input_event(motion)
    await process_frame
    await process_frame
    verify(root.gui_get_hovered_control()==recipient,"pointer reaches "+str(recipient.name)+" at "+str(point))

func check_local_hints()->void:
    var c=host.campaign
    var locale:String=host.preferences.values.language
    for token:String in c.AT_THE_STOP:
        setup_step(token.get_slice(":",0),int(token.get_slice(":",1)))
        var place:String=c.journey.current_step().place
        var before:String=c._short_task(c._task_summary())
        var next_stop:String=c.ROUND_LEADS[token][2+int(locale=="en")]
        var state:Dictionary=c.journey.state.duplicate(true)
        host.core.state.location=place
        host._world(place)
        await wait_ready()
        var here:String=c.route_suggestion()
        verify(c.at(place) and here!=next_stop and not here.is_empty(),"arrival changes only the optional lead "+token)
        verify(c.TaskSlip._row_text(here,locale).size()==1,"local answer stays on the same ruling "+token)
        verify(before==c._short_task(c._task_summary()),"walking past a door does not give the game away "+token)
        if token=="old_quarrel:1":
            if await click("OpenTasks"):
                await settle(.32)
                if await click("AskForDirection"):
                    await settle(.34)
                    verify(node("PendingTask1").text==here,"the chess stall clue stays local")
                    await shot("at-the-board")
                await key(KEY_ESCAPE)
        verify(state==c.journey.state,"arrival gives no question, delivery or evidence credit "+token)

func check_flyer()->void:
    setup_step("offer",1)
    var c=host.campaign
    var cook:String=host._tr("咸鱼","Xianyu")
    var truck:String=host._tr("餐车","food truck")
    verify(truck in c.route_suggestion(),"a newcomer can still ask at the truck")
    for stop:String in ["food_truck","residential"]:
        host.core.state.location=stop
        host._world(stop)
        await wait_ready()
        var before:Dictionary=c.journey.state.duplicate(true)
        if not await click("OpenTasks"):return
        await settle(.35)
        if not await click("AskForDirection"):return
        await settle(.33)
        var hint:Label=node("PendingTask1")
        if verify(hint!=null,"local flyer clue at "+stop):
            verify(c.at(stop) and hint.text==c.route_suggestion() and truck not in hint.text,"no detour "+stop)
            verify((cook in hint.text)==(stop=="food_truck") and host._tr("晓六","Saturday") not in hint.text,"no answer on paper "+stop)
        await shot("flyer-"+stop)
        await key(KEY_ESCAPE)
        verify(before==c.journey.state,"asking does not deliver the flyer "+stop)
    setup_step("cat_letter",1)
    verify(c.route_suggestion().is_empty() and host._tr("闹闹","Naonao") in c._task_summary(),"only one local handoff to Naonao")

func check_handoffs()->void:
    var c=host.campaign
    var j=c.journey
    for item:Array in [
        ["mayor",4,"community_center","骨头","bone"],
        ["radio",3,"chess_stall","交给","Give"],
        ["dog_gift",4,"community_center","寄件号","tracking ID"],
        ["music_home",2,"chess_stall","贺卡","card"],
        ["performance",0,"lookout","录音","recording"]]:
        setup_step(item[0],item[1])
        if item[0]=="music_home":j.state.events.music_home.choices["0"]={"heard":true}
        var destination:String=c.map_letter_note()
        host.core.state.location=item[2]
        host._world(item[2])
        await wait_ready()
        var tag:String="handoff-"+item[0]
        await check_slip(tag,item[3],item[4])
        var local:String=c._task_summary()
        verify(local!=destination and c._short_task(local)==local,"on arrival, no trip back to the same stop "+tag)
        if item[0]=="mayor":
            j.state.flags.mayor_bone_given=true
            var resume:String=c._task_summary()
            verify(host._tr("签收","signature") in resume and host._tr("骨头","bone") not in resume,"after a bone only the signature is pending")
    setup_step("dog_gift",2)
    host.core.state.location="community_center"
    host._world("community_center")
    await wait_ready()
    await check_slip("gift-next","装礼盒","Pack")
    verify(host._tr("邮局","post office") in c._task_summary(),"gift has an action and a destination")

func check_theo_return()->void:
    # Stage the interruption at the shop. Commit the photograph through
    # the normal save path, then come back to the street with that save.
    setup_step("theo",4)
    # A disk save requires finished prerequisites to be past the last step.
    for dependency:String in host.campaign.journey.event("theo").get("after",[]):
        host.campaign.journey.state.events[dependency].step=host.campaign.journey.event(dependency).steps.size()
    var c=host.campaign
    var j=c.journey
    var photo:String=host._tr("照片","photo")
    verify(photo in c.map_letter_note() and not j.state.evidence.has("theo_photo"),"the original photo invitation")
    var error:String=j.submit("theo:4",{"heard":true},"record_store")
    if not verify(error.is_empty() and j.load_journey() and j.token()=="theo:5" and j.state.evidence.has("theo_photo"),"return after taking the photo "+error):return
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    await settle(.45)
    var task:String=c.map_letter_note()
    verify("Theo" in task and host._tr("唱片店","record shop") in task and photo not in task,"stop asking for a photo already in the bag")
    await check_slip("after-theo","唱片店","record shop")
    if await click("OpenTasks"):
        await settle(.33)
        var row:=node("CurrentTask") as Label
        verify(row!=null and row.text==task,"task paper points back to Theo")
        await shot("theo-return-slip")
        if await click("TasksToMap"):
            await settle(.55)
            var lead:=node("MapLetterLead") as Label
            verify(lead!=null and lead.text==task,"the same errand on the map")
            await shot("theo-return-map")
            await key(KEY_ESCAPE)
        if is_instance_valid(host.modal):await key(KEY_ESCAPE)
        await wait_ready()
    verify(j.token()=="theo:5" and j.state.evidence.has("theo_photo"),"asking never repeats the handoff")

func check_short_routes()->void:
    var preview=node("OpenTasks")
    var campaign=host.campaign
    for item in [["cat_letter",5,"闹闹","Naonao"],["food_application",3,"餐车","Food truck"],
            ["theo",1,"北岸","North Shore"],["radio",1,"17","17"],["dog_gift",4,"寄件号","Tracking ID"],
            ["music_home",1,"贺卡","musical"],["cover_letter",3,"晓六","Saturday"],["maya_truth",1,"书店","Bookshop"]]:
        setup_step(item[0],item[1])
        var note:String=campaign.map_letter_note()
        var folded:String=campaign._short_task(note)
        preview._print(folded,false)
        var visible_ink:=""
        for line:Label in preview.rows:visible_ink+=line.text
        verify(host._tr(item[2],item[3]) in visible_ink and "…" not in visible_ink,"readable destination / action "+item[0]+" "+visible_ink)
        verify(campaign.map_letter_note()==note,"the longer account survives on the map "+item[0])

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/wayfinding.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    setup_step("grandmother",1,false)
    host._post_office_room(0)
    await wait_ready()
    await check_slip("first-mail","绳扣","string")
    await switch_room(true)
    await check_slip("wrong-room","左","left")
    if await click("OpenTasks"):
        await settle(.35)
        await shot("wrong-room-open")
        var before:Dictionary=j.state.duplicate(true)
        if await click("TasksToRoom"):
            await settle(.95)
            verify(host.post_office_room_index==0 and not is_instance_valid(host.modal),"wrong turn shortcut returns to the live counter")
            verify(before==j.state,"shortcut cannot pick mail up")
        else:
            await key(KEY_ESCAPE)
            await switch_room(false)
    await check_slip("first-return","绳扣","string")
    setup_step("offer",0,false)
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    await check_slip("uncollected","红纸","red flyer")
    verify(host._tr("右下角","bottom right") not in host.campaign.map_letter_note(),"no coordinates for an uncollected flyer")
    await cross_fountain()
    await check_local_hints()
    await check_flyer()
    await check_handoffs()
    await check_theo_return()
    setup_step("food_application",2)
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    verify(is_instance_valid(node("StashAtTree")),"physical carton is available")
    await check_slip("chess","薯条盒","carton")
    var glance:String=host.campaign._short_task(host.campaign._task_summary())
    verify(host._tr("地上","fell") in glance and host._tr("薯条盒","carton") not in glance,"point to the ground, keep the object for the expanded slip")
    for index in 3:
        setup_step("maya_fracture" if index==0 else "maya_truth",index)
        host._shop_room("bookstore")
        await wait_ready()
        if index==0:await check_slip("programme","节目单","programme")
        else:await shot("interview-"+str(index))
        var action:=node("CampaignInteract") as Button
        if not verify(is_instance_valid(action) and action.is_visible_in_tree(),"visible story action "+str(index)):continue
        var face:Font=action.get_theme_font("font")
        var extent:float=face.get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,action.get_theme_font_size("font_size")).x
        verify(extent+action.get_theme_stylebox("normal").get_minimum_size().x<=action.size.x,"full bookshop action fits")
        var area:=action.get_global_rect().grow(3)
        for id in ["BookshopPress","ShopGuide","BookshopCat","TalkToMaya"]:
            var other:=node(id)
            if verify(is_instance_valid(other),"bookshop still has "+id):
                verify(not area.intersects(other.get_global_rect()),"mail action clears "+id+" at "+str(index))
        # Deferred shelf ordering can steal a click even with a fully visible label.
        var slip:=action.get_global_rect()
        var radius:=slip.size*.5-Vector2(10,10)
        for side:Vector2 in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
            await check_pointer(action,slip.get_center()+side*radius)
        var shelf:=node("BookshopPress")
        if is_instance_valid(shelf):await check_pointer(shelf,shelf.get_global_rect().get_center())
    setup_step("war_letter",0,false)
    host._post_office_room(0)
    await wait_ready()
    if await click("OpenTasks"):
        await settle(.35)
        var early:String=preload("res://data/campaign/inspection_pages.json").data["war_letter:0"].question[int(host.preferences.values.language=="en")]
        for line in host.modal.find_children("*","Label",true,false):
            verify(early not in line.text,"keep the address check on the closed envelope")
        await shot("address-first")
        await key(KEY_ESCAPE)
        await wait_ready()
    setup_step("war_letter",1)
    host._post_office_room(0)
    await wait_ready()
    await check_slip("open-irene","拆开艾琳的信","Open Irene")
    setup_step("radio",1)
    host._post_office_room(0)
    await wait_ready()
    await check_slip("radio","寄件","sender")
    await switch_room(true)
    await check_slip("radio-right","左","left")
    await switch_room(false)
    await check_slip("radio-return","寄件","sender")
    setup_step("music_home",0,false)
    host._post_office_room(0)
    await wait_ready()
    await check_slip("lookout-before-card","观景台","lookout")
    await switch_room(true)
    await check_slip("lookout-not-counter","观景台","lookout")
    verify(host.campaign.task_room()==-1,"never offer the absent card at the counter")
    setup_step("somewhere",0)
    preload("res://tests/after_case_fixture.gd").ready_for_draft(host.campaign.journey)
    host._post_office_room(0)
    await wait_ready()
    await check_slip("final-left","右","right")
    if await click("OpenTasks"):
        await settle(.35)
        await shot("final-tray-direction")
        if await click("TasksToRoom"):await settle(.95)
        verify(host.post_office_room_index==1 and not is_instance_valid(host.modal),"tray shortcut does not open or write the final letter")
    await check_slip("final-desk","窗下","window")
    await switch_room(false)
    await check_slip("final-back","右","right")
    host._shop_room("record_store")
    await wait_ready()
    check_short_routes()
    host.sound.shutdown()
    await settle(.35)
    host.queue_free()
    await process_frame
    await process_frame
    print("WAYFINDING ",checks," errors ",errors)
    quit(0 if errors.is_empty() else 1)

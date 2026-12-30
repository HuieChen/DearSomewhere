extends "res://tests/resident_detours.gd"
## Deliberately dismiss each visit. Enter through the resident again, not the task slip.

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/resident-priority-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path=folder+"campaign.json"
    await start_route("mayor",2,1)
    for day in range(1,6):
        if day>1:await start_route(["","","returned_mayor","war_letter","maya_truth","dog_gift"][day],0,day)
        await settle(.6)
        if day==1:await shot("counter")
        await click("ToWorkroom")
        await settle(1.1)
        verify(host.post_office_room_index==1,"day %d reaches workroom"%day)
        if day==1:await shot("workroom")
        await click("ToCounter")
        await settle(1.0)
        verify(host.post_office_room_index==0,"day %d returns to the counter"%day)
    await start_route("mayor",1,1)
    await visit("community_center")
    host.campaign.intercept_actor("community",true)
    if await show_carried_letter():
        await settle(.45)
        verify(node("ReadDialogue")!=null,"cici starts the required visit")
        await key(KEY_ESCAPE)
        await settle(.4)
        verify(journey.token()=="mayor:1","closing cici does not sign for the letter")
        await visit("food_truck")
        host._chef_conversation(0,true,true)
        await settle(.45)
        verify(is_instance_valid(host.modal) and not host.modal.has_meta("favour_page"),"no cooking detour while cici is still waiting")
    await start_route("mayor",2,1)
    await visit("food_truck")
    host._chef_conversation(0,true,true)
    await settle()
    await shot("before-photo")
    verify(is_instance_valid(host.modal) and not host.modal.has_meta("favour_page"),"no cooking pitch during the handoff from cici")
    host._close()
    await start_route("mayor",3,1)
    await visit("food_truck")
    await click("Enter_food_truck")
    await settle(.4)
    if verify(node("BuyBones")!=null,"window serves the order"):
        await click("CloseBoneTrade")
        await settle()
        await key(KEY_E)
        verify(node("BuyBones")!=null,"E reopens the order")
        await key(KEY_ESCAPE)
        await settle()
        verify(journey.token()=="mayor:3" and journey.bone_count()==0 and not is_instance_valid(host.modal),"no payment on cancellation")
        verify(journey.save() and journey.load_journey(),"reload the order")
        host._chef_conversation(0,true,true)
        await settle()
        await shot("order")
        if verify(node("BuyBones")!=null,"chef resumes purchase after reload"):
            await click("BuyBones")
            await settle(.5)
            verify(journey.bone_count()==1 and journey.token()=="mayor:4","commit once")
            host._chef_conversation(0,true,true)
            await settle()
            verify(is_instance_valid(host.modal) and host.modal.has_meta("favour_page"),"kitchen invitation returns after purchase")
    for entry:Array in [
        ["mayor",2,"community"],["mayor",4,"community"],["xanni",1,"record_clerk"],
        ["returned_mayor",2,"community"],["tarot_damage",0,"TarotGuest"],["tarot_damage",1,"TarotGuest"],
        ["recipe",0,"chef"],["recipe",3,"chef"],
        ["maya_fracture",0,"bookseller"],["war_letter",2,"resident"],
        ["visible",1,"community"],["radio",0,"resident"],["radio",3,"resident"],
        ["maya_truth",1,"bookseller"],["maya_truth",2,"bookseller"],["rae",1,"lookout"],
        ["dog_gift",1,"community"],["performance",1,"lookout"]
    ]:
        await reenter(entry[0],entry[1],entry[2])
    await start_route("radio",1,4)
    journey.state.minute=1185
    host.core.state.minute=1185
    await visit("chess_stall")
    await click("ChessConversation")
    await settle(.8)
    verify(node("ReadDialogue")!=null and node("ChessInvitation")==null and journey.token()=="radio:1","Arthur waits for his radio")
    await shot("radio-request")
    await start_route("maya_truth",1,4)
    journey.state.flags.maya_letter_permission=true
    await visit("bookstore")
    await click("ShopConversation")
    await settle(.45)
    verify(node("ReadDialogue")!=null and journey.token()=="maya_truth:letter" and not journey.state.flags.get("maya_letter_read",false),"Maya waits for Anne to read the letter at the desk")
    await shot("maya-request")
    print("STORY_PRIORITY ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func visit(place:String)->void:
    host.core.state.location=host.campaign._district(place)
    if place in host.SHOP_INTERIORS:host._shop_room(place)
    else:host._world(place)
    await wait_ready()
    verify(host.campaign.at(place),"arrived at "+place)

func reenter(id:String,step:int,actor:String)->void:
    var day:=int(journey.event(id).day)
    await start_route(id,step,day)
    if actor=="lookout":
        journey.state.minute=990
        host.core.state.minute=990
    if id=="maya_truth":
        journey.state.flags.maya_letter_permission=true
        journey.state.flags.maya_letter_read=true
    var expected:=id+":"+str(step)
    if not verify(journey.token()==expected,"active step "+expected+" got "+journey.token()):return
    var current:Dictionary=journey.current_step()
    await visit(current.place)
    for attempt in 2:
        if current.place in host.SHOP_INTERIORS:
            await click("ShopConversation" if attempt==0 else ("TalkToMaya" if actor=="bookseller" else "TalkToShopKeeper"))
        elif actor=="resident":
            host._street_road.world.get_node("ChessVisitor").invite()
        elif actor=="chef":
            if attempt==0:await click("Enter_food_truck")
            else:host._chef_conversation(0,true,true)
        else:
            host.campaign.intercept_actor(actor,true)
        await settle(.45)
        var panel:String=host.modal.name if is_instance_valid(host.modal) else "-"
        var ok:=panel=="CampaignPaper" or panel=="CampaignBoneTrade"
        if current.kind=="talk":
            ok=(node("ReadDialogue")!=null or node("PresentEnvelope")!=null or node("TalkPrompt")!=null) and panel!="ChessInvitation" and not host.modal.has_meta("favour_page")
        if expected=="radio:3":ok=panel=="CampaignConversation"
        if id=="recipe":
            ok=ok and panel=="CampaignConversation" and not journey.state.evidence.has("food_truck_photo")
        print("RESUME ",expected," ",attempt," ",panel," ",journey.token())
        if attempt==0 and expected in ["tarot_damage:1","war_letter:2","recipe:0","dog_gift:1"]:await shot(id)
        if not verify(ok and journey.token()==expected,"required visit "+expected+" attempt "+str(attempt)+" panel "+panel):return
        if node("EvidenceFolio")!=null:
            await key(KEY_ESCAPE)
            await settle(.4)
            verify(node("EvidenceFolio")==null and node("CampaignPaper")!=null,"put the insert back before leaving")
        await key(KEY_ESCAPE)
        await settle(.4)
        verify(journey.token()==expected and not is_instance_valid(host.modal),"dismiss "+expected+" without advancing")
        if attempt==0 and id=="maya_fracture":
            await click("LeaveShop")
            await wait_ready()
            verify(host.view=="world","bookshop returns to street")
            await visit("bookstore")

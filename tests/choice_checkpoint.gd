extends "res://tests/resident_story_priority.gd"
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var save_dir:="user://qa/after_choice/"
    host.core.save_path=save_dir+"world.json"
    host.preferences.path=save_dir+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="normal"
    journey=host.campaign.journey
    journey.path=save_dir+"campaign.json"
    host.preferences.values.text_speed="instant"
    var at_table:bool="--neighbours" in OS.get_cmdline_user_args()
    var pickup:bool="--theo" in OS.get_cmdline_user_args()
    if pickup:await theo()
    elif at_table:await neighbours()
    else:await naonao()
    if at_table or pickup or "--day-two" in OS.get_cmdline_user_args():
        if not at_table and not pickup:await deliveries()
        print("NEIGHBOURS " if at_table else "DAY_TWO ",checks," checks ",errors.size()," failures")
        host.sound.shutdown()
        host.queue_free()
        await process_frame
        await process_frame
        quit(0 if errors.is_empty() else 1)
        return
    host.preferences.values.text_speed="normal"
    for option:String in ["later","rae"]:
        await start_route("somewhere",0,5)
        for id:String in ["performance","rae"]:
            journey.state.events[id].step=journey.event(id).steps.size()
            journey.state.events[id].done=true
        host.core.state.minute=1130
        journey.state.minute=1130
        await visit("lookout")
        host.campaign.offer_last_photo()
        await settle(.45)
        if not await click("LastPhotoOfferContinue"):break
        if not await click("Choice_"+option):break
        await settle(.42)
        verify(journey.load_journey() and journey.state.flags.get("last_photo_choice","")==option,"photo decision stored "+option)
        host.preferences.set_value("language","zh" if host.preferences.values.language=="en" else "en")
        host._supplied_conversation("lookout",true)
        await settle(.5)
        await read_spoken_line()
        await shot("asked-"+option)
        print("AFTER_PHOTO ",option," ",host.modal," ",node("SpokenLine").get_parsed_text() if node("SpokenLine") else "")
        verify(node("CampaignConversation")!=null and node("LastPhotoInvitation")==null,"conversation restored after "+option)
        if node("TakeDeferredPhoto")!=null:
            for locale:String in ["zh","en","zh" if english else "en"]:
                host.preferences.set_value("language",locale)
                await process_frame
                verify(node("TakeDeferredPhoto").text==("拿回照片" if locale=="zh" else "Take the photo"),"live translation of voluntary photo pickup")
            await key(KEY_SPACE)
            await settle(.4)
            var page:int=host.modal.get_meta("campaign_page")
            await read_spoken_line()
            await click("TakeDeferredPhoto")
            await settle(.55)
            await click("SheetAction_0")
            await settle(.48)
            verify(journey.load_journey() and journey.state.evidence.has("last_photo") and journey.state.flags.last_photo_choice=="keep","take once")
            host._supplied_conversation("lookout",true)
            await settle(.5)
            verify(node("TakeDeferredPhoto")==null and host.modal.get_meta("campaign_page",-1)==page,"same memory after taking")
        else:verify(false,"can take later")
        await key(KEY_ESCAPE)
        await settle(.4)
    print("CHOICE_CHECKPOINT ",checks," checks ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func pages_at(stop:String,label:String)->bool:
    for i in 16:
        if journey.token()!=stop:return true
        await settle(.46)
        var line:=node("SpokenLine") as RichTextLabel
        if not verify(is_instance_valid(line) and line.is_visible_in_tree(),"spoken text "+stop):return false
        verify(line.get_content_height()<=line.size.y+1,"words fit "+stop)
        print("SPOKEN ",stop," ",node("Speaker").text," ",line.get_parsed_text())
        if stop=="food_application:1":
            var portrait=host.modal._right_portrait
            if i==0:verify(is_instance_valid(portrait) and portrait.texture!=null and portrait.is_visible_in_tree(),"Siri closeup")
            elif host.modal._speaker=="Anne":verify(not portrait.visible,"Siri left on Anne’s call")
        await shot(label+"-"+str(i))
        if not await click("AdvanceDialogue"):return false
    return verify(false,"stuck "+stop)

func naonao()->void:
    await start_route("cat_letter",1,2)
    await visit("residential")
    await settle(.65)
    var actor:Control=host.resident_portrait("闹闹","Naonao")
    if not verify(is_instance_valid(actor) and actor.is_visible_in_tree() and node("StreetConversation")!=null,"Naonao at her own door"):return
    await shot("naonao-at-home")
    if not await click("CampaignInteract"):return
    if not verify(node("PresentEnvelope")==null and node("CampaignConversation")!=null,"no extra handoff"):return
    if not await pages_at("cat_letter:1","naonao"):return
    await settle(.44)
    if not verify(journey.token()=="cat_letter:3" and node("LetterSheetStack")!=null and node("DrawOutLetter")==null,"Naonao gave Anne the open letter"):return
    for i in 2:
        if i==1:
            if not await click("PageNext"):return
            await settle(.5)
        var doc:=node("CampaignDocument") as RichTextLabel
        var key:="pages_en" if english else "pages"
        verify(doc!=null and doc.get_parsed_text()==journey.current_step()[key][i] and doc.get_content_height()<=doc.size.y+1,"unabridged page "+str(i))
        await shot("complaint-"+str(i))
    if not await click("CampaignFinish"):return
    if not verify(journey.token()=="cat_letter:5" and node("CampaignConversation")!=null,"Anne answers without a second knock"):return
    if not await pages_at("cat_letter:5","explanation"):return
    verify(journey.load_journey() and journey.state.events.cat_letter.done and journey.state.flags.cat_open=="naonao" and journey.token()=="food_application:0","the new delivery persists without a reseal")

func theo()->void:
    await start_route("theo",0,2)
    await settle(.5)
    var guest:=node("TheoCounter")
    if not verify(is_instance_valid(guest) and guest.is_visible_in_tree() and node("OpeningMossner")==null and guest.get_parent().clip_contents,"Theo alone at the front counter"):return
    verify(guest.position.y<guest.get_parent().size.y and guest.get_rect().end.y>guest.get_parent().size.y,"counter covers his legs")
    await shot("theo-at-counter")
    if not await click("TheoCounterBubble"):return
    if not await pages_at("theo:0","theo-request"):return
    await settle(.7)
    if not verify(journey.token()=="theo:1" and node("LedgerMatch2")!=null,"look it up on the spot"):return
    await shot("theo-log")
    await click("LedgerMatch2")
    await click("Choice_a")
    if not verify(node("PickupBag").accessibility_name.contains("Theo"),"hand to Theo rather than the bag"):return
    await click("PickupBag")
    await settle(.6)
    verify(host.view=="post_office_room" and not journey.state.evidence.has("theo_photo"),"the photo is still at the shop")
    if not await pages_at("theo:3","theo-handoff"):return
    await wait_ready()
    await settle(.55)
    if not verify(host.view=="record_store" and journey.token()=="theo:4" and node("ShopResident").get_meta("speaker")=="Theo","one continuous trip to the shop"):return
    if not await pages_at("theo:4","theo-shop"):return
    await settle(.55)
    if not verify(node("KeptPhotoViewer")!=null and journey.state.evidence.has("theo_photo"),"receive the photograph inside the shop"):return
    await shot("theo-photo")
    await click("SheetAction_0")
    if not await pages_at("theo:5","record-intro"):return
    await settle(.6)
    verify(journey.load_journey() and journey.state.events.theo.done and journey.state.evidence.has("theo_photo"),"no repeated gift or tutorial on reload")
    for i in 2:
        if not await click("RecordWorktable"):return
        await settle(.45)
        if not verify(node("CreativeWorkshop")!=null,"return to record making "+str(i)):return
        await shot("record-worktable-"+str(i))
        await click("LeaveWorkshop")
        await settle(.5)

func deliveries()->void:
    await market()
    await outgoing()

func neighbours()->void:
    await start_route("food_application",0,2)
    await visit("residential")
    await settle(.55)
    var actor:=node("Naonao") as TextureRect
    if not verify(actor!=null and actor.visible and is_equal_approx(actor.size.y,312.0),"standing Naonao"):return
    for action in ["no","yes"]:
        if not await click("Talk_Supplied_Naonao"):return
        await settle(.9)
        if not verify(node("ChessInvitation")!=null,"spare seat offers a game"):return
        await shot("neighbour-invite")
        if node("AdvanceDialogue")!=null:await click("AdvanceDialogue")
        if not await click("Choice_"+action):return
        await settle(.48)
        if action=="no":verify(not is_instance_valid(host.modal) and actor.is_visible_in_tree(),"decline without leaving the street")
    if node("AdvanceDialogue")!=null:await click("AdvanceDialogue")
    if not await click("Choice_gomoku"):return
    await settle(.5)
    var board=node("PlayingBoard")
    if not verify(board!=null and board.get_parent().opponent==("Naonao" if english else "闹闹"),"Naonao is the opponent"):return
    await click_at(board.get_global_transform_with_canvas()*board.center(112))
    await settle(1.4)
    verify(board.model.moves.size()==2,"Naonao plays her turn")
    await shot("neighbour-game")
    if not await click("LeaveTable"):return
    await settle(.55)
    verify(journey.load_journey() and journey.state.get("chess_corner",{}).get("Naonao/gomoku",{}).get("moves",[]).size()==2 and journey.token()=="food_application:0","save the right opponent without advancing the mail")
    await start_route("offer",0,1)
    journey.state.minute=850
    host.core.state.minute=850
    await visit("community_center")
    await settle(.6)
    var mayor_size:Vector2=node("NanxingWorld").size
    var cici_size:Vector2=node("community").size
    verify(is_equal_approx(mayor_size.y,312.0) and is_equal_approx(cici_size.y,host.walker.actor_height),"community cast")
    await shot("community-size")
    await visit("chess_stall")
    await settle(.6)
    var visitor=node("ChessVisitor")
    verify(visitor.guest=="南星" and visitor.figure.size.is_equal_approx(mayor_size),"same mayor at the chess stall")
    await shot("chess-size")
    for day in range(1,6):
        journey.state.day=day
        for minute in [540,680,820,960]:
            host.core.state.minute=minute
            journey.state.minute=minute
            visitor.refresh()
            var height:=preload("res://scripts/rebuild/authored_cast.gd").street_height(visitor.guest)
            verify(is_equal_approx(visitor.figure.size.y,height) and is_equal_approx(visitor.figure.get_rect().end.y,832.0),"same guest height and foot D%d %d"%[day,minute])
            if visitor.guest=="community":
                verify(visitor.figure.size.is_equal_approx(cici_size),"same Cici at the chess stall")
                await settle(.45)
                await shot("chess-cici")

func market()->void:
    await start_route("food_application",0,2)
    for id in ["returned_mayor","cat_letter"]:
        journey.state.events[id].done=true
        journey.state.events[id].step=journey.event(id).steps.size()
    host.campaign.mount()
    await settle(.6)
    var work:=node("CounterWork_food_application")
    if not verify(work!=null and work.is_visible_in_tree() and node("DeskLetter_food_application")==null,"the current mail has one visible place"):return
    await shot("food-on-wood")
    await click_at(work.get_global_rect().get_center())
    await settle(.5)
    if not verify(node("CampaignPaper")!=null,"the same item opens from its silhouette"):return
    await shot("food-up-close")
    await key(KEY_ESCAPE)
    await settle(.4)
    if not await click("ToWorkroom"):return
    await settle(.6)
    verify(host.campaign.task_room()==-1 and host.campaign.can_inspect_here(),"no trip to an empty counter")
    if not await click("OpenTasks"):return
    await settle(.4)
    await shot("workroom-mail")
    if not await click("TasksToInspect"):return
    verify(node("CampaignPaper")!=null and host.modal.expected_token=="food_application:0","inspect carried mail from the slip")
    host._close()
    await start_route("food_application",1,2)
    await visit("market")
    await settle(.55)
    if not await click("CampaignInteract"):return
    if not await show_carried_letter():return
    if node("TalkPrompt")!=null:await click("TalkPrompt")
    await settle(.45)
    if not verify(node("CampaignConversation")!=null,"market conversation opens"):return
    await shot("siri")
    await key(KEY_ESCAPE)
    await settle(.55)
    if not verify(journey.token()=="food_application:1" and node("Siri").is_visible_in_tree(),"dismissal leaves Siri ready"):return
    if not await open_current():return
    if not await pages_at("food_application:1","market"):return
    for i in 2:
        if i==1:
            if not verify(journey.load_journey(),"reload Siri’s departure"):return
            await visit("market")
        await settle(.5)
        verify(journey.token()=="food_application:2" and not node("Siri").is_visible_in_tree() and not node("Talk_Supplied_Siri").is_visible_in_tree(),"no market sprite or stale hit on pass "+str(i))
        await shot("market-empty-"+str(i))

func outgoing()->void:
    await start_route("returned_mayor",1,2)
    await visit("community_center")
    await settle(.4)
    if not await open_current():return
    if not await pages_at("returned_mayor:1","star"):return
    if not await open_current():return
    await settle(.5)
    if not verify(node("Choice_ask")!=null and node("Choice_decline")!=null,"both replies offered after explanation"):return
    await shot("two-replies")
    if not await click("Choice_ask" if english else "Choice_decline"):return
    await settle(1.0)
    if not verify(journey.token()=="returned_mayor:3","a single paw choice suffices"):return
    host.core.state.location="post_office"
    host._post_office_room(1)
    await wait_ready()
    if not await open_current():return
    await settle(1.0)
    await operate(journey,journey.current_step(),journey.token(),host.preferences.values.language,"edit")
    verify(journey.state.events.returned_mayor.done,"reply posted")

extends "res://tests/five_day_playthrough.gd"
## Start at the first street step. From there use the same map, actors and paper as the player.
var journey
var english:=false

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/field-detours-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path=folder+"campaign.json"
    if "--food-stash" in OS.get_cmdline_user_args():
        await stash_route()
    elif "--other-rounds" in OS.get_cmdline_user_args():
        await remaining_rounds()
    else:
        await stash_route()
        await cat_route()
        await card_route()
    print("RESIDENT_DETOURS ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func start_route(id:String,step:int,day:int,at_counter:=false)->void:
    host._close()
    host.core.new_game()
    journey.new_journey()
    journey.state.intro_seen=true
    journey.state.day=day
    journey.state.minute=720
    host.core.state.minute=720
    journey.state.briefings={str(day):true}
    journey.state.selected=id
    for dep in journey.event(id).get("after",[]):
        journey.state.events[dep].done=true
        journey.state.events[dep].step=journey.event(dep).steps.size()
    var progress:Dictionary=journey.state.events[id]
    progress.collected=not at_counter
    progress.step=step
    for prior:Dictionary in journey.event(id).steps.slice(0,step):
        journey.state.evidence.merge(prior.get("gives",{}))
    if step>0:progress.choices["0"]={"seen":[0]}
    journey.save()
    host.core.state.location="post_office"
    host._post_office_room(0)
    await settle(.35)

func show_carried_letter()->bool:
    if node("PresentEnvelope")==null:
        print("LETTER_VISIT ",host.view," ",journey.token()," time=",host.core.state.minute," state=",journey.state.minute," busy=",host.busy," modal=",host.modal)
    if not await click("PresentEnvelope"):return false
    return await click("OfferToResident")

func finish_speech()->bool:
    if node("TalkPrompt")!=null:await click("TalkPrompt")
    if not verify(node("ReadDialogue")!=null,"conversation opens at "+journey.token()):return false
    for i in 50:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    return verify(node("ReadDialogue")==null,"all authored pages can be heard")

func map_says(zh:String,en:String,frame:String="")->bool:
    await key(KEY_M)
    var label:=node("MapLetterLead") as Label
    var ok:=verify(label!=null and (en if english else zh) in label.text,"map remembers "+en+" at "+journey.token())
    if ok and not frame.is_empty():await shot(frame)
    await key(KEY_ESCAPE)
    return ok

func enter_front(place:String)->bool:
    if not await click("Enter_"+place):return false
    var until:=Time.get_ticks_msec()+9000
    while (host.view!=place or host.busy) and Time.get_ticks_msec()<until:
        await process_frame
    if host.view!=place:
        print("SHOP_VISIT ",place," view=",host.view," minute=",host.core.state.minute," day=",journey.state.day," token=",journey.token()," foot=",host.walker.foot if is_instance_valid(host.walker) else Vector2.ZERO)
    return verify(host.view==place and not host.busy,"walk into the open doorway "+place)

func approach(id:String)->bool:
    if id=="record_clerk":
        if not await enter_front("record_store"):return false
        return await click("ShopConversation")
    var actor:=node("Resident_"+id)
    if not verify(actor!=null,"resident on screen "+id):return false
    var hit:=actor.get_node("TalkToChef") as Control
    var bubble:=actor.get_node("ChefCatBubble") as Control
    if not bubble.is_visible_in_tree():await click_at(hit.get_global_rect().get_center())
    for i in 12:
        if bubble.is_visible_in_tree():break
        await settle(.15)
    if not verify(bubble.is_visible_in_tree(),"can approach "+id):return false
    await click_at(bubble.get_global_rect().get_center())
    return true

func speak_here(token:String)->bool:
    if not verify(journey.token()==token,"at story step "+token):return false
    if not await open_current():return false
    return await finish_speech()

func stash_route()->void:
    await start_route("food_application",0,2,true)
    var letter:=node("DeskLetter_food_application")
    if not verify(is_instance_valid(letter),"the food application is on the second-day counter"):return
    await click_at(letter.get_global_transform()*(letter.size*.5))
    var until:=Time.get_ticks_msec()+10000
    while node("DailyMailDesk")==null and Time.get_ticks_msec()<until:await process_frame
    if not verify(is_instance_valid(node("DailyMailDesk")),"the physical counter opens"):return
    letter=host.modal.get_node("DeskLetter_food_application")
    await click_at(letter.get_global_transform()*(letter.size*.5))
    await wait_ready()
    if not verify(journey.state.events.food_application.collected and node("DrawOutLetter")!=null,"pick up and open the animals' actual request"):return
    await extract_sheet()
    await shot("request-sheet")
    if node("PageNext")!=null and node("PageNext").visible:
        await click("PageNext")
        await settle(.5)
    await inspect_detail()
    if not await click("CampaignFinish"):return
    if not verify(journey.token()=="food_application:1","observing the menu clue saves the market step"):return
    if not await travel("market"):return
    if not await speak_here("food_application:1"):return
    if not verify(journey.token()=="food_application:2","Siri leads Anne from the market to the chess stall"):return
    if not await travel("chess_stall"):return
    await shot("chess-tree")
    if not await open_stash_carton():return
    var board=node("StashBoard")
    await shot("stash-start")
    var bag:=node("StashPiece0")
    var bag_pos:=bag.position
    var center:=bag.get_global_rect().get_center()
    await slide_on_desk(center,center+Vector2.RIGHT*board.CELL)
    verify(bag.position==bag_pos,"occupied cells block a drag")
    var carton:=node("StashPiece6")
    center=carton.get_global_rect().get_center()
    await slide_on_desk(center,center+Vector2.LEFT*board.CELL)
    verify(board.positions[6]==12,"carton slides into the left vacancy")
    await click("StashReset")
    verify(board.positions==board.START,"reset restores the reference layout")
    await key(KEY_ESCAPE)
    verify(node("StashBoard")==null,"Escape leaves the search")
    if not await open_stash_carton():return
    board=node("StashBoard")
    center=node("StashPiece6").get_global_rect().get_center()
    await slide_on_desk(center,center+Vector2.LEFT*board.CELL)
    var saved_layout:Array=board.positions.duplicate()
    await click("StashClose")
    await settle(.4)
    verify(journey.load_journey() and journey.token()=="food_application:2","close and reload keeps the story step")
    if not await travel("market"):return
    if not verify(not host.campaign.at("chess_stall"),"Anne left the chess corner"):return
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await click("SheetAction_2"):return
    await wait_ready()
    if not await resume_from_cover():return
    await wait_ready()
    if not verify(host.campaign.at("market"),"chapter two restores the stop where Anne left"):return
    if not await travel("chess_stall") or not await open_stash_carton():return
    board=node("StashBoard")
    if not verify(saved_layout[6]==12 and board.positions==saved_layout,
        "all pieces survive travelling away and resuming chapter two, saved %s, reopened %s"%[saved_layout,board.positions]):return
    await shot("stash-restored")
    if not await solve_food_stash(not english,1):return
    if not verify(node("ReadDialogue")!=null,"finding the bag opens Arthur’s authored conversation"):return
    await shot("found-food")
    var raccoon_lines:Array[String]=[]
    var heard_gull:=false
    for page in 55:
        if node("ReadDialogue")==null:break
        var speaker:Label=node("Speaker")
        var spoken:RichTextLabel=node("SpokenLine")
        if speaker.text==("Raccoon" if english else "小浣熊"):
            var words:=spoken.get_parsed_text()
            if not words in raccoon_lines:
                raccoon_lines.append(words)
                verify(node("chess_raccoon")!=null,"the raccoon appears while answering")
                await shot("raccoon-answer-%d"%raccoon_lines.size())
        if speaker.text==("Gull" if english else "海鸥"):heard_gull=true
        await click(host.modal.advance_name)
    verify(raccoon_lines==(["Chirp!","Chirp, chirp!"] if english else ["唧！","唧唧！"]),"Anne hears both of Raccoon's replies in order")
    verify(heard_gull and node("ReadDialogue")==null,"the gull chimes in and Arthur finishes the conversation")
    verify(journey.load_journey() and journey.token()=="food_application:3","the food list now goes to Xianyu")
    verify(node("StashAtTree")==null,"cleared stash leaves the street")
    if not await travel("food_truck") or not await speak_here("food_application:3"):return
    verify(journey.state.events.food_application.done,"Xianyu receives the list")

func cat_route()->void:
    await start_route("cat_letter",1,2)
    if not await travel("grocery") or not await approach("grocer"):return
    if not await show_carried_letter() or not await finish_speech():return
    await map_says("海阶居民楼","seaside residences")
    if not await travel("residential") or not await speak_here("cat_letter:1"):return
    if not await open_current():return
    if not await click("Choice_outside"):return
    verify(journey.token()=="cat_letter:5" and not journey.state.events.cat_letter.choices.has("3"),"keep the letter sealed")
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    await map_says("隔壁","next door","next-door")
    if not await speak_here("cat_letter:5"):return
    verify(journey.state.events.cat_letter.done,"the neighbour receives the unopened letter")

func card_route()->void:
    await start_route("anonymous",1,3)
    verify(journey.remember("anonymous","heard_referrals",["咸鱼"]),"restore an old visit before the cook could recognise the envelope")
    verify(host.campaign.map_letter_notes().size()==1 and host.campaign.map_letter_note()==host.campaign.round_question(),"an old generic reply gives no new directions")
    if not await travel("food_truck") or not await approach("chef"):return
    if not await show_carried_letter() or not await finish_speech():return
    verify(journey.load_journey(),"reload the cook’s directions")
    await map_says("观景台","lookout")
    if not await travel("lookout") or not await speak_here("anonymous:1"):return
    if not await travel("food_truck") or not await speak_here("anonymous:2"):return
    if not await travel("tarot_shop") or not await enter_front("tarot_shop"):return
    await wait_ready()
    if not verify(host.view=="tarot_shop" and node("ShopConversation")==null and node("CardTableNote")!=null,"Wednesday's empty shop has the owner's note"):return
    verify(not journey.work("anonymous").get("read_shop_note",false),"entering the shop alone gives no knowledge")
    await shot("empty-shop")
    await key(KEY_E)
    var paper:=node("SheetBody") as RichTextLabel
    verify(paper!=null and ("community center" if english else "社区中心") in paper.text,"the handwritten message names the table’s location")
    await shot("opened-shop-note")
    await key(KEY_ESCAPE)
    if not await click("CardTableNote"):return
    verify(node("SheetBody")!=null,"the same paper reopens by mouse")
    await key(KEY_ESCAPE)
    verify(journey.load_journey() and journey.work("anonymous").get("read_shop_note",false) and journey.token()=="anonymous:3","the read note survives reload without signing")
    await map_says("牌盒","box of cards","wednesday-note")
    await key(KEY_T)
    await click("OpenMailRecords")
    verify(("Note on the tarot shop table" if english else "塔罗店桌上的便条") in node("CampaignJournalText").text,"the record attributes the message to the shop note")
    await key(KEY_ESCAPE)
    if not await travel("community_center") or not await speak_here("anonymous:3"):return
    verify(journey.state.events.anonymous.done,"the actual card reader accepts the third envelope")
    await start_route("anonymous",3,4)
    if not await travel("tarot_shop") or not await enter_front("tarot_shop"):return
    await wait_ready()
    verify(node("CardTableNote")==null and node("ShopConversation")!=null,"on another day the card reader herself is in the shop")
    # This optional referral is available when the grocer is actually at work.
    await start_route("anonymous",2,4)
    if not await travel("grocery") or not await approach("grocer"):return
    if not await show_carried_letter() or not await finish_speech():return
    await map_says("餐车","food truck")


func remaining_rounds()->void:
    for row:Array in [
        ["returned_mayor",1,"food_truck","chef","community_center","昨天","yesterday"],
        ["war_letter",2,"community_center","community","chess_stall","棋","chess"],
        ["old_quarrel",1,"record_store","record_clerk","chess_stall","棋摊","chess corner"],
        ["visible",1,"record_store","record_clerk","community_center","社区中心","community center"],
        ["solmere",1,"food_truck","chef","community_center","社区中心","community center"],
        ["rae",1,"record_store","record_clerk","lookout","观景台","lookout"],
        ["music_home",2,"food_truck","chef","chess_stall","棋摊","chess corner"],
        ["blank",1,"food_truck","chef","food_truck","奶茶","milk-tea"]]:
        var id:String=row[0]
        var index:int=row[1]
        var token:="%s:%d"%[id,index]
        await start_route(id,index,int(journey.event(id).day))
        if not await travel(row[2]) or not await approach(row[3]):continue
        if not await show_carried_letter() or not await finish_speech():continue
        verify(journey.token()==token and journey.work(id).get("heard_referrals",[]).size()==1,"a witness cannot complete "+token)
        await map_says(row[5],row[6])
        if not await travel(row[4]):continue
        if not await open_current():continue
        var step:Dictionary=journey.current_step()
        if step.get("kind")=="sort":
            if not await click("Choice_"+str(step.correct)):continue
        else:
            await finish_speech()
        verify(journey.token()!=token and journey.load_journey() and journey.token()!=token,"the intended recipient or desk advances and persists "+token)

extends "res://tests/round_guidance_input.gd"
## Stand in the real street at a known checkpoint. Only player input moves
## to the next place. No scripted answers, deliveries or unlocks on arrival.

var english:=false
var touches:=0

func here(id:String,index:int,place:String,carried:=true)->void:
    setup_step(id,index,carried)
    var j=host.campaign.journey
    for dep:String in j.event(id).get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
    j.state.minute=660
    host.core.state.location=host.campaign._district(place)
    host._world(place)
    await wait_ready()
    await settle(.35)

func slip(tag:String,action:String)->bool:
    if not await click("OpenTasks"):return false
    await settle(.36)
    await shot(tag)
    var footer:=node(action) as Button
    if not verify(footer!=null and footer.is_visible_in_tree(),tag+" "+action):return false
    verify(action=="TasksToMap" or node("TasksToMap")==null,tag+" no map detour")
    verify(footer.get_theme_font("font").get_string_size(footer.text,HORIZONTAL_ALIGNMENT_LEFT,-1,footer.get_theme_font_size("font_size")).x<=footer.size.x,tag+" footer fits")
    return true

func walk()->void:
    var j=host.campaign.journey
    await here("food_application",2,"market")
    var step:String=j.token()
    if not await slip("follow-siri","TasksWalkTogether"):return
    verify(not node("AlongTheWay").is_visible_in_tree(),"only the note offers the walk")
    await key(KEY_ESCAPE)
    verify(node("AlongTheWay").is_visible_in_tree(),"street invitation returns on cancellation")
    verify(j.token()==step and host.campaign.at("market"),"no travel without consent")
    if not await slip("walk-with","TasksWalkTogether"):return
    if not await click("TasksWalkTogether"):return
    await wait_ready()
    verify(j.token()==step and host.campaign.at("chess_stall") and not is_instance_valid(host.modal),"follow Siri without resolving the chess scene")
    await shot("chess")
    await here("blank",0,"post_office",false)
    if not await slip("mail-at-door","TasksEnterOffice"):return
    if not await click("FollowTask"):return
    await wait_ready()
    verify(host.view=="post_office_room" and not j.state.events.blank.get("collected",false),"enter, do not collect mail")
    await shot("counter")
    await here("maya_fracture",0,"bookstore")
    if not await slip("outside-bookshop","TasksEnterShop"):return
    if not await click("TasksEnterShop"):return
    var deadline:=Time.get_ticks_msec()+6500
    while host.view=="world" and Time.get_ticks_msec()<deadline:await process_frame
    await wait_ready()
    verify(host.view=="bookstore" and j.token()=="maya_fracture:0","actual shop door, programme not opened")
    await shot("shop")
    await here("old_quarrel",0,"post_office")
    if not await slip("letter-in-hand","TasksToInspect"):return
    if not await click("TasksToInspect"):return
    await settle(.7)
    verify(host.view=="world" and j.token()=="old_quarrel:0" and node("CampaignPaper")!=null,"a carried letter can be inspected at the door")
    await shot("hand")
    host._close()
    await settle(.32)
    await here("music_home",2,"residential")
    if not await slip("where-to-ask","TasksToMap"):return
    verify(node("TasksWalkTogether")==null and node("TasksEnterShop")==null,"no route revealed for a mystery")
    await key(KEY_ESCAPE)

func other_routes()->void:
    var campaign=host.campaign
    var j=campaign.journey
    for token:String in campaign.WALK_WITH:
        if token=="food_application:2":continue # already walked this one
        var route:Array=campaign.WALK_WITH[token]
        var street:String="post_office" if route[0]=="post_office_door" else route[0]
        await here(token.get_slice(":",0),int(token.get_slice(":",1)),street)
        var state:Dictionary=j.state.duplicate(true)
        verify(not campaign.walking_invitation().is_empty(),token+" standing where the invitation was made")
        if not await click("OpenTasks"):return
        await settle(.28)
        verify(node("TasksWalkTogether")!=null and node("TasksToMap")==null,token+" same action on the paper")
        if token in ["mayor:3","solmere:3","dog_gift:4"]:
            var line:=node("CurrentTask") as Label
            verify(line.text==campaign._task_summary() and line.get_line_count()==line.get_visible_line_count(),token+" whole remark stays together")
            await shot(token.get_slice(":",0))
        await key(KEY_ESCAPE)
        verify(j.state==state,token+" cancel leaves all decisions to Anne")
    # Invited detours only exist after a real clue. Test both sides of
    # that boundary with the same destination and the same standing spot.
    for token:String in campaign.INVITED_WALKS:
        var route:Array=campaign.INVITED_WALKS[token]
        var idx:=int(token.get_slice(":",1))
        await here(token.get_slice(":",0),idx,route[0])
        verify(campaign.walking_invitation().is_empty() and node("AlongTheWay")==null,token+" no hint before the clue")
        if token=="offer:1":
            j.state.events.offer.choices["0"]={"seen":[0]}
        elif token.begins_with("solmere:"):
            j.state.events.solmere.choices[str(idx-1)]={"heard":true}
        else:
            for source:String in campaign.PASSING_WORDS:
                if campaign.PASSING_WORDS[source].next!=token:continue
                if source.begins_with("morning:"):j.state.flags[source]=true
                else:j.state.events[source.get_slice(":",0)].choices[source.get_slice(":",1)]={"lead":token}
        campaign._refresh_task_caption()
        campaign._round_link()
        var found:Dictionary=j.state.duplicate(true)
        var name_on_street:String=campaign.walking_invitation()
        verify(not name_on_street.is_empty() and node("AlongTheWay")!=null,token+" invitation appears after discovery")
        if not await click("OpenTasks"):return
        await settle(.28)
        var button:=node("TasksWalkTogether") as Button
        verify(button!=null and button.accessibility_name==name_on_street and not button.text.is_empty(),token+" invitation on the note matches the street")
        if button:verify(button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x<=button.size.x,token+" destination fits")
        if token=="offer:1":await shot("flyer")
        await key(KEY_ESCAPE)
        verify(j.state==found,token+" closing the paper never travels or consumes a clue")
    await here("music_home",0,"post_office",false)
    verify(campaign.at("post_office_door"),"outside the post office before checking each day’s mail")
    verify(campaign.task_door().is_empty(),"first ask at the lookout, before retrieving the card")
    for day:int in range(1,6):
        var batch:Array=campaign.DailyDesk.BATCHES[day-1]
        for id:String in batch:
            var idx:=1 if id=="music_home" else 0
            setup_step(id,idx,false)
            verify(campaign.task_door()=="post_office",id+" counter reachable at the threshold")
            j.state.events[id].collected=true
            if campaign.field_mail():verify(campaign.task_door().is_empty(),id+" no needless return if already in hand")
    await settle(.2)

func hints()->void:
    setup_step("mayor",1)
    var j=host.campaign.journey
    j.state.evidence.attic_key="阁楼钥匙"
    host._post_office_room(0)
    await wait_ready()
    var before:Dictionary=j.state.duplicate(true)
    if not await click("OpenTasks"):return
    await settle(.33)
    var bounds:=node("TaskSlip").get_global_rect()
    await shot("two-questions")
    var count:=touches
    if not await click("AskForDirection"):return
    verify(node("FoldDirection")!=null and node("AskForSuitcase")!=null,"only one clue unfolds")
    verify(root.gui_get_focus_owner()==node("FoldDirection"),"keyboard stays at the opened line")
    if not await click("AskForSuitcase"):return
    await shot("two-answers-%d"%root.size.x)
    var answer:=node("FoldSuitcase") as Button
    verify(answer!=null and host._tr("手提箱","suitcase") in answer.accessibility_description,"the two open clues each name their object")
    await shot("two-answers")
    if not await click("FoldDirection"):return
    verify(node("AskForDirection")!=null and node("FoldSuitcase")!=null and not host.modal.has_meta("asked_route"),"hide one answer without closing the other")
    await shot("one-answer")
    if not await click("FoldSuitcase"):return
    verify(node("AskForSuitcase")!=null and node("TaskSlip").get_global_rect()==bounds and j.state==before,"paper stays put, resolving neither mystery")
    verify(touches==count+4,"one paper touch per hint")
    await key(KEY_ESCAPE)
    for id:String in host.campaign.BAG_CHECKS:
        host.campaign.mail_kept(id.get_slice(":",0))
        await process_frame
        var kept:=node("FiledInBag") as Label
        verify(kept!=null and kept.get_line_count()==1 and absf(kept.get_rect().get_center().x-800)<1 and kept.size.x<644,"single centred receipt "+id)
        if id=="offer:0":await shot("bag")

func greetings()->void:
    var c=host.campaign
    var j=c.journey
    await here("mayor",0,"grocery",false)
    var greeting:Array=c._habit_words("grocer")
    var news:String=c._news_key("grocer",greeting[0])
    for visit in 3:
        if not verify(c.intercept_actor("grocer",true) and node("ReadDialogue")!=null,"market conversation"):return
        await settle(.5)
        var ink:String=host.modal._authored_text
        if visit<2:
            verify(ink.contains(greeting[int(english)]),"original conversation unless finished")
        else:
            verify(ink.contains(c._familiar_reply("grocer")[int(english)]) and not ink.contains(greeting[int(english)]),"second hello remembers the first")
        if visit==0:
            await key(KEY_ESCAPE)
            await wait_ready()
            verify(not j.state.get("heard_town_news",{}).has(news),"cancel does not mark a greeting heard")
        else:
            await shot("market-%d"%visit)
            for page in 8:
                if node("ReadDialogue")==null:break
                await click(host.modal.advance_name)
            await wait_ready()
            verify(j.state.get("heard_town_news",{}).has(news) and j.token()=="mayor:0","casual chat is optional, never a delivery")
            if visit==1:verify(j.load_journey(),"reload the saved conversation")

func notes()->void:
    var j=host.campaign.journey
    setup_step("dog_gift",0)
    j.state.flags.maya_response="acknowledge"
    var response:String=j.journal_note("maya_truth",english)
    j.state.flags.maya_response="listen"
    var listen:String=j.journal_note("maya_truth",english)
    verify(response!=listen and host._tr("在听","listen") in listen,"Anne remembers her answer to Maya")
    j.state.evidence.recording_promised="Rae 会在第五日交出演出录音。"
    for id in ["xanni","food_application","anonymous","maya_truth","radio","cover_letter"]:
        j.state.journal.append({"id":id,"day":j.event(id).day,"title":j.event(id).title,"text":"old"})
    host._post_office_room(0)
    await wait_ready()
    for heard in [false,true]:
        if heard:j.state.evidence.performance="Rae"
        host.campaign.show_mail_records()
        await settle(.55)
        var text:String=node("CampaignJournalText").text
        verify((host._tr("Rae 答应带","Rae said she’d bring") in text)!=heard,"promised recording only until received")
        verify(text.contains(listen) and not text.contains(response) and not text.contains("old\n"),"localised entries are based on choices")
        if heard:await shot("notes")
        await key(KEY_ESCAPE)
        await wait_ready()

func evenings()->void:
    var j=host.campaign.journey
    host._post_office_room(1)
    await wait_ready()
    for day in range(1,5):
        j.state=fresh.duplicate(true)
        j.state.day=day
        j.state.evidence.attic_key="阁楼钥匙"
        j.state.briefings={str(day):true}
        for item:Dictionary in j.catalog.events:
            if int(item.day)<=day:
                j.state.events[item.id].done=true
                j.state.events[item.id].step=item.steps.size()
        var previous:=""
        for index in 2:
            var on_paper:String=host.campaign._short_task(host.campaign._task_summary())
            var wanted:Array=host.campaign.UPSTAIRS[day-1][index]
            verify(wanted[int(english)] in on_paper and previous!=on_paper,"unread keepsake day %d stop %d"%[day,index])
            previous=on_paper
            j.state.attic[str(day)]=[0] if index==0 else [0,1]
        verify(host.campaign._short_task(host.campaign._task_summary())==host._tr("上二楼休息","Upstairs to rest"),"the last object is put away")

# A direct bag visit and a peek from a note should end in different places.
func detour()->void:
    var j=host.campaign.journey
    setup_step("mayor",1)
    j.state.events.offer.collected=true
    j.state.evidence.attic_key="阁楼钥匙"
    host._post_office_room(0)
    await wait_ready()
    var before:Dictionary=j.state.duplicate(true)
    var journal:String=host._tr("随信手记","Journal")
    verify(node("OpenFieldNotes").accessibility_name==journal,"the quickbar names the journal")
    if not await click("OpenTasks"):return
    var clue:String=node("CurrentTask").text
    verify(host._tr("社区值班","community duty") in clue and host._tr("社区中心","community centre") not in clue and host._tr("南星","Star South") not in clue,"only the visible stamp before a hint")
    await settle(.3)
    await shot("on-the-stamp")
    if not await click("AskForDirection"):return
    await settle(.25)
    if not verify(node("FindMail_offer")!=null and node("FoldDirection")!=null,"pending envelope below an open clue"):return
    var gap:float=node("OpenMailRecords").get_global_rect().position.y-node("FindMail_offer").get_global_rect().end.y
    verify(gap>=16 and node("OpenMailRecords").text==journal,"clear footer and consistent journal")
    await shot("before-bag")
    if not await click("FindMail_offer"):return
    await settle(.28)
    verify(host._bag_entries[host._bag_selected_index].id=="offer","named red paper selected")
    await shot("offer-in-bag")
    await key(KEY_ENTER)
    if not verify(node("CampaignPaper")!=null and host.modal.waiting_mail and host.modal.event_id=="offer","inspect the exterior without delivering"):return
    # The unfolded red pieces sit on top of their envelope. Put the
    # insert back first, then return the envelope to the bag.
    if not verify(node("EvidenceFolio")!=null,"the loose insert opens with the envelope"):return
    await key(KEY_ESCAPE)
    await settle(.28)
    if not verify(node("EvidenceFolio")==null and node("CampaignPaper")!=null,"return only the insert"):return
    await shot("inside-bag")
    await key(KEY_ESCAPE)
    await settle(.4)
    if not await click("CloseBag"):return
    await settle(.4)
    if not verify(node("FoldDirection")!=null and node("FindMail_offer")!=null,"return to the same question"):return
    verify(root.gui_get_focus_owner()==node("FindMail_offer"),"focus on the same envelope row")
    await shot("after-bag")
    if not await click("OpenMailRecords"):return
    await settle(.32)
    verify(node("MailRecordsHeading").text==journal,"the same title at the destination")
    await shot("journal")
    if not await click("BackToTasks"):return
    if not await click("NextTaskPage"):return
    var count:String=node("TaskPageNumber").text
    if not await click("AskForSuitcase"):return
    # Previously browsing camera photos must not replace the mailbag.
    host._bag_photos_visible=true
    for k:int in [KEY_ESCAPE,KEY_T,KEY_B]:
        await key(KEY_B)
        if not verify(node("CampaignSatchel")!=null,"keyboard switches to the bag"):return
        await key(k)
        await settle(.25)
        if not verify(node("FoldSuitcase")!=null and node("TaskPageNumber").text==count,"stay on the second sheet"):return
        verify(root.gui_get_focus_owner()==node("FoldSuitcase"),"keyboard lands where the detour began")
    await key(KEY_J)
    if not verify(node("FoldSuitcase")!=null and node("GrandmaNotebook")==null,"no notebook before it is given"):return
    j.state.evidence.notebook="kept"
    for k:int in [KEY_M,KEY_T,KEY_J]:
        await key(KEY_J if k==KEY_J else KEY_M)
        if not verify(node("GrandmaNotebook" if k==KEY_J else "MapInspection")!=null,"a reference from the second page"):return
        await key(KEY_T if k==KEY_T else KEY_ESCAPE)
        await settle(.42)
        if not verify(node("FoldSuitcase")!=null and node("TaskPageNumber").text==count,"return from a reference to the same hint"):return
        verify(root.gui_get_focus_owner()==node("FoldSuitcase"),"keep focus after checking a reference")
    j.state.evidence.erase("notebook")
    await shot("second-page")
    if not await click("PreviousTaskPage"):return
    verify(node("FoldDirection")!=null,"both hints are still unfolded")
    await key(KEY_ESCAPE)
    await key(KEY_B)
    await key(KEY_ESCAPE)
    await settle(.32)
    verify(not is_instance_valid(host.modal),"standalone bag closes to the room")
    verify(j.state.events.mayor==before.events.mayor and j.current_id()=="mayor","the public letter still comes first")
    if not await click("OpenTasks"):return
    verify(node("AskForDirection")!=null and node("FoldSuitcase")==null,"new visit starts fresh")
    await key(KEY_ESCAPE)

func write_back()->void:
    var j=host.campaign.journey
    setup_step("returned_mayor",3)
    var choice:Dictionary=j.event("returned_mayor").steps[2].options[int(english)]
    j.state.flags.mayor_reply=choice.id
    for dep:String in j.event("returned_mayor").get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
    host._post_office_room(1)
    await wait_ready()
    for entry:String in ["FindMail_returned_mayor","TasksToSeat"]:
        if not await click("OpenTasks"):return
        await settle(.33)
        var line:=node("FindMail_returned_mayor") as Button
        if not verify(line!=null and line.accessibility_name==node("TasksToSeat").text,"both targets promise a reply"):return
        await shot("reply-note")
        if not await click(entry):return
        await settle(1.1)
        if not verify(node("LetterOfficeTable")!=null and node("CampaignSatchel")==null,"reach the desk directly from "+entry):return
        verify(node("PublicLetterSignoff").text==choice.get("label_en" if english else "label"),"same reply, no reselection")
        if entry=="TasksToSeat":
            if not await click("SequenceAction") or not await click("SequenceTarget"):return
            await settle(.72)
            await click("CampaignClose")
        else:
            await shot("write-at-desk")
            await key(KEY_ESCAPE)
        await settle(.44)
        verify(j.token()=="returned_mayor:3" and host.post_office_room_index==1 and host.modal==null,"closing the letter never signs or sends")

    if not verify(j.load_journey() and not j.recovered_backup and j.token()=="returned_mayor:3","reload the inserted reply before sealing"):return
    host.campaign._refresh_task_caption()
    if not await click("OpenTasks"):return
    await settle(.35)
    verify(node("TasksToSeat").text==host._tr("继续寄信","Continue"),"continue with the same letter")
    verify(node("CurrentTask").text==host.campaign.map_letter_note(),"map and expanded note give the same next gesture")
    await shot("after-insertion")
    if not await click("FindMail_returned_mayor"):return
    await settle(.4)
    verify(node("LetterOfficeTable")!=null and host.modal.answer.get("actions",[]).size()==1 and node("ReplyQuill")==null,"the letter stays inside on return")
    await shot("envelope-closed")
    await key(KEY_ESCAPE)
    await settle(.4)

func card_return()->void:
    setup_step("music_home",2)
    var c=host.campaign
    var j=c.journey
    host._post_office_room(0)
    await wait_ready()
    verify("Siri" in c.task_hud_text and not c.route_suggestion().is_empty(),"no invented lead for an old save")
    j.state.events.music_home.choices["0"]={"heard":true}
    for dep:String in j.event("music_home").get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
    verify(j.save() and j.load_journey() and not j.recovered_backup and j.token()=="music_home:2","read today’s save after hearing Anne’s plan")
    c._refresh_task_caption()
    await settle(.7)
    var stop:String=host._tr("棋摊","Chess")
    verify(stop in c.task_hud_text and c.route_suggestion().is_empty() and "Siri" not in c.task_hud_text,"recall the chess table")
    await shot("card-at-counter")
    j.state.minute=660
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    await settle(.5)
    verify(c.at("chess_stall") and host._tr("小浣熊","raccoon") in c.task_hud_text,"a specific action on arrival")
    await shot("card-arrived")
    var x:float=c._anchor("chess_stall")
    var offset:=550 if x<1100 else -550
    for dx:int in [offset,0]:
        host.walker.walk_to(Vector2(x+dx,host.walker.foot.y))
        var deadline:=Time.get_ticks_msec()+5000
        while c.at("chess_stall")!=(dx==0) and Time.get_ticks_msec()<deadline:await process_frame
        await settle(.44)
        verify(c.at("chess_stall")==(dx==0),"cross the boundary on foot")
        verify((host._tr("小浣熊","raccoon") if dx==0 else stop) in c.task_hud_text,"folded message changes on foot")
        await shot("card-on-return" if dx==0 else "card-away")
    verify(j.token()=="music_home:2","no automatic handover")

# Each entry starts inside the shop with the item already in hand.
# A note must never accept a choice, skip an inspection or mark it done.
func shop_notes()->void:
    var j=host.campaign.journey
    var cases:={
        "xanni:1":["看合照","Look at the photo"],
        "tarot_damage:0":["检查包裹","Inspect the parcel"],
        "tarot_damage:1":["清点塔罗牌","Check the cards"],
        "maya_fracture:0":["看节目单","Read the programme"],
        "maya_truth:1":["对照两份访谈","Compare the interviews"],
    }
    for token:String in cases:
        var id:=token.get_slice(":",0)
        setup_step(id,int(token.get_slice(":",1)))
        j.state.minute=660
        var where:String=j.current_step().place
        host._shop_room(where)
        await wait_ready()
        await settle(.48)
        var object:=node("CampaignInteract") as Button
        if not verify(is_instance_valid(object) and object.is_visible_in_tree() and not object.disabled,token+" action in the room"):return
        verify(object.text==cases[token][int(english)],token+" object named on the button")
        var tag:=token.replace(":","-")
        await shot(tag+"-shop")
        if not await click("OpenTasks"):return
        await settle(.35)
        var row:="FindMail_"+id if node("FindMail_"+id)!=null else "FollowTask"
        verify(node("TasksToBag")!=null,token+" ordinary bag remains separate")
        await shot(tag+"-line")
        if not await click(row):return
        await settle(.43)
        var paper:=node("CampaignPaper")
        verify(is_instance_valid(paper) and paper.is_visible_in_tree() and node("CloseBag")==null,token+" one press opens the actual paper")
        verify(j.token()==token and host.view==where,token+" no decision or travel")
        print("NOTE_ROUTE ",token," ",row," paper=",is_instance_valid(paper)," bag=",node("CloseBag")!=null)
        await shot(tag+"-opened")
        if is_instance_valid(paper):
            await key(KEY_ESCAPE)
            await settle(.42)
            verify(j.token()==token and host.view==where and not is_instance_valid(host.modal),token+" cancel returns to shop")
        if is_instance_valid(host.modal):host._close()
    setup_step("maya_truth",2)
    host._shop_room("bookstore")
    await wait_ready()
    await settle(.4)
    verify(preload("res://scripts/campaign/task_slip.gd")._nearby(host.campaign)==null,"a shop choice is not an inspection")

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        quit(2)
        return
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.core.save_path="user://qa/world.json"
    host.preferences.path="user://qa/prefs.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/notes.json"
    verify(j.new_journey(),"isolated campaign")
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    host.sound.cue_played.connect(func(kind,_file):
        if kind=="paper_touch":touches+=1)
    if "--qa-shop-notes" in OS.get_cmdline_user_args():
        await shop_notes()
    elif "--qa-return-only" in OS.get_cmdline_user_args():
        await write_back()
        if is_instance_valid(host.modal):host._close()
        await card_return()
        if is_instance_valid(host.modal):host._close()
        await detour()
        if is_instance_valid(host.modal):host._close()
    elif "--qa-hints-only" in OS.get_cmdline_user_args():
        for width in [960,1280,1600]:
            root.size=Vector2i(width,width*9/16)
            await settle(.27)
            await hints()
            await settle(.28)
    else:
        await walk()
        if is_instance_valid(host.modal):host._close()
        if errors.is_empty():await other_routes()
        if is_instance_valid(host.modal):host._close()
        await hints()
        if is_instance_valid(host.modal):host._close()
        await greetings()
        if is_instance_valid(host.modal):host._close()
        await notes()
        await evenings()
    print("TOWN NOTES ",checks," errors ",errors)
    host.sound.shutdown()
    await settle(.35)
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

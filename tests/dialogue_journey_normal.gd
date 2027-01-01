extends "res://tests/five_day_playthrough.gd"
## One save, normal text, real time. All detours use the same controls as the player.
const SECOND_MAIL := {"war_letter:2":"cici_forward","old_quarrel:1":"visible"}
const CHANGE_HAND := {"war_letter:2":"cici_forward","old_quarrel:7":"visible"}
var ask_every_question:=true
var stops:=[
    "mayor:1","xanni:0",
    "cat_letter:1","cat_letter:5","food_application:1","theo:0","recipe:0","tarot_damage:2",
    "war_letter:2","blank:2","maya_fracture:1",
    "old_quarrel:1","old_quarrel:7","solmere:4","rae:2",
    "dog_gift:0","music_home:0","cover_letter:0","last_letter:0",
]
var returned:Dictionary={}
var prepared:Dictionary={}
var checked_pages:=0
var logged:Dictionary={}
var changes:=0
var bag_selects:=0
var regular_advances:=0

func run()->void:
    if not normal_text or ("--qa-ask-residents" in OS.get_cmdline_user_args())!=ask_every_question or "--qa-watch-opening" not in OS.get_cmdline_user_args() or "--fixed-fps" in OS.get_cmdline_args():
        push_error("Need the full opening, normal speed, real time and matching follow-up question mode")
        quit(1)
        return
    await super.run()

func surface()->String:
    return str(host.modal.name) if is_instance_valid(host.modal) else "clear"

func checkpoint(action:String,extra:Dictionary={})->void:
    var j=host.campaign.journey
    var row:={"ms":Time.get_ticks_msec(),"day":int(j.state.day),"action":action,"token":j.token(),
        "language":host.preferences.values.language,"scene":host.view,"surface":surface()}
    row.merge(extra)
    print("JOURNEY ",JSON.stringify(row))

func speaker_name(raw:String)->String:
    # The name tag uses Siri for both spellings in the script.
    return "Siri" if raw in ["小浣熊","Raccoon"] else raw

func read_spoken_line()->void:
    await super.read_spoken_line()
    var panel:=node("CampaignConversation")
    if not is_instance_valid(panel) or not panel.is_visible_in_tree():return
    var locale:String=host.preferences.values.language
    var index:int=panel.get_meta("campaign_page")
    var pages:Array=panel.get_node("DialogueSkim").pages[locale]
    var item:Dictionary=pages[index]
    var key_id:=str(panel.get_instance_id(),"/",locale,"/",index,"/",item.text)
    if logged.has(key_id):return
    logged[key_id]=true
    var text:String=node("SpokenLine").get_parsed_text()
    var speaker:String=node("Speaker").text
    checked_pages+=1
    verify(speaker==speaker_name(item.speaker) and text==item.text,"shown speaker and entire text match page "+str(index)+" of "+host.campaign.journey.token())
    checkpoint("read",{"page":index,"count":pages.size(),"speaker":speaker,"text":text,"group":item.group,"part":item.part,"turn":item.turn,"fragment":item.fragment})

func key(code:Key)->void:
    var panel:Control=node("CampaignConversation") if code==KEY_SPACE else null
    var next:=-1
    var scroll_before:=-1.0
    if is_instance_valid(panel):
        await read_spoken_line()
        var line:=node("SpokenLine") as RichTextLabel
        var scroll:=line.get_v_scroll_bar()
        if line.scroll_active and scroll.value<scroll.max_value-scroll.page-1:
            scroll_before=scroll.value
        var locale:String=host.preferences.values.language
        var pages:Array=panel.get_node("DialogueSkim").pages[locale]
        var at_page:int=panel.get_meta("campaign_page")
        if at_page+1<pages.size():next=at_page+1
    await super.key(code)
    if scroll_before>=0:
        var line:=node("SpokenLine") as RichTextLabel
        verify(is_instance_valid(line) and panel==node("CampaignConversation") and line.get_v_scroll_bar().value>scroll_before,"read the rest of this page before turning")
        return
    if next<0:return
    var label:String=host.campaign.journey.token()
    if not verify(is_instance_valid(panel) and panel==node("CampaignConversation"),"no exit before the last line at "+label):return
    var current_page:int=panel.get_meta("campaign_page")
    verify(current_page==next,"%s single page advance expected %d got %d"%[label,next,current_page])
    regular_advances+=1

func leave_papers()->bool:
    for i in 5:
        if not is_instance_valid(host.modal):return true
        if node("CloseFolio")!=null:await click("CloseFolio")
        else:await key(KEY_ESCAPE)
        await settle(.4)
    return verify(not is_instance_valid(host.modal),"return from paper "+surface())

func bag_choose(id:String)->bool:
    await key(KEY_B)
    await settle(.45)
    if not verify(surface() in ["MailBag","CampaignSatchel"],"satchel opens for "+id+" got "+surface()):return false
    for i:int in host._bag_entries.size():
        if str(host._bag_entries[i].id)!=id:continue
        var slot:Button=host._bag_slots[i]
        await shot("bag-%s-%s"%[id,bag_selects])
        await click_at(slot.get_global_rect().get_center())
        await settle(.5)
        if not verify(host.campaign.journey.current_id()==id,"satchel selected "+id+" at "+surface()):return false
        checkpoint("bag",{"id":id})
        bag_selects+=1
        if not await leave_papers():return false
        return verify(host.campaign.journey.current_id()==id,"the choice survives dismissing the map")
    return verify(false,"missing envelope "+id)

func pickup_second(token:String,other:String)->bool:
    var j=host.campaign.journey
    if node("DeliveryContinue")!=null:await click("DeliveryContinue")
    await wait_ready()
    if not verify(host.view=="post_office_room" and not is_instance_valid(host.modal),"second letter at post office before "+token+" got "+host.view+" "+surface()):return false
    if host.post_office_room_index==1:
        await click("ToCounter")
        await settle(1.0)
    var id:="DeskLetter_"+other
    var letter:=host.stage.get_node_or_null("CounterMailPile/"+id) as Control
    if not verify(is_instance_valid(letter),"envelope on the actual counter "+other):return false
    await click_at(letter.get_global_transform()*(letter.size*.5))
    await settle(.5)
    if not verify(surface()=="DailyMailDesk","counter closeup got "+surface()):return false
    letter=host.modal.get_node_or_null(id) as Control
    if not verify(is_instance_valid(letter),"second envelope in closeup"):return false
    await click_at(letter.get_global_transform()*(letter.size*.5))
    await settle(.8)
    if not verify(j.current_id()==other and j.state.events[other].get("collected",false),"picked up "+other):return false
    checkpoint("pickup")
    if not await leave_papers():return false
    if not await bag_choose(token.get_slice(":",0)):return false
    prepared[token]=true
    return verify(j.token()==token,"original appointment retained at "+token)

func open_current()->bool:
    var token:String=host.campaign.journey.token()
    # In the new route Arthur's first radio conversation is still on day
    # four. Interrupt it in both languages instead of inventing a visit to
    # the food truck for a reply that will not arrive until day five.
    if host.campaign.journey.state.has("sharing_week") and "solmere:4" in stops:
        stops[stops.find("solmere:4")]="radio:0"
    if SECOND_MAIL.has(token) and not prepared.has(token):
        if not await pickup_second(token,SECOND_MAIL[token]):
            await shot("pickup-failure")
            return false
    if not await super.open_current():return false
    if token=="anonymous:2" and node("CampaignConversation")!=null:
        return await return_to_speaker(token,host.preferences.values.language)
    return true

func settings_switch(locale:String)->bool:
    await key(KEY_ESCAPE)
    await settle(.3)
    if not await click("SheetAction_1"):return false
    await settle(.45)
    if not await click("Setting_language"):return false
    if not await click("Option_language_"+str(int(locale=="en"))):return false
    await settle(.4)
    if changes==0:await shot("language-menu")
    if not await click("CloseSettings"):return false
    await settle(.55)
    if not await click("SheetAction_0"):return false
    await settle(.45)
    changes+=1
    checkpoint("settings")
    if host.view in host.SHOP_INTERIORS:
        var door:=node("LeaveShop") as Button
        var exit_text:="Leave shop" if locale=="en" else "回到街上"
        var direction:="▶" if host.view=="record_store" else "◀"
        if not verify(is_instance_valid(door) and door.text==exit_text and door.get_meta("navigation_mark","")==direction,"localized store exit keeps its original direction in "+host.view):return false
        if host.view=="bookstore":
            var title:="Shop guide" if locale=="en" else "书店导览"
            if not verify(node("GuideTitle").text==title and node("ShopGuide").tooltip_text==title,"bookshop sign and tooltip follow the conversation"):return false
        var cue:=node("ShopConversation")
        var face:=node("TalkToMaya" if host.view=="bookstore" else "TalkToShopKeeper")
        if not verify(is_instance_valid(cue) and is_instance_valid(face) and cue.accessibility_name==face.accessibility_name and ("Talk" in cue.accessibility_name or "Speak" in cue.accessibility_name)==(locale=="en"),"both ways to talk use "+locale+" in "+host.view):return false
    return verify(not is_instance_valid(host.modal) and host.preferences.values.language==locale and is_equal_approx(host.preferences.text_rate(),40.) and is_equal_approx(Engine.time_scale,1.),"language changed through the pause sheet at normal speed")

func approach_with_other(token:String)->bool:
    if not await bag_choose(CHANGE_HAND[token]):return false
    if not verify(host.campaign.journey.current_id()==CHANGE_HAND[token],"refreshing a bubble never changes the selected letter"):return false
    await shot(token.replace(":","-")+"-swap-"+host.preferences.values.language)
    if not await click("ChessConversation" if token=="war_letter:2" else "ShopConversation"):return false
    var deadline:=Time.get_ticks_msec()+10000
    while not is_instance_valid(host.modal) and Time.get_ticks_msec()<deadline:await process_frame
    await settle(.45)
    if node("PresentEnvelope")!=null:
        if not await click("PresentEnvelope") or not await click("OfferToResident"):return false
        await settle(.45)
    if surface()=="ResidentDialogueCue":
        var prompt:BaseButton=host.modal.get_node("TalkPrompt")
        await click_at(prompt.get_global_rect().get_center())
        await settle(.35)
    return verify(host.campaign.journey.token()==token,"same person recovers "+token+" while carrying another letter, got "+host.campaign.journey.token()+" on "+surface())

func progress_snapshot()->Dictionary:
    var j=host.campaign.journey
    var state:Dictionary={"flags":j.state.flags.duplicate(true),"evidence":j.state.evidence.duplicate(true),"day":j.state.day,"minute":j.state.minute}
    for id:String in j.state.events:
        var event:Dictionary=j.state.events[id]
        state[id]=[event.step,event.done,event.choices.duplicate(true),event.get("collected",false)]
    return state

func return_to_speaker(token:String,language:String)->bool:
    var j=host.campaign.journey
    var panel:=node("CampaignConversation")
    if not verify(is_instance_valid(panel),"can interrupt "+token+" on "+surface()):return false
    var pages:Dictionary=panel.get_node("DialogueSkim").pages.duplicate(true)
    var stop_at:int=pages[language].size()/2
    for n in stop_at+10:
        if int(panel.get_meta("campaign_page"))==stop_at:break
        await key(KEY_SPACE)
        await settle(.3)
        if not is_instance_valid(panel) or not errors.is_empty():return false
    if not verify(int(panel.get_meta("campaign_page"))==stop_at,"reach the intended sentence "+token):return false
    await read_spoken_line()
    var original:Dictionary=pages[language][stop_at]
    if not verify(panel.get_meta("campaign_event_id","")==j.current_id(),"the original appointment belongs to "+token):return false
    var state:=progress_snapshot()
    checkpoint("pause",{"speaker":original.speaker,"text":original.text,"page":stop_at})
    var base:=token.replace(":","-")
    await shot(base+"-paused")
    var other:="en" if language=="zh" else "zh"
    for n in 3:
        var locale:String=other if n==1 else language
        if n==1:await click("CloseDialogue")
        else:await key(KEY_ESCAPE)
        await settle(.5)
        if not verify(not is_instance_valid(host.modal) and j.token()==token and state==progress_snapshot(),"interruption preserves all appointments "+token):return false
        if n>0:
            if not await settings_switch(locale):return false
        if n>0 and CHANGE_HAND.has(token):
            if not await approach_with_other(token):return false
        elif not await super.open_current():return false
        panel=node("CampaignConversation")
        if not verify(is_instance_valid(panel) and j.token()==token and panel.get_meta("campaign_event_id","")==j.current_id(),"rejoin "+token+" on "+surface()):return false
        await read_spoken_line()
        var expected:=translated_page(pages[locale],original)
        if not verify(expected>=0,"translated turn exists"):return false
        var actual:int=panel.get_meta("campaign_page")
        var page:Dictionary=pages[locale][expected]
        var text:String=node("SpokenLine").get_parsed_text()
        var who:String=node("Speaker").text
        if token=="maya_fracture:1" and "折角那份" in original.text and locale=="en":
            if not verify("bent corner" in text,"Maya is still discussing her folded copy, not the earlier performances"):return false
        checkpoint("return",{"n":n+1,"speaker":who,"text":text,"page":actual,"expected":expected,"expected_text":page.text})
        await shot(base+"-return-"+str(n+1))
        if not verify(actual==expected and who==speaker_name(page.speaker) and text==page.text and panel.get_node("DialogueSkim").pages[locale][actual].line_id==original.line_id,"same speaker and passage "+token+" in "+locale):return false
        if not verify(progress_snapshot()==state and node("ResidentInvitation")==null and not panel.has_meta("favour_page"),"no early choice, signature, invitation, new event or clue "+token):return false
    returned[token]=true
    return true

func repeat_purchase()->bool:
    var state:=progress_snapshot()
    var bones:int=host.campaign.journey.bone_count()
    for attempt in 3:
        if not verify(node("BuyBones")!=null,"still buying bones"):return false
        if attempt==0:await click("CloseBoneTrade")
        else:await key(KEY_ESCAPE)
        await settle(.5)
        if attempt>0:
            if not await settings_switch("en" if host.preferences.values.language=="zh" else "zh"):return false
        if attempt==1:await click("Enter_food_truck")
        else:await key(KEY_E)
        await wait_ready()
        checkpoint("bones")
        await shot("bones-return-"+str(attempt))
        if not verify(node("BuyBones")!=null and not host.modal.has_meta("favour_page") and host.campaign.journey.token()=="mayor:3" and bones==host.campaign.journey.bone_count() and state==progress_snapshot(),"only buy bones, no early order or kitchen shift"):return false
    return true

func operate(journey,current:Dictionary,token:String,language:String,quarrel_choice:String)->void:
    if token in stops:
        if not await return_to_speaker(token,language):
            await shot("failed-"+token.replace(":","-"))
            return
    elif token=="mayor:3":
        if not await repeat_purchase():return
    await super.operate(journey,current,token,language,quarrel_choice)

func check_inserts()->void:
    if not errors.is_empty():return
    for token:String in stops:verify(returned.has(token),"all returns completed for "+token)
    verify(bag_selects==6 and changes==2*(stops.size()+1),"all bag and settings changes")
    checkpoint("checks",{"returns":returned.size()*3,"languages":changes,"bag":bag_selects,"advances":regular_advances,"pages":checked_pages})

func finish_unsigned_round()->void:
    await super.finish_unsigned_round()
    verify(changes==2*(stops.size()+2),"the late conversation also toggles both ways")
    verify(returned.has("anonymous:2"),"the late letter also resumes at the chef before the kitchen")
    checkpoint("complete",{"returns":returned.size()*3,"languages":changes,"bag":bag_selects,"advances":regular_advances,"pages":checked_pages})

extends "res://tests/resident_story_priority.gd"
## Switch envelopes, leave a room or reload mid-sentence. No edits to player data.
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
    host.core.save_path="user://qa/return/world.json"
    host.preferences.path="user://qa/return/preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/return/journey.json"
    for n:int in [1,2]:
        await start_route("theo",n,2)
        await visit("record_store")
        await click("ShopConversation")
        await settle(.5)
        await check_waiting("Theo","theo:"+str(n),"North Shore" if english else "北岸")
    await start_route("old_quarrel",2,4)
    await visit("chess_stall")
    if host.campaign.chess_guest()=="Naonao":await click("ChessConversation")
    else:host.campaign.intercept_actor("Naonao",true)
    await settle(.45)
    await check_waiting("Naonao" if english else "闹闹","old_quarrel:2","post office" if english else "邮局")
    await start_route("radio",1,4)
    journey.state.minute=1185
    host.core.state.minute=1185
    await visit("chess_stall")
    await click("ChessConversation")
    await settle(.8)
    await check_waiting("Arthur","radio:1","radio" if english else "收音机")
    await start_route("maya_truth",1,4)
    journey.state.flags.maya_letter_permission=true
    verify(journey.select("visible"),"switch to the music application")
    await visit("bookstore")
    await click("ShopConversation")
    await settle(.45)
    await check_waiting("Maya","visible:0","post office" if english else "邮局")
    verify(not journey.state.flags.get("maya_letter_read",false),"the reminder is not permission to mark the letter read")
    await start_route("war_letter",2,3)
    await visit("chess_stall")
    await click("ChessConversation")
    await settle(.75)
    if node("PresentEnvelope")!=null:await show_carried_letter()
    await settle(.45)
    if verify(node("CampaignConversation")!=null,"Arthur at the chess stall"):
        await key(KEY_PAGEDOWN)
        var stopped:String=node("SpokenLine").text
        await key(KEY_ESCAPE)
        await settle(.3)
        verify(journey.select("cici_forward") and journey.load_journey(),"switch to cici and reload")
        await visit("chess_stall")
        await click("ChessConversation")
        await settle(.75)
        if node("PresentEnvelope")!=null:await show_carried_letter()
        await settle(.5)
        verify(journey.token()=="war_letter:2" and node("CampaignConversation")!=null and node("SpokenLine").text==stopped,"rejoin Arthur instead of playing chess or showing another letter")
        await shot("arthur-after-switch")
    await start_route("recipe",3,2)
    await visit("food_truck")
    host.campaign.open_current(false,true)
    await settle(.5)
    if verify(node("CampaignConversation")!=null and node("SpokenLine")!=null,"Xianyu starts the photo handoff"):
        var photo_line:String=node("SpokenLine").text
        await key(KEY_ESCAPE)
        await settle(.3)
        verify(journey.load_journey() and journey.token()=="recipe:3" and not journey.state.evidence.has("food_truck_photo"),"leaving before the gift keeps it with Xianyu")
        host.campaign.open_current(false,true)
        await settle(.5)
        verify(node("CampaignConversation")!=null and node("SpokenLine")!=null and node("SpokenLine").text==photo_line,"return to the same sentence at the hatch")
        for turn in 12:
            if node("KeptPhotoViewer")!=null:break
            if node("CampaignConversation")!=null:await click("AdvanceDialogue")
            else:await settle(.1)
        if verify(node("KeptPhotoViewer")!=null and journey.state.evidence.has("food_truck_photo"),"Xianyu hands over the print"):
            await click("SheetAction_0")
            await settle(.4)
            if verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="after_trial","the kitchen is optional after the photo"):
                await click(host.modal.advance_name)
                await settle(.3)
                var paused:String=node("SpokenLine").text
                await key(KEY_ESCAPE)
                await settle(.3)
                verify(journey.load_journey() and journey.state.events.recipe.done,"reload after the photo")
                host._food_truck_offer()
                await settle(.55)
                verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="after_trial" and host.modal.get_meta("turn",-1)==1 and node("SpokenLine").text==paused,"resume the kitchen invitation before deciding")
                await shot("kitchen-after-photo")
    await start_route("tarot_damage",2,2)
    await visit("tarot_shop")
    journey.state.events.tarot_damage.done=true
    journey.state.events.tarot_damage.step=3
    host.campaign.Invitation.offer(host,"cards",host.campaign._take_up_cards)
    await settle(.45)
    var line:String=node("SpokenLine").text
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(journey.load_journey(),"reload after leaving before Xia offered a card")
    await click("ShopConversation")
    await settle(.45)
    if verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="cards" and node("SpokenLine").text==line,"no invented previous invitation"):
        await click(host.modal.advance_name)
        var xia:String=node("SpokenLine").text
        await key(KEY_ESCAPE)
        await settle(.3)
        await click("ShopConversation")
        await settle(.45)
        verify(node("ResidentInvitation")!=null and node("SpokenLine").text==xia,"Xia resumes her offer")
        await shot("xia")
        await answer_invitation("later")
        await settle(.4)
        await click("ShopConversation")
        await settle(.4)
        verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="cards_return","only a completed invitation opens the return exchange")
        if await answer_invitation("book"):
            await settle(.55)
            await check_answer_book()
    await late_letter(2,"food_truck","Enter_food_truck")
    await late_letter(3,"tarot_shop","ShopConversation")
    await start_route("offer",0,1)
    await visit("food_truck")
    host._food_truck_offer()
    await settle(.45)
    await click(host.modal.advance_name)
    var chat:String=node("SpokenLine").text
    await key(KEY_ESCAPE)
    await settle(.3)
    host._food_truck_offer()
    await settle(.5)
    verify(host.modal.get_meta("favour_page",-1)==1 and node("SpokenLine").text==chat,"ordinary kitchen invitation resumes at Anne")
    await check_chef_chat()
    await check_dog_at_chess()
    await swap_language()
    await switch_record_language()
    for receipt:String in host.campaign.ROUND_VISITS:await check_followup(receipt)
    print("TALK_DETOURS ",checks," checks / ",errors.size()," failures")
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func check_answer_book()->void:
    if not verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="answer_book","ask about the book"):return
    await click("AdvanceDialogue")
    await settle(.3)
    var sentence:String=node("SpokenLine").text
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(journey.load_journey(),"reload after asking about the book")
    await click("TalkToShopKeeper")
    await settle(.5)
    if not verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="answer_book" and host.modal.get_meta("turn",0)==1 and node("SpokenLine").text==sentence,"resume Xia's answer instead of offering cards"):return
    await shot("book-reply")
    await answer_invitation("accept")
    await settle(.5)
    verify(node("AnswerBook")!=null and host.campaign.paused_exchange("answer_book").is_empty(),"reading the book clears the question")

func late_letter(step:int,place:String,button:String)->void:
    await start_route("anonymous",step,5)
    for prior:String in ["tarot_damage","mayor"]:
        journey.state.events[prior].step=journey.event(prior).steps.size()
        journey.state.events[prior].done=true
    await visit(place)
    host.campaign.open_current(false,true)
    if not await show_carried_letter():return
    await settle(.45)
    if not verify(node("CampaignConversation")!=null,"late delivery at "+place):return
    if step==2:await key(KEY_PAGEDOWN)
    var sentence:String=node("SpokenLine").text
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(journey.select("dog_gift") and journey.load_journey(),"change envelope after late delivery at "+place)
    host.campaign.sync_time()
    verify(host.core.state.minute==540 and host.campaign.can_enter_shop(place),"early appointment remains accessible at "+place)
    await visit(place)
    if not await click(button):return
    await settle(.6)
    if not verify(node("PresentEnvelope")!=null,"late letter before leisure at "+place+" got "+str(host.modal)+" on "+journey.token()):return
    if not await show_carried_letter():return
    await settle(.45)
    verify(journey.token()=="anonymous:"+str(step) and node("CampaignConversation")!=null and node("SpokenLine").text==sentence,"return to unsent letter at "+place)
    verify(not journey.state.events.anonymous.choices.has(str(step)) and not journey.state.events.dog_gift.done,"neither envelope signed on re-entry")
    if place=="food_truck":
        await key(KEY_ESCAPE)
        await settle(.5)
        var invitation:Control=host.campaign.target
        if not verify(is_instance_valid(invitation) and invitation.is_visible_in_tree() and invitation.get_meta("step","")==journey.token(),"street action follows the resumed envelope"):return
        if not verify(invitation.has_meta("street_speaker") and invitation.get_meta("street_speaker").get_ref()==host.resident_portrait("咸鱼"),"chef owns the second handoff"):return
        await shot("late-truck-again")
        if not await click("CampaignInteract"):return
        if not await show_carried_letter():return
        await settle(.45)
        if not verify(node("CampaignConversation")!=null and node("SpokenLine").text==sentence,"second return to the same line without leaving the street"):return
    await shot("late-"+place)
    if not await finish_speech():return
    verify(journey.state.events.anonymous.choices.has(str(step)) and not host.campaign.paused_delivery_at(place),"only signing ends the appointment at "+place)
    verify(journey.select("dog_gift") and not host.campaign.shop_open(place),"normal opening hours after handing over the letter at "+place)

func check_dog_at_chess()->void:
    await start_route("offer",0,1)
    journey.state.minute=850
    host.core.state.minute=850
    await visit("chess_stall")
    if not verify(host.campaign.chess_guest()=="南星","Star South's afternoon at the chess stall"):return
    if not await click("ChessConversation"):return
    await settle(.7)
    if not verify(node("ChessInvitation")!=null,"the dog speaks first"):return
    await click(host.modal.advance_name)
    await settle(.35)
    var paused:String=node("SpokenLine").text
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(journey.load_journey(),"reload while Anne replies to Star South")
    if not await click("ChessConversation"):return
    await settle(.7)
    if not verify(node("ChessInvitation")!=null and host.modal.get_meta("dog_page",-1)==1 and node("SpokenLine").text==paused,"resume Anne's reply before choosing a game"):return
    await shot("chess-reply")
    for i in 5:
        if node("Choice_no")!=null:break
        if not await click(host.modal.advance_name):return
    if not await click("Choice_no"):return
    await settle(.4)
    verify(host.campaign.paused_exchange("chess_dog").is_empty() and journey.token()=="offer:0","declining leaves the mail alone and clears the invitation")

func check_chef_chat()->void:
    for i in 8:
        if node("Choice_chat")!=null:break
        if not await click(host.modal.advance_name):return
    if not await click("Choice_chat"):return
    await settle(.7)
    if not verify(is_instance_valid(host.modal) and host.modal.has_meta("chef_page"),"ask the cook to chat"):return
    await click(host.modal.advance_name)
    await settle(.5)
    var paused:String=node("SpokenLine").text
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(journey.load_journey(),"reload during the cook's story")
    host._food_truck_offer()
    await settle(.75)
    verify(is_instance_valid(host.modal) and host.modal.get_meta("chef_page",-1)==1 and node("SpokenLine").text==paused,"stay in the cook's story instead of asking for help again")

func check_waiting(person:String,token:String,word:String)->void:
    if not verify(node("CampaignConversation")!=null,"waiting at "+token):return
    var lines:PackedStringArray=[]
    var paper:Control=host.modal
    for page:int in paper.get_node("DialogueSkim").pages[paper.locale].size():
        if page>0:
            await key(KEY_PAGEDOWN)
            await settle(.15)
        verify(node("Speaker").text==person and paper.get_meta("campaign_page")==page,"same speaker throughout reminder "+token)
        lines.append(node("SpokenLine").get_parsed_text().strip_edges())
    print("WAITING ",token," ",person," "," ".join(lines))
    verify(journey.token()==token and word in " ".join(lines),"unfinished errand stays with "+person+" at "+token)
    await shot(token.replace(":","-"))
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(journey.token()==token and not is_instance_valid(host.modal),"reminder only "+token)

func check_followup(receipt:String)->void:
    var c=host.campaign
    var actor:String=c.ROUND_VISITS[receipt][0]
    var event_id:=receipt.get_slice(":",0)
    var entry:int=int(receipt.get_slice(":",1))
    var date:int=journey.event(event_id).day
    await start_route(event_id,entry,date)
    verify(c._round_conversation(actor).is_empty(),"nothing to recall before signing "+receipt)
    var state:Dictionary=journey.state.events[event_id]
    state.choices[str(entry)]={"heard":true}
    state.step=entry+1
    state.done=state.step>=journey.event(event_id).steps.size()
    verify(journey.save(),"seed a signed receipt "+receipt)
    await visit("record_store" if actor=="record_clerk" else "community_center")
    var paused:=""
    for attempt in 2:
        var lines:Array=c._resident_after_work(actor)
        if not verify(not lines.is_empty(),"resident has an unfinished memory "+receipt):return
        var key_id:String=c._news_key(actor,lines[0].zh)
        c._talk({"speaker":c.ACTORS[actor],"ambient":true,"casual":true,"news_key":key_id,"turns":lines},Callable(),true)
        await settle(.42)
        if attempt==0:
            if lines.size()>1:await key(KEY_PAGEDOWN)
            paused=node("SpokenLine").text
            await key(KEY_ESCAPE)
            await settle(.34)
            verify(journey.load_journey() and receipt not in c.heard_round_visits(),"interrupted chat is not heard "+receipt)
        else:
            verify(node("SpokenLine").text==paused,"same memory when returning "+receipt)
            await finish_speech()
            verify(journey.load_journey() and receipt in c.heard_round_visits() and c._round_conversation(actor).is_empty(),"only the last line completes a memory "+receipt)
            verify(not journey.state.get("conversation_stops",{}).has("visit/"+c.ACTORS[actor]),"completed chat clears its bookmark "+receipt)

func switch_record_language()->void:
    await start_route("cat_letter",0,2)
    journey.state.minute=630
    host.core.state.minute=630
    verify(journey.save(),"keep the record store visit at half past ten")
    await visit("record_store")
    if not await click("TalkToShopKeeper"):return
    await settle(.45)
    if not verify(is_instance_valid(host.modal) and host.modal.get_meta("supplied_actor","")=="record_clerk","ordinary conversation with Xanni before reading the cat letter"):return
    var original:="Did she apologize afterward?" if english else "她吵完会道歉吗？"
    var expected:="她吵完会道歉吗？" if english else "Did she apologize afterward?"
    for i in 6:
        if node("SpokenLine")==null or node("SpokenLine").get_parsed_text()==original:break
        await click(host.modal.advance_name)
        await settle(.35)
    if not verify(node("SpokenLine")!=null and node("SpokenLine").get_parsed_text()==original,"reach Anne after a line of different lengths"):return
    await key(KEY_ESCAPE)
    await settle(.45)
    verify(journey.load_journey(),"reload Xanni at the interrupted turn")
    host.preferences.values.language="zh" if english else "en"
    await visit("record_store")
    if await click("ShopConversation"):
        await settle(.45)
        verify(node("SpokenLine")!=null and node("SpokenLine").get_parsed_text()==expected and node("Speaker").text=="Anne","after a language switch resume Anne and not a fragment of Xanni")
        await shot("xanni-return")
        await key(KEY_ESCAPE)
        await settle(.4)
    host.preferences.values.language="en" if english else "zh"

func swap_language()->void:
    await start_route("mayor",1,1)
    await visit("community_center")
    host.campaign.intercept_actor("community",true)
    if not await show_carried_letter():return
    await settle(.42)
    await key(KEY_PAGEDOWN)
    if not verify(node("CampaignConversation")!=null,"conversation at cici"):return
    var panel=host.modal
    var pages:Dictionary=panel.get_node("DialogueSkim").pages
    var before:Dictionary=pages[panel.locale][int(panel.get_meta("campaign_page"))]
    var other:="zh" if english else "en"
    var expected:Dictionary={}
    for part:Dictionary in pages[other]:
        if part.group!=before.group:continue
        expected=part
        if part.part>=before.part:break
    await key(KEY_ESCAPE)
    await settle(.3)
    host.preferences.values.language=other
    verify(journey.load_journey(),"reload before switching language")
    host.campaign.intercept_actor("community",true)
    if node("PresentEnvelope")!=null:await show_carried_letter()
    await settle(.43)
    verify(not expected.is_empty() and node("CampaignConversation")!=null and node("Speaker").text==expected.speaker and node("SpokenLine").get_parsed_text()==expected.text,"language change keeps the speaking turn")
    verify(journey.delivery_record("mayor:4").is_empty() and journey.token()=="mayor:1","no signature from translation")
    host.preferences.values.language="en" if english else "zh"

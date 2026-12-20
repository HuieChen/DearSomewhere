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
    await start_route("recipe",2,2)
    await visit("food_truck")
    host.campaign.open_current(false,true)
    await settle(.5)
    if verify(node("ResidentInvitation")!=null,"trial invitation"):
        await click(host.modal.advance_name)
        var paused:String=node("SpokenLine").text
        await key(KEY_ESCAPE)
        await settle(.3)
        verify(journey.load_journey(),"reload at the hatch")
        host.campaign.open_current(false,true)
        await settle(.55)
        verify(host.modal.get_meta("turn",-1)==1 and node("SpokenLine").text==paused,"resume the trial invitation before deciding")
        await shot("trial")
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
    await swap_language()
    for receipt:String in host.campaign.ROUND_VISITS:await check_followup(receipt)
    print("TALK_DETOURS ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func check_waiting(person:String,token:String,word:String)->void:
    if not verify(node("CampaignConversation")!=null,"waiting at "+token):return
    print("WAITING ",token," ",node("Speaker").text," ",node("SpokenLine").text)
    verify(journey.token()==token and node("Speaker").text==person and word in node("SpokenLine").text,"unfinished errand stays with "+person+" at "+token)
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

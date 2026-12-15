extends "res://tests/resident_mail_guidance.gd"
## Staged checkpoints, then routed key and pointer events with a private save.
const Stories=preload("res://scripts/campaign/round_replies.gd")
var taps:Array[String]=[]

func stage(id:String,step:int)->void:
    stage_event(id,step)
    var j=host.campaign.journey
    j.state.intro_seen=true
    for dep:String in j.event(id).get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()

func branches()->void:
    var c=host.campaign
    var j=c.journey
    var manuscript:Dictionary=j.catalog.duplicate(true)
    for token:String in Stories.THANKS:
        var id:=token.get_slice(":",0)
        var ix:=token.get_slice(":",1)
        for name_tag:String in Stories.THANKS[token]:
            j.new_journey()
            stage(id,int(ix))
            var actor:String=c.ACTORS.find_key(name_tag)
            var event:Dictionary=j.state.events[id]
            var w:={"asked":[name_tag],"hypothesis":name_tag}
            event.work[ix]=w
            w.heard_directions=[name_tag]
            verify(Stories.visit(c,actor).is_empty(),"still carrying "+token+name_tag)
            event.choices[ix]={"heard":true}
            if id!="anonymous":
                event.done=true
                event.step=j.event(id).steps.size()
            w.erase("heard_directions")
            verify(Stories.visit(c,actor).is_empty(),"an attempt is not a conversation "+token+name_tag)
            w.heard_referrals=[name_tag]
            if c.NEW_ANONYMOUS_WITNESSES.has(token):
                verify(Stories.visit(c,actor).is_empty(),"old anonymous attempts cannot supply new clues")
                w.heard_directions=[name_tag]
            var lines:Array=Stories.visit(c,actor)
            if verify(lines.size()==3,"heard and delivered "+token+name_tag):
                verify(lines[0].speaker==name_tag and lines[1].speaker=="Anne" and not lines[2].en.is_empty(),"speaker "+token)
                j.state.heard_town_news={c._news_key(actor,lines[0].zh):true}
                verify(Stories.visit(c,actor).is_empty(),"heard once "+name_tag)
    j.new_journey()
    stage("dog_gift",0)
    j.state.events.returned_mayor.done=true
    j.state.flags.mayor_reply="ask"
    var yes:String=j.current_step().turns.front().zh
    j.state.flags.mayor_reply="decline"
    var no:Dictionary=j.current_step().turns.front()
    verify(yes!=no.zh and "野餐" in no.zh and "picnic" in no.en,"a declined entry stays declined")
    stage("dog_gift",4)
    for choice:String in ["garden","desk"]:
        j.state.events.dog_gift.choices["1"]={"choice":choice}
        verify(choice in j.current_step().turns.front().en.to_lower(),"photo on file "+choice)
    stage("old_quarrel",7)
    for route:String in ["contact","hold"]:
        j.state.flags.quarrel_route=route
        var before:int=j.current_step().turns.size()
        if route=="contact":j.state.events.old_quarrel.choices["3"]={"heard":true}
        else:j.state.events.old_quarrel.choices["4"]={"choice":"resume"}
        verify(j.current_step().turns.size()==before+1,"confirmed "+route)
    stage("anonymous",3)
    j.state.day=4
    var at_shop:Dictionary=j.current_step()
    verify(at_shop.place=="tarot_shop" and "周三" in at_shop.turns.front().zh and "糖" not in at_shop.turns.back().zh,"late handoff, no hearsay")
    stage("performance",0)
    verify("风" in j.current_step().optional_question[0],"no battery clue")
    j.state.events.anonymous.choices["1"]={"heard":true}
    verify("风" not in j.current_step().optional_question[0],"battery clue retained")
    for value:Variant in [null,"123",[200],[200,400,501,800],[200,false,400],[200,-1,400],[200,NAN,500],[500,951,600]]:
        verify(Stories.read_phrase({"knocks":value}).is_empty(),"ignore invalid phrase")
    verify(j.catalog==manuscript,"authored lines unchanged")

func unsigned_rounds()->void:
    var j=host.campaign.journey
    for order:Array in [[1,2,3],[2,1,3],[3,1,2],[1,3,2],[2,3,1],[3,2,1]]:
        j.new_journey()
        stage("anonymous",0)
        for index:int in order:
            if not verify(j.sort_unsigned(index),"choose "+str(order)):return
            var step:Dictionary=j.current_step()
            var new_facts:Array[String]=[]
            var heard:Array=j.mail_turns(step.turns,new_facts)
            var lines:=str(heard)
            if index==1:
                verify(("剩下的" in lines)==(order.back()!=1),"no remaining envelopes at last stop")
            if index==3:
                verify("糖" not in lines and "sugar" not in lines,"no tea hint when unknown")
                verify(("Xianyu" in lines)==(order.find(2)<order.find(3)),"only refer to a prior meal stop")
            var err:String=j.submit(j.token(),{"heard":true,"heard_mail":new_facts},step.place)
            if not verify(err.is_empty() and j.load_journey(),"round saved "+str(order)+err):return
        var last:int=order.back()
        verify(j.state.events.anonymous.done,"three signed "+str(order))
        verify(["","宇星晴","餐车","夏透明"][last] in j.journal_note("anonymous",false),"last visit "+str(order))
        verify(["","Yu Xingqing","Xianyu","Xia Touming"][last] in j.journal_note("anonymous",true),"last visit EN "+str(order))
        j.state.events.anonymous.choices[str(last)].erase("last_stop")
        verify("最后" not in j.journal_note("anonymous",false),"legacy receipt order unknown")

func read_through()->void:
    for i in 22:
        if not node("CampaignConversation"):break
        await key(KEY_SPACE)
        await settle(.15)
    await settle(.55)

func ask_maya()->void:
    var c=host.campaign
    var j=c.journey
    j.new_journey()
    stage("offer",1)
    host.core.state.minute=720
    j.state.minute=720
    host._shop_room("bookstore")
    await wait_ready()
    if not await click("ShopConversation"):return
    await settle(.55)
    if node("PresentEnvelope"):await click("PresentEnvelope")
    if not await click("OfferToResident"):return
    await settle(.55)
    await read_through()
    if not verify("Maya" in j.work("offer").get("heard_referrals",[]),"actually asked Maya"):return
    verify("试笔纸" in str(j.current_step().turns),"Anne can recall the pen tester")
    var err:String=j.submit("offer:1",{"heard":true},j.current_step().place)
    if not verify(err.is_empty() and j.load_journey(),"delivery saved "+err):return
    stage("portfolio",0)
    host.core.state.minute=785
    j.state.minute=785
    host._shop_room("bookstore")
    await wait_ready()
    var reply:Array=Stories.visit(c,"bookseller")
    if not verify(reply.size()==3,"Maya remembers after a reload"):return
    for attempt in 2:
        if not await click("ShopConversation"):return
        await settle(.6)
        var talk=node("CampaignConversation")
        if not verify(talk!=null and reply[0]["en" if en else "zh"] in talk._spoken.get_parsed_text(),"the right neighbour remembers"):return
        if attempt==0:
            await shot("maya")
            await key(KEY_ESCAPE)
            await settle(.6)
            verify(Stories.visit(c,"bookseller").size()==3,"unfinished story can be heard again")
        else:await read_through()
    verify(j.load_journey() and Stories.visit(c,"bookseller").is_empty(),"completion survives reload without replay")

func last_page()->bool:
    var j=host.campaign.journey
    host.campaign._start_conversation(j.current_step())
    await settle(.55)
    for i in 20:
        var ask:=node("AskResident")
        if ask and ask.is_visible_in_tree():return true
        if not node("CampaignConversation"):break
        await key(KEY_SPACE)
        await settle(.12)
    return verify(false,"question reached "+j.token())

func rhythm()->void:
    var j=host.campaign.journey
    j.new_journey()
    stage("theo",3)
    host.core.state.minute=825
    j.state.minute=825
    host._shop_room("record_store")
    await wait_ready()
    if not await last_page():return
    if not await click("TableBeat"):return
    await key(KEY_ESCAPE)
    await settle(.6)
    if not verify(j.load_journey() and j.token()=="theo:3" and not j.work("theo").get("bookmark",{}).has("knocks"),"one tap earns nothing"):return
    if not await last_page():return
    taps.clear()
    await click("TableBeat")
    var beat=node("TableBeat")
    if not verify(beat and beat.draft.size()==1,"first downbeat"):return
    await key(KEY_SPACE)
    await settle(.27)
    await key(KEY_ENTER)
    await click("TableBeat")
    if not verify(is_instance_valid(beat) and beat.phrase.size()==3 and beat.replying,"four notes via mouse and keyboard"):return
    var pattern:Array=beat.phrase.duplicate()
    verify(pattern[1]>pattern[0],"own pauses recorded")
    await settle(.45)
    await shot("theo")
    await settle(4.2)
    verify(beat.answered and beat.index==4 and j.token()=="theo:3","Theo answers without advancing")
    print("THEO ",pattern," ",taps)
    verify(taps.size()==(0 if host.sound.muted else 8),"Theo audio follows settings")
    verify(host.sound.muted or (taps.count("wood")==4 and taps.count("chess_stone")==4),"both sets of four notes")
    verify(beat.finger.stream!=null and beat.answer.stream!=null and beat.finger.bus==host.sound.SFX_BUS,"both instrument samples routed")
    verify(root.gui_get_focus_owner()==node("AdvanceDialogue"),"reading resumes after the last beat")
    await key(KEY_ESCAPE)
    await settle(.55)
    if not verify(j.load_journey() and Stories.read_phrase(j.work("theo").get("bookmark",{}))==pattern,"finished rhythm bookmarked"):return
    if not await last_page():return
    await click("AdvanceDialogue")
    await wait_ready()
    if not verify(j.load_journey() and Stories.read_phrase(j.state.events.theo.choices.get("3",{}))==pattern,"only the signed card travels"):return
    verify("四下" in j.journal_note("theo",false) and "four beats" in j.journal_note("theo",true),"my rhythm travels into the diary")
    stage("performance",0)
    j.state.evidence.recording_promised=true
    host.core.state.minute=1050
    j.state.minute=1050
    host.core.state.location="lookout"
    host._world("lookout")
    await wait_ready()
    if not await last_page():return
    beat=node("TableBeat")
    if not verify(beat and beat.visible and beat.by_rae and beat.phrase==pattern,"Rae recognises this exact rhythm"):return
    await shot("rae-invite")
    taps.clear()
    await click("TableBeat")
    await settle(.3)
    await shot("rae")
    await settle(4.6)
    verify(beat.answered and beat.index==4 and j.token()=="performance:0","four notes, never auto-advance")
    print("RAE ",beat.phrase," ",taps)
    verify(taps.size()==(0 if host.sound.muted else 4),"Rae respects mute")
    await click("AdvanceDialogue")
    await wait_ready()
    verify(j.load_journey() and j.token()=="performance:1" and "四下" in j.journal_note("performance",false),"only a heard reply earns the recollection")
    stage("performance",0)
    j.state.events.performance.choices.erase("0")
    verify("四下" not in j.journal_note("performance",false),"no recollection before listening")
    if not await last_page():return
    await click("TableBeat")
    await key(KEY_ESCAPE)
    await settle(.55)
    verify(not j.state.events.performance.choices.has("0"),"leaving while Rae taps is not a receipt")
    j.state.events.theo.choices["3"].erase("knocks")
    if not await last_page():return
    verify(not node("TableBeat").visible,"no recording, no invitation")
    await click("AskResident")
    await settle(.45)
    await shot("wind")
    await read_through()
    verify(j.token()!="performance:0","can always skip playing")

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    var folder:="user://qa/replies-%d/"%Time.get_ticks_usec()
    host.campaign.journey.path=folder+"campaign.json"
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"prefs.json"
    host.core.new_game()
    host.sound.set_muted("--mute" in OS.get_cmdline_user_args())
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind in ["wood","chess_stone"]:
            var strip=node("TableBeat")
            if not is_instance_valid(strip):return
            var player=strip.get_node_or_null(kind)
            print("KNOCK ",kind," ",_sample," playing=",player!=null and player.playing)
            if player!=null and player.playing:taps.append(kind))
    branches()
    unsigned_rounds()
    await ask_maya()
    await rhythm()
    host._close()
    await wait_ready()
    await settle(.8)
    print("ROUND_REPLIES ",checks," failures=",errors)
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)

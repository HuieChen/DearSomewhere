extends "res://tests/dialogue_return_matrix.gd"
## Branch fixtures do not count as continuous playthroughs.
const Detours=preload("res://scripts/campaign/round_conversations.gd")
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/curiosity/world.json"
    host.preferences.path="user://qa/curiosity/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/curiosity/campaign.json"

    verify(root.size==Vector2i(1280,720) if english else root.size==Vector2i(960,540),"requested viewport")
    var words:Array=[]
    Detours.on_the_way(words,{"events":{}},"food_application:3")
    verify(words.is_empty(),"no second destination after learning where Theo went")
    Detours.on_the_way(words,{"events":{"recipe":{"choices":{"3":{"stayed_to_talk":true}}}}},"solmere:4")
    verify(words.is_empty(),"no unprompted change of subject while telling Arthur's story")
    await compare_notes()
    await back_at_the_shop()
    for token:String in Detours.SIDE_NOTES:
        await get_to_know(token)
    print("TOWN CURIOSITY ",en_locale," ",checks," ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))

func compare_notes()->void:
    var c=host.campaign
    await start_route("rae",1,4)
    await wait_ready()
    verify(c.resident_cue("lookout")=="news","same bubble for a witness and the addressee")
    verify(c.pencilled_stop()=="","no route from an unexamined address")
    var before:Dictionary=journey.state.duplicate(true)
    if await click("OpenTasks"):
        await settle(.4)
        await shot("check")
        if await click("NextEvidence"):
            await settle(.36)
            await shot("hint")
            if await click("AskForDirection"):
                await settle(.36)
                verify(host.modal.get_meta("clue_level")==1,"a separate place hint keeps the observation")
                await click("FoldDirection")
                await settle(.32)
            for n in [2,3,5]:
                if not await click("NextEvidence"):break
                await settle(.25)
                verify(host.modal.get_meta("clue_level")==n,"no accidental solution")
            await shot("before-reveal")
            if await click("PreviousEvidence"):
                await settle(.25)
                verify(host.modal.get_meta("clue_level")==3,"return to the clue")
                await key(KEY_BACKSPACE)
                await settle(.25)
                verify(host.modal.get_meta("clue_level")==2,"keyboard back, never forward")
            await shot("step-back")
        await key(KEY_ESCAPE)
        await settle(.32)
        verify(before==journey.state,"hints do not give credit or reveal a stop")
    verify(not c._recognised_signature() and "Rae" not in c.round_question(),"no signature before inspecting the loan slip")
    journey.state.events.rae.choices["0"].seen=[0,1]
    verify(c._recognised_signature() and "Rae" in c.round_question(),"remember the actual signature")
    verify(c.TaskSlip.Reasoning.page(c).is_empty(),"never ask to solve a signed slip twice")
    verify(c.pencilled_stop()=="","a signature is not an address")
    # After offering the envelope, an interrupted visit resumes as a
    # conversation. Neither return should require another handoff.
    for pair in [["blank",3,"chen","等车的人","passenger"],["rae",4,"rae","Rae","Rae"]]:
        await start_route(pair[0],2,pair[1])
        journey.state.events[pair[0]].choices["1"]={"choice":pair[2]}
        var return_text:String=c._task_summary()
        verify(pair[4 if english else 3] in return_text and "递" not in return_text and "Show" not in return_text,"resume the conversation "+return_text)
    await start_route("old_quarrel",1,4)
    await wait_ready()
    var work:Dictionary=journey.state.events.old_quarrel.work
    work["1"]={"heard_referrals":["Maya"]}
    verify(c.pencilled_stop()=="","a rubbed-out word gives no town location")
    for both in [["Xanni","Maya"],["Maya","Xanni"]]:
        work["1"].heard_referrals=both
        verify(c.pencilled_stop()=="chess_stall","same destination in either order")
        verify(c.LETTER_REFERRALS["old_quarrel:1"].Xanni[int(english)] in c.round_question(),"preserve the precise testimony")
        verify(c.map_letter_notes().size()==2,"the second witness is still available")
    await try_stop("chess_stall","witness")
    await start_route("anonymous",0,3)
    await wait_ready()
    c.open_current()
    await settle(.5)
    await shot("map-first")
    var sheet:=node("MapEnvelope1")
    var stand:=node("Map_market")
    if not verify(sheet!=null and stand!=null,"mail and market are on the same paper map"):return
    await slide_on_desk(sheet.get_global_rect().get_center(),stand.get_global_rect().get_center())
    await settle(.48)
    await shot("pencil")
    verify(journey.token()=="anonymous:1" and c.current_hunch()=="market" and host.view=="post_office_room","pencil only on the envelope")
    await key(KEY_ESCAPE)
    await settle(.39)
    verify(c.pencilled_stop()=="market","wrong guess is just as actionable")
    await try_stop("market","hunch")
    verify(journey.work("anonymous").get("hypothesis","")=="market","the trip never rewrites the pencil note")
    journey.state.events.anonymous.work["1"].heard_directions=["咸鱼"]
    verify(c.pencilled_stop()=="lookout" and c.current_hunch()=="market","use the witness without erasing my guess")
    await try_stop("lookout","correction")
    verify(c.current_hunch()=="market" and c.pencilled_stop()=="","the earlier guess does not send me back")
    for number in [2,3]:
        await start_route("anonymous",0,3)
        if not verify(journey.sort_unsigned(number),"sort remaining letter "+str(number)):continue
        c._refresh_task_caption()
        await wait_ready()
        if not await click("OpenTasks"):continue
        await settle(.39)
        check_note(number)
        await shot("unsigned-"+str(number))
        await key(KEY_ESCAPE)
        await settle(.33)

func check_note(number:int)->void:
    var label:=node("CurrentTask") as Label
    var original:String=host.campaign.SORTING_NOTES[number-1][int(english)]
    verify(host.campaign.round_question()==original,"preserve the full address "+str(number))
    if not verify(label!=null,"address on the slip "+str(number)):return
    verify(label.text==host.campaign.TaskSlip.UNSIGNED_INK[number-1][int(english)] and label.get_line_count()==2 and label.get_visible_line_count()==2,"one two-line note "+str(number)+" "+label.text)
    verify(node("TaskContinuation1")==null,"one action per envelope "+str(number))

func try_stop(dest:String,tag:String)->void:
    var earlier:String=journey.token()
    if not await click("OpenTasks"):return
    await settle(.42)
    await shot(tag)
    if tag=="hunch":check_note(1)
    if not await click("FollowPencil"):
        await key(KEY_ESCAPE)
        return
    await wait_ready()
    await settle(.35)
    verify(host.campaign.at(dest),"arrived via the same street as the map "+tag)
    verify(host.campaign.pencilled_stop()=="","stop offering a trip when already there")
    verify(journey.token()==earlier and not is_instance_valid(host.modal),"no automatic handoff "+tag)
    await shot(tag+"-arrived")

func back_at_the_shop()->void:
    var script_copy:Dictionary=journey.event("anonymous").steps[3].duplicate(true)
    for day in [3,4,5]:
        await start_route("anonymous",3,day)
        host.core.state.day=day
        var j=journey.state.events.anonymous
        j.choices["0"]={"first":3,"seen":[0]}
        if day==5:j.work["3"]={"read_shop_note":true,"hypothesis":"community_center"}
        verify(journey.save() and journey.load_journey(),"unsigned letter in bag, day "+str(day))
        var step:Dictionary=journey.current_step()
        if day==3:
            verify(step.place=="community_center" and step.turns[1].zh==script_copy.turns[1].zh and step.turns[1].en==script_copy.turns[1].en,"Wednesday at the stall uses the original question")
            continue
        verify(step.place=="tarot_shop" and "铺蓝布" in step.lines[1] and "社区中心" in step.lines[2],"shop conversation on day "+str(day))
        verify(step.lines[1]==step.turns[1].zh and step.lines[2]==step.turns[2].zh and step.turns[3].en==script_copy.turns[3].en,"question, answer and tea detail")
        verify(journey.event("anonymous").steps[3]==script_copy,"a late stop never edits the original scene")
    await visit("tarot_shop")
    await launch(false,-1)
    var panel=node("CampaignConversation")
    if not verify(panel!=null,"late letter opens at the shop"):return
    var question:=false
    var reply:=false
    for page in 12:
        var ink:=node("SpokenLine") as RichTextLabel
        await RenderingServer.frame_post_draw
        verify(ink.get_content_height()<=ink.size.y+1,"shop dialogue fits page "+str(page))
        var line:String=ink.get_parsed_text().replace("\n"," ")
        if host._tr("铺蓝布","blue tablecloth") in line:
            question=true
            await shot("shop-question")
        if host._tr("社区中心","community center") in line:
            reply=true
            await shot("shop-answer")
            break
        if page+1>=panel.get_node("DialogueSkim").pages[en_locale].size():break
        await key(KEY_PAGEDOWN)
        await settle(.23)
    verify(question and reply,"Xia explains the Wednesday stop from her shop")
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(journey.token()=="anonymous:3" and not journey.state.events.anonymous.choices.has("3"),"asking about Wednesdays is not delivery")

func get_to_know(token:String)->void:
    var id:=token.get_slice(":",0)
    var n:=int(token.get_slice(":",1))
    var event:Dictionary=journey.event(id)
    await start_route(id,n,int(event.day))
    var s:Dictionary=journey.state
    var progress:Dictionary=s.events[id]
    progress.choices.clear()
    verify(Detours.option(s,token).is_empty(),"no question from a clue never seen "+token)
    progress.choices["0"]={"seen":[0],"case_verified":true}
    if not verify(journey.save() and journey.token()==token,"available now "+token):return
    var note:String=Detours.SIDE_NOTES[token][int(english)]
    var c=host.campaign
    verify(note not in c._letter_history(english),"no note before talking "+token)
    await visit(event.steps[n].place)
    await wait_ready()
    await launch(false,-1)
    var button:=node("AskResident") as Button
    if not verify(button!=null,"topic at "+token):return
    for k in 45:
        if button.visible:break
        await key(KEY_PAGEDOWN)
        await settle(.11)
    if not verify(button.visible,"topic offered "+token):return
    var box:=button.get_global_rect()
    verify(not box.intersects(node("AdvanceDialogue").get_global_rect()) and not box.intersects(node("SpokenLine").get_global_rect()),"reply leaves room for continue "+token)
    await shot("question-"+id)
    if not await click("AskResident"):return
    await settle(.32)
    verify(not button.visible and journey.token()==token,"stay for an answer "+token)
    await shot("reply-"+id)
    verify(note not in c._letter_history(english),"unfinished answer leaves no note "+token)
    if id=="cici_forward":
        var first:String=node("SpokenLine").get_parsed_text()
        await key(KEY_ESCAPE)
        await settle(.4)
        if not verify(journey.load_journey() and not Detours.asked(journey.state,token),"closing does not file "+token):return
        await launch(false,-1)
        if not verify(node("SpokenLine")!=null and node("SpokenLine").get_parsed_text()==first,"resume with the same speaker "+token):return
    for k in 35:
        if token!=journey.token() or node("CampaignConversation")==null:break
        await click("AdvanceDialogue")
        await settle(.20)
        if node("CampaignConversation")!=null:
            var line:String=node("SpokenLine").get_parsed_text()
            if "打拍子" in line or "keeping time" in line:await shot("listening")
    await wait_ready()
    verify(token!=journey.token() and Detours.asked(journey.state,token),"heard through to the end "+token)
    verify(c._letter_history(english).count(note)==1,"one journal entry "+token)
    if id=="cici_forward" and not is_instance_valid(host.modal):
        c.show_mail_records()
        await settle(.5)
        await shot("after-the-visit")
        await key(KEY_ESCAPE)
        await settle(.32)
    print("VISIT ",token," ",errors)

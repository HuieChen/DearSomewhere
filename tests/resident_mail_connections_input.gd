extends "res://tests/resident_mail_guidance.gd"

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path="user://qa/town-mail-%d/campaign.json"%Time.get_ticks_usec()
    var ids:Array=j.mail_details.keys()
    var linked:=["theo","music_home","radio","cover_letter"]
    verify(ids.size()==linked.size() and ids.all(func(id):return id in linked),"only witnessed links survive")
    var civic:String=JSON.stringify(j.event("mayor").steps)
    verify(not "小黄鸭" in civic and not "yellow duck" in civic,"no stray lead while fetching the bone")
    verify(not j.mail_details.has("offer"),"even old mail/offer flags cannot restore the truck anecdote")
    var lead:Array=host.campaign.LETTER_REFERRALS["offer:1"]["cici"]
    verify("海阶居民楼" in lead[0] and "Sea Steps" in lead[1] and not "餐车" in lead[0] and not "truck" in lead[1],"Cici recognises the pen only when shown the flyer")
    # The restored photograph conversation follows the handoff. The anecdote
    # belongs only to the optional reply, never to the instructions or notes.
    var photo:Dictionary=j.event("theo").steps[4]
    var main_lines:Array=photo.turns.filter(func(turn:Dictionary):return turn.get("round_line",false))
    var follow_up:Array=photo.turns.filter(func(turn:Dictionary):return turn.get("asked_line",false))
    verify(photo.get("optional_question",[])==["照片里笑什么？","What was so funny?"],"only the photo question is offered to Theo")
    verify(not main_lines.is_empty() and "照片" in main_lines.back().zh and "photo" in main_lines.back().en,"Theo introduces the photo before the question")
    verify(follow_up.size()==2 and follow_up[0].speaker=="Anne" and follow_up[1].get("source_id")=="c10_0153","the optional reply keeps Theo's original anecdote")
    verify(main_lines.size()+follow_up.size()==photo.turns.size() and follow_up.all(func(turn:Dictionary):return not turn.get("round_line",false) and not turn.has("field_note")),"asking is independent of delivery and evidence")
    for token in ["rae:2","performance:0"]:
        var handoff:Dictionary=j.event(token.get_slice(":",0)).steps[int(token.get_slice(":",1))]
        verify(not handoff.has("optional_question"),"no extra prompts at "+token)
    for id:String in ids:
        j.new_journey()
        var mentions:=0
        var recalls:=0
        for story:Dictionary in j.catalog.events:
            for i in story.steps.size():
                var step:Dictionary=story.steps[i]
                for turn:Dictionary in step.get("turns",[]):
                    if turn.get("mentions_mail","")==id:
                        mentions+=1
                        stage_event(story.id,i)
                        for dep:String in story.get("after",[]):j.state.events[dep].step=j.event(dep).steps.size()
                        var details:Array[String]=[]
                        verify(j.mail_turns(step.turns,details).has(turn) and details==[id],"resident has a concrete observation for "+id)
                        verify(not j.heard_mail_detail(id),"opening a conversation does not record it")
                        var absent:Array[String]=[]
                        for later:Dictionary in j.event(id).steps:
                            for answer:Dictionary in later.get("turns",[]):
                                if answer.get("recalls_mail","")==id:
                                    verify(not j.mail_turns(later.turns,absent).has(answer),"Anne cannot recall unheard words "+id)
                        for needed:String in step.get("requires",[]):j.state.evidence[needed]="fixture"
                        if story.id=="food_application" and i==2:j.remember(story.id,"stash_recovered",true)
                        var err:String=j.submit(j.token(),{"heard":true,"heard_mail":details},step.place)
                        verify(err.is_empty() and j.load_journey() and j.heard_mail_detail(id),"conversation and recollection survive the same save "+id)
                        verify(turn.field_note[int(en)] in host.campaign._observed_facts(id,en),"attributed fact follows the right piece of mail "+id)
                    if turn.get("recalls_mail","")==id:
                        recalls+=1
                        var details:Array[String]=[]
                        verify(j.mail_turns(step.turns,details).has(turn),"heard detail returns in the later conversation "+id)
        verify(mentions==1 and recalls==1,"single source and no redundant reply "+id)
    j.new_journey()
    stage_event("grandmother",1)
    j.state.intro_seen=true
    host._shop_room("record_store")
    await settle(.45)
    host._supplied_conversation("record_clerk",true)
    await settle(.4)
    var talk:=node("CampaignConversation")
    if not verify(talk!=null,"ordinary conversation at the record counter"):quit(1);return
    var found:=false
    for page in 12:
        if not is_instance_valid(talk):break
        var words:String=talk._spoken.get_parsed_text()
        if "Theo" in words:
            found=true
            await shot("xanni-tells-anne")
        await key(KEY_SPACE)
    verify(found and j.heard_mail_detail("theo"),"a casual chat also records Theo's envelope")
    verify(j.mail_small_talk("Xanni").is_empty(),"asking again does not replay the aside")
    stage_event("theo",0)
    host.campaign._start_conversation(j.current_step())
    await settle(.4)
    talk=node("CampaignConversation")
    var remembered:=false
    for page in 15:
        if not is_instance_valid(talk):break
        if "Xanni" in talk._spoken.get_parsed_text():
            remembered=true
            await shot("anne-remembers-at-theo")
            break
        await key(KEY_SPACE)
    verify(remembered,"Anne connects Xanni's remark to Theo's actual mail")
    print("TOWN_MAIL ",checks," failures=",errors)
    if errors.is_empty():
        host._close_window_after_save()
    else:
        quit(1)

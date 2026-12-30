extends "res://tests/resident_mail_guidance.gd"

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    var lang:="en" if en else "zh"
    root.unfocusable=true
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    await settle()
    host.core.save_path="user://qa/voice/core.json"
    host.core.new_game()
    host.preferences.values.language=lang
    host.preferences.values.text_speed="instant"
    var campaign=host.campaign
    var j=campaign.journey
    j.path="user://qa/voice/journey.json"
    verify(j.new_journey(),"isolated voice suite")
    j.state.intro_seen=true
    var count:=0
    for e:Dictionary in j.catalog.events:
        for i in e.steps.size():
            if e.steps[i].kind!="talk":continue
            var step:Dictionary=e.steps[i].duplicate(true)
            var token:String=e.id+":"+str(i)
            preload("res://scripts/campaign/conversation_direction.gd").prepare(step,token)
            var groups:Array=[step.turns]
            if step.has("optional_question"):
                groups=[step.turns.filter(func(t):return t.get("round_line",false)),step.turns.filter(func(t):return t.get("asked_line",false))]
            if step.has("variants"):groups.append(step.variants.turns)
            if e.id=="rae":groups.append_array(e.revisits)
            for group:Array in groups:
                var sources:=""
                for t:Dictionary in group:
                    verify(not t[lang].is_empty() and not t.speaker.is_empty(),"complete "+token)
                    sources+=t[lang]
                var read:=""
                for p:Dictionary in campaign._dialogue_pages(group,lang):
                    verify(not p.text.strip_edges().is_empty(),"no blank page "+token)
                    read+=p.text
                    count+=1
                verify("".join(read.split(" ")).replace("\n","")=="".join(sources.split(" ")).replace("\n",""),"text survived layout "+token)
    for who:String in campaign.LOCAL_REPLIES:
        verify(not campaign.LOCAL_REPLIES[who][int(en)].is_empty(),"reply "+who)
    for item:Array in [["offer",1],["cat_letter",1],["cat_letter",5],["war_letter",2],["anonymous",2],["solmere",1],["music_home",2]]:
        var id:String=item[0]
        stage_event(id,item[1])
        var step:Dictionary=j.current_step()
        if not verify(not step.is_empty(),id+" available"):continue
        var place:String=step.place
        host.core.state.location=place
        host._world(place)
        await settle(.5)
        if id=="anonymous":
            j.state.events.anonymous.choices["3"]={"heard":true}
            var later:Dictionary=j.current_step()
            verify(step.turns.size()>1 and "蓝布" in step.turns.back().zh and "blue cloth" in step.turns.back().en,"the cook can recognise Xia's cloth")
            verify(later.turns==step.turns.slice(0,step.turns.size()-1) and later.lines==step.lines.slice(0,step.lines.size()-1),"keep every spoken line except the unneeded clue after Xia signs")
            j.state.events.anonymous.choices.erase("3")
        campaign._start_conversation(step)
        await settle(.76)
        var screen:=node("CampaignConversation")
        if not verify(is_instance_valid(screen),"dialogue "+id):continue
        var asked:=false
        var prefix:=lang+"-"+id+"-"+str(item[1])+"-"
        for page in 24:
            var ink:=node("SpokenLine") as RichTextLabel
            if not verify(is_instance_valid(ink),id+" ink"):break
            await RenderingServer.frame_post_draw
            verify(ink.get_content_height()<=ink.size.y+1,id+" text inside paper "+str(page))
            verify(not ink.get_global_rect().intersects(node("Speaker").get_global_rect()),"name clear "+id)
            var words:=ink.get_parsed_text()
            print("VOICE ",lang," ",id," ",page," ",words.replace("\n","/"))
            if page<3 or id in ["war_letter","music_home","cat_letter"]:await shot(prefix+str(page))
            if int(screen.get_meta("campaign_page",0))+1>=screen.get_node("DialogueSkim").pages[lang].size():
                if id=="war_letter" and not asked:
                    if not await click("AskResident"):break
                    asked=true
                    await settle(.36)
                    continue
                break
            await key(KEY_SPACE)
            await settle(.3)
        if id=="war_letter":verify(asked,"Arthur's optional memory is reachable")
        await key(KEY_ESCAPE)
        await settle(.28)
        host._close()
    print("VOICE_ROUND ",lang," pages=",count," checks=",checks," failures=",errors.size())
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)

extends "res://tests/choice_branches.gd"
## Run in separate processes sharing one fresh --qa-out and isolated user data.
## The first process exits through the game's own OS-close handler. No Esc,
## dialogue close, last-minute manual save or in-process reload substitutes for it.
const Grid=preload("res://tests/choice_grid.gd")
const OTHER:={"anonymous":"dog_gift","war_letter":"cici_forward","old_quarrel":"visible","maya_private":"visible","maya_truth":"visible"}
var where:=""
var number:=0
var phase:=0
var sample:={}
var swap:=""
var initial_language:=""
var style:=""
var asking:=false

func run()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--stop="):where=arg.trim_prefix("--stop=")
        if arg.begins_with("--route="):number=int(arg.trim_prefix("--route="))
        if arg.begins_with("--phase="):phase=int(arg.trim_prefix("--phase="))
        if arg.begins_with("--style="):style=arg.trim_prefix("--style=")
    if where.is_empty() or evidence.is_empty() or not "--qa-isolated-restart" in OS.get_cmdline_user_args():
        push_error("Use an isolated --qa-out and --qa-isolated-restart with a named --stop")
        quit(1);return
    DirAccess.make_dir_recursive_absolute(evidence)
    root.unfocusable=true
    root.size=Vector2i(960,540) if phase%2 else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path=evidence+"legacy.json"
    host.preferences.path=evidence+"preferences.json"
    journey=host.campaign.journey
    journey.path=evidence+"campaign.json"
    english="--english" in OS.get_cmdline_user_args()
    initial_language="en" if english else "zh"
    en_locale=initial_language if phase%2==0 else ("zh" if english else "en")
    var id:=where.get_slice(":",0)
    swap=OTHER.get(id,"") if style not in ["counter","chef","favour","rae","ambient","cards"] else ""
    if phase==0:await interrupt()
    else:await reopen()
    if not errors.is_empty():
        await shot("failure-"+str(phase))
        host.sound.shutdown()
        quit(1);return
    if phase==0 and "--reject-write" in OS.get_cmdline_user_args():
        var real_path:String=journey.path
        var window=host.modal
        journey.path=real_path.path_join("cannot-write-here.json")
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
        await settle(.35)
        journey.path=real_path
        if not verify(not host._window_close_pending and host.modal==window and node("SaveFailureNotice")!=null and progress()==sample.state,"a failed checkpoint keeps the same dialogue open for retry"):
            quit(1);return
        await shot("write-blocked")
        print("RETRY after rejected write")
    print("RESTART ",where," ",number," phase=",phase," pid=",OS.get_process_id()," checks=",checks," failures=",errors.size())
    root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    await create_timer(12).timeout
    push_error("window close did not complete")
    quit(1)

func progress()->Dictionary:
    var result:={"flags":journey.state.flags,"day":journey.state.day,"journal":journey.state.journal,
        "evidence":journey.state.evidence,"briefings":journey.state.briefings}
    for id:String in journey.state.events:
        var ev:Dictionary=journey.state.events[id]
        result[id]=[ev.step,ev.done,ev.choices]
    return JSON.parse_string(JSON.stringify(result))

func approach_again()->void:
    if style=="counter":host.campaign.open_desk()
    elif style=="rae":host._supplied_conversation("lookout",true)
    elif style=="ambient":host._supplied_conversation("record_clerk",true)
    elif style in ["chef","favour"]:host._food_truck_offer()
    elif style=="cards":
        if not verify(host.campaign.keeper_location("tarot_shop")=="inside","wait for a day Xia is in her shop"):return
        if not await click("ShopConversation"):return
    elif phase>0 and not swap.is_empty():
        var actor:String=host.campaign.ACTORS.find_key(journey.current_step(where.get_slice(":",0)).speaker)
        if not verify(host.campaign.resume_visit(actor),"choose the original resident with the other letter in hand"):return
    else:host.campaign.open_current(false,true)
    if node("PresentEnvelope")!=null:await show_carried_letter()
    await settle(.5)

func interrupt()->void:
    if not verify(not journey.has_save(),"a fresh starting point for each restart pair"):return
    host.preferences.values.language=initial_language
    host.preferences.values.text_speed="normal" if normal_text else "instant"
    host.preferences.dirty=true
    if not verify(host.preferences.save_settings(),"persist the starting language"):return
    host.core.new_game()
    journey.state=Grid.snapshot_at("dog_gift:0" if where.begins_with("anonymous:") else where,number)
    if not verify(not journey.state.is_empty(),"reach "+where):return
    if where.begins_with("anonymous:"):
        journey.state.events.anonymous.collected=true
        if not verify(journey.select("anonymous") and journey.sort_unsigned(int(where.get_slice(":",1))),"prepare delayed envelope"):return
    var place:String=journey.current_step().place
    if style=="counter":
        journey.state.briefings.clear()
        journey.state.events[journey.current_id()].collected=false
        place="post_office"
    if style=="rae":place="lookout"
    if style=="ambient":place="record_store"
    if style in ["favour","chef"]:place="food_truck"
    if style=="cards":place="tarot_shop"
    if not swap.is_empty():journey.state.events[swap].collected=true
    if where=="radio:3":journey.remember("radio","radio_tuned",true)
    host.core.state.minute=journey.state.minute
    if not verify(journey.save() and journey.load_journey(),"checkpoint before entering the room"):return
    host.core.state.minute=journey.state.minute
    if place=="post_office":
        host.core.state.location=place
        host._post_office_room(0)
    else:await visit(place)
    await wait_ready()
    await approach_again()
    if not verify(is_instance_valid(host.modal),"open "+where):return
    if style=="chef":
        for i in 8:
            if node("Choice_chat")!=null:break
            if not await click(host.modal.advance_name):return
        if not await click("Choice_chat"):return
        await settle(.7)
    if style in ["chef","favour","ambient","cards"]:
        var field:String={"chef":"chef_page","favour":"favour_page","ambient":"supplied_page","cards":"turn"}[style]
        if not verify(host.modal.has_meta(field),"start "+field+" on "+str(host.modal)):return
        if not await click(host.modal.advance_name):return
        await settle(.6)
        if not verify(is_instance_valid(host.modal) and host.modal.get_meta(field,-1)==1,"second exchange page"):return
        sample={"field":field,"page":1}
        if style=="ambient":
            var lines:Array=preload("res://scripts/rebuild/supplied_dialogue.gd").ambient_lines("record_clerk",initial_language)
            sample.turn=lines[1].source_turn
            sample.part=lines[1].source_part
    else:
        var panel:=node("CampaignConversation")
        if not verify(panel!=null,"original visit "+where+" "+str(host.modal)):return
        var pages:Dictionary=panel.get_node("DialogueSkim").pages
        var count:int=pages[initial_language].size()
        asking=style in ["ask","review","counter"]
        var target:int=count-1 if asking else count/2
        if style=="typing":target=2
        for page_index:int in target:
            await read_spoken_line()
            await key(KEY_PAGEDOWN)
        if style=="typing":
            var ink:=node("SpokenLine") as RichTextLabel
            var deadline:=Time.get_ticks_msec()+1800
            while ink.visible_characters<=0 and Time.get_ticks_msec()<deadline:await process_frame
            if not verify(ink.visible_characters>0 and ink.visible_characters<ink.get_total_character_count(),"close while words are appearing"):return
            print("TYPING ",ink.visible_characters,"/",ink.get_total_character_count())
        if asking:
            if not await click("AskResident"):return
            await settle(.32)
            if style=="review":
                await key(KEY_PAGEUP)
            elif pages[initial_language].size()>1:
                await read_spoken_line()
                await key(KEY_PAGEDOWN)
        var page:int=panel.get_meta("campaign_page")
        var line:Dictionary=pages[initial_language][page]
        if style=="rae" and not verify((node("TakeDeferredPhoto")!=null)==(number%3!=0),"Rae remembers the earlier photo answer"):return
        sample={"line":line,"page":page,"asked":asking,"review":panel.get_meta("reviewing_before_reply",false)}
        verify(page>0 or asking or count==1,"reach a noninitial passage")
    if style!="typing":await read_spoken_line()
    sample.merge({"pid":OS.get_process_id(),"state":progress(),"token":where,"text":node("SpokenLine").get_parsed_text(),
        "speaker":node("Speaker").text,"lang":initial_language,"view":host.view,"button":node("TakeDeferredPhoto")!=null})
    await shot("interrupt")
    var file:=FileAccess.open(evidence+"reference.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(sample,"  "))
    file.close()
    print("INTERRUPT ",where," ",style," ",sample.speaker," ",sample.text)

func change_letter()->bool:
    if swap.is_empty():return true
    await key(KEY_B)
    await settle(.42)
    for i in host._bag_entries.size():
        if str(host._bag_entries[i].id)!=swap:continue
        var slot:Button=host._bag_slots[i]
        await shot("swap-"+str(phase))
        await click_at(slot.get_global_rect().get_center())
        await settle(.55)
        for k in 4:
            if not is_instance_valid(host.modal):break
            await key(KEY_ESCAPE)
            await settle(.4)
        return verify(journey.current_id()==swap and not is_instance_valid(host.modal),"change the envelope in the bag")
    return verify(false,"envelope in satchel "+swap+" at "+host.view)

func reopen()->void:
    sample=JSON.parse_string(FileAccess.get_file_as_string(evidence+"reference.json"))
    if not verify(sample.pid!=OS.get_process_id() and sample.token==where,"new process, same route"):return
    if not verify(host.preferences.load_settings() and journey.has_save(),"files from the preceding process"):return
    if not verify(host.preferences.values.language!=en_locale,"previous language really persisted"):return
    var day:=int(sample.state.day)
    host._title()
    await settle(.88)
    if not await click("ContinueShift"):return
    await settle(.45)
    var chapter:=node("ChapterDay"+str(day)) as Button
    if not verify(is_instance_valid(chapter) and not chapter.disabled,"current chapter available"):return
    chapter.grab_focus()
    await key(KEY_ENTER)
    var deadline:=Time.get_ticks_msec()+10000
    while host.view=="title" and Time.get_ticks_msec()<deadline:await process_frame
    await wait_ready()
    if not verify(host.view==sample.view and journey.token()==where,"continue at "+where+" in "+sample.view+" actual "+host.view+" "+journey.token()):return
    if not verify(sample.state==progress(),"choices, receipts and evidence survived the exit"):return
    if not await change_letter():return
    if not verify(host.preferences.set_value("language",en_locale),"switch language"):return
    await settle(.3)
    await approach_again()
    if not verify(is_instance_valid(host.modal) and journey.token()==where,"same event on return to "+where+" got "+journey.token()):return
    await read_spoken_line()
    await shot("back-"+str(phase))
    if not verify(node("SpokenLine")!=null,"resident is speaking instead of a prompt"):return
    var text:String=node("SpokenLine").get_parsed_text()
    print("RESTORED ",where," ",style," ",en_locale," ",node("Speaker").text," ",text)
    if sample.has("field"):
        var expected_index:=int(sample.page)
        if style=="ambient":
            var source=preload("res://scripts/rebuild/supplied_dialogue.gd")
            expected_index=source.page_for_turn(source.ambient_lines("record_clerk",en_locale),int(sample.turn),int(sample.part))
        verify(host.modal.get_meta(sample.field,-1)==expected_index,"resume exchange "+sample.field)
    else:
        var panel:=node("CampaignConversation")
        if not verify(panel!=null and node("ResidentInvitation")==null and node("LastPhotoInvitation")==null,"same conversation, no early invitation"):return
        var pages:Array=panel.get_node("DialogueSkim").pages[en_locale]
        var index:=translated_page(pages,sample.line)
        if not verify(index>=0,"original turn exists in the other language"):return
        var line:Dictionary=pages[index]
        var who:String="Siri" if line.speaker in ["小浣熊","Raccoon"] else line.speaker
        verify(panel.get_meta("campaign_page")==index and line.line_id==sample.line.line_id and text==line.text and node("Speaker").text==who,"return to the interrupted speaker and sentence at "+where+" expected "+str(index))
        verify(sample.button==(node("TakeDeferredPhoto")!=null),"deferred photograph is still offered only on request")
        if sample.asked:
            verify(node("AskResident")!=null and node("AskResident").disabled and sample.review==panel.get_meta("reviewing_before_reply",false),"preserve the answer, including Back")
    if phase==2:verify(text==sample.text and node("Speaker").text==sample.speaker,"original words restored on second restart")
    verify(progress()==sample.state,"return cannot change decisions, clues, or commit any new action")
    if errors.is_empty() and "--finish-on="+str(phase) in OS.get_cmdline_user_args():
        if not await finish_speech():return
        await settle(.8)
        var id:String=where.get_slice(":",0)
        var index:=where.get_slice(":",1)
        var event:Dictionary=journey.state.events[id]
        verify(journey.token()!=where and event.choices.has(index),"only finishing commits this conversation")
        verify(not event.work.get(index,{}).has("bookmark"),"the signed passage does not reappear")
        for key:String in sample.state.flags:
            verify(progress().flags.get(key)==sample.state.flags[key],"keep earlier decision "+key)
        print("COMPLETED ",where," next=",journey.token())

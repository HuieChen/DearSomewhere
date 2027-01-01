extends "res://tests/resident_story_priority.gd"
## Route fixtures start at each conversation. Only the player controls flip and close it.
var rows:Array=[]
var en_locale:String
var index_in_suite:=0

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/matrix/world.json"
    host.preferences.path="user://qa/matrix/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/matrix/journey.json"
    for event:Dictionary in journey.catalog.events:
        for n:int in event.steps.size():
            var step:Dictionary=event.steps[n]
            # The personal paper flies directly into the ending now.
            if step.kind!="talk" or event.id=="somewhere":continue
            await check_scene(event,n)
            if step.has("variants"):await check_scene(event,n,true)
            if event.id=="rae":
                for memory:int in event.revisits.size():await check_scene(event,n,false,memory)
        if event.id in ["returned_mayor","war_letter","maya_truth","dog_gift"]:
            await check_scene(event,0,false,-1,true)
    var file:=FileAccess.open(evidence+"visits.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(rows,"  "))
    file.close()
    print("DIALOGUE_RETURN ",rows.size()," visits ",checks," checks ",errors.size()," failures")
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

const SINGLE_HANDOFF := ["mayor:1","returned_mayor:1","food_application:1","war_letter:2","old_quarrel:1","solmere:1","music_home:2"]

func launch(morning:bool,memory:int,check_handoff:bool=false)->void:
    if morning:host.campaign.open_desk()
    elif memory>=0:host.campaign.intercept_actor("lookout",true)
    else:
        host.campaign.open_current(false,true)
        if check_handoff and journey.token() in SINGLE_HANDOFF:
            if not verify(node("PresentEnvelope")==null and node("CampaignConversation")!=null,journey.token()+" resume without a second handoff"):return
        elif node("PresentEnvelope")!=null:await show_carried_letter()
    await settle(.42)

func check_scene(event:Dictionary,n:int,variant:=false,memory:=-1,morning:=false,find_text:="")->void:
    var id:String=event.id
    await start_route(id,n,int(event.day),morning or id=="grandmother")
    var token:String=journey.token()
    if morning:
        verify(not journey.state.events[id].collected,"no daily pickup before handoff "+token)
    var label:=token+(" variant" if variant else "")
    if variant:
        var option:Dictionary=event.steps[n].variants
        journey.state.flags[option.flag]=option.value
    if morning or id=="grandmother":
        journey.state.briefings.clear()
        label="counter-"+str(int(event.day))
    if token=="food_application:2":journey.remember(id,"stash_recovered",true)
    if token=="old_quarrel:3":
        journey.state.events[id].choices["2"]={"choice":"contact"}
        journey.state.flags.quarrel_route="contact"
    if token=="radio:3":journey.remember(id,"radio_tuned",true)
    if memory>=0:
        journey.state.events.rae.done=true
        journey.state.events.rae.step=event.steps.size()
        journey.state.selected="radio"
        journey.state.flags.rae_memories_heard=memory
        label="Rae-revisit-"+str(memory)
        token=journey.token()
        verify(journey.save(),"save the completed photo handoff before visiting Rae")
    var place:String="post_office" if morning else event.steps[n].place
    if place=="lookout":
        journey.state.minute=1020
        host.core.state.minute=1020
    if place!="post_office":await visit(place)
    await wait_ready()
    index_in_suite+=1
    var initial_errors:=errors.size()
    if not morning and memory<0 and token in SINGLE_HANDOFF:
        verify(host.campaign.has_mail_to_present(),token+" initial visit still requires showing the letter")
    await launch(morning,memory)
    var panel=node("CampaignConversation")
    if not verify(panel!=null,label+" starts in "+host.view+" got "+(host.modal.name if is_instance_valid(host.modal) else "-")):return
    var skim=panel.get_node("DialogueSkim")
    var opening:Array=skim.pages[en_locale].duplicate(true)
    var asking:bool=node("AskResident")!=null
    var target_page:int=opening.size()-1 if asking else int(opening.size()/2)
    if not find_text.is_empty():
        target_page=opening.find_custom(func(p:Dictionary):return find_text in p.text)
        if not verify(target_page>=0,label+" contains "+find_text):return
    for page:int in target_page:
        await key(KEY_PAGEDOWN)
        await settle(.12)
        verify(panel.get_meta("campaign_page")==page+1,label+" reads "+str(page+1))
    if asking:
        if not await click("AskResident"):return
        await settle(.25)
        if skim.pages[en_locale].size()>1:await key(KEY_PAGEDOWN)
    var text:String=node("SpokenLine").get_parsed_text()
    var who:String=node("Speaker").text
    var before:int=panel.get_meta("campaign_page")
    var row:={"label":label,"day":int(event.day),"who":who,"before":text,"page":before,"opening":opening,"asked":asking}
    if asking:row["reply"]=skim.pages[en_locale].duplicate(true)
    var choices:Dictionary=journey.state.events[id].choices.duplicate(true)
    var flags:Dictionary=journey.state.flags.duplicate(true)
    if index_in_suite%2==0:await key(KEY_ESCAPE)
    else:await click("CloseDialogue")
    await settle(.28)
    if not verify(not is_instance_valid(host.modal),label+" closes"):return
    verify(journey.token()==token and choices==journey.state.events[id].choices and flags==journey.state.flags,label+" no receipt or choice on close")
    if label in ["counter-1","counter-2","counter-3","counter-4","counter-5","mayor:1","offer:1","xanni:0","war_letter:2","radio:3","performance:0"]:
        verify(journey.load_journey() and journey.token()==token,label+" reload")
    if not morning and memory<0 and token in SINGLE_HANDOFF:
        var campaign=host.campaign
        var note:String=campaign.mailbag_note(id)
        verify(not campaign.has_mail_to_present(id) and campaign.route_suggestion().is_empty(),label+" no witness search after the reply began")
        verify(not note.is_empty() and note==campaign.map_letter_note() and note==campaign._task_summary(),label+" bag, task and map return to the same person")
        verify(not campaign.map_letter_notes().is_empty() and campaign.map_letter_notes()[0]==note,label+" the current stop precedes older witnesses")
    await launch(morning,memory,true)
    panel=node("CampaignConversation")
    if not verify(panel!=null,label+" reopens"):return
    row.after=node("SpokenLine").get_parsed_text()
    row.return_speaker=node("Speaker").text
    verify(row.after==text and row.return_speaker==who and panel.get_meta("campaign_page")==before,label+" same speaker and passage")
    if asking:verify(node("AskResident")!=null and node("AskResident").disabled,label+" stays in reply")
    if label in ["counter-1","counter-4","mayor:1","offer:1","theo:3","war_letter:2","maya_private:0 variant","rae:2","dog_gift:0","music_home:2"]:
        await shot(label.replace(":","-").replace(" ","-"))
    if not find_text.is_empty() or "--repeat-return" in OS.get_cmdline_user_args():
        await check_round_trip(row,morning,memory,token)
        host.preferences.values.language=en_locale
    row.errors=errors.size()-initial_errors
    rows.append(row)
    print("RETURN ",label," ",before," ",row.errors)
    host._close()
    await process_frame

# Keep the same exchange open across three closes, two reloads, and both
# translations. A shorter translation must not consume the original page.
func check_round_trip(row:Dictionary,morning:bool,memory:int,token:String)->void:
    var other:="zh" if english else "en"
    var label:String=row.label
    var panel=node("CampaignConversation")
    var skim=panel.get_node("DialogueSkim")
    var anchor:Dictionary=skim.pages[en_locale][int(row.page)]
    var target:=translated_page(skim.pages[other],anchor)
    if not verify(target>=0,label+" translated turn exists"):return
    var translated:Dictionary=skim.pages[other][target]
    row.group=anchor.group
    row.part=anchor.part
    row.translated_part=translated.part
    var id:String=journey.current_id()
    var original_choices:Dictionary=journey.state.events[id].choices.duplicate(true)
    var alternative:String={"war_letter":"cici_forward","cici_forward":"war_letter","maya_truth":"visible","old_quarrel":"visible","maya_private":"visible","visible":"maya_truth"}.get(id,"")
    if morning:alternative=""
    for language:String in [other,en_locale]:
        if language==other:await click("CloseDialogue")
        else:await key(KEY_ESCAPE)
        await settle(.35)
        if not verify(not is_instance_valid(host.modal),label+" closes again"):return
        if not alternative.is_empty():
            if not verify(journey.select(alternative),label+" choose other envelope"):return
            row.swapped=alternative
        if not verify(journey.load_journey(),label+" reload while away"):return
        host.preferences.set_value("language",language)
        if not alternative.is_empty():
            verify(journey.current_id()==alternative,label+" other envelope survives reload")
            host.campaign.mount()
            if language==other:
                # Re-enter through the waiting person, while a different
                # envelope is selected. The following return uses the satchel.
                var actor:String=host.campaign.ACTORS.find_key(journey.current_step(id).speaker)
                if token in SINGLE_HANDOFF:
                    var slot:String=journey.path
                    var prior:=FileAccess.get_file_as_bytes(slot)
                    var backup:=FileAccess.get_file_as_bytes(slot+".bak")
                    var snapshot:Dictionary=journey.state.events[id].duplicate(true)
                    # An existing save file cannot also be the parent directory.
                    journey.path=slot.path_join("blocked.json")
                    var handled:bool=host.campaign.resume_visit(actor)
                    journey.path=slot
                    if not verify(handled and node("SaveFailureNotice")!=null and not is_instance_valid(host.modal),label+" a failed switch cannot start the reply"):return
                    verify(journey.current_id()==alternative and journey.state.events[id]==snapshot,label+" keep the other letter and the original bookmark")
                    verify(FileAccess.get_file_as_bytes(slot)==prior and FileAccess.get_file_as_bytes(slot+".bak")==backup,label+" a failed switch leaves both saves intact")
                if not verify(host.campaign.resume_visit(actor),label+" resident resumes their own errand"):return
                if token in SINGLE_HANDOFF:
                    if not verify(node("PresentEnvelope")==null and node("SaveFailureNotice")==null,label+" retry clears the notice and resumes without another handoff"):return
                elif node("PresentEnvelope")!=null:await show_carried_letter()
                await settle(.45)
            else:
                if not verify(journey.select(id),label+" reselect original envelope"):return
                host.campaign.mount()
                await launch(morning,memory,true)
        else:
            await launch(morning,memory,true)
        if not verify(journey.token()==token,label+" original task is pending"):return
        panel=node("CampaignConversation")
        if not verify(panel!=null,label+" returns in "+language):return
        var expected:Dictionary=translated if language==other else anchor
        var shown:String=node("SpokenLine").get_parsed_text()
        var speaker:String=node("Speaker").text
        var page:int=panel.get_meta("campaign_page")
        var source:Dictionary=panel.get_node("DialogueSkim").pages[language][page]
        row["return_"+language]={"speaker":speaker,"text":shown,"part":source.part,"page":page}
        verify(speaker==expected.speaker and shown==expected.text and source.group==anchor.group and source.part==expected.part,label+" preserves the passage on return to "+language)
        if row.asked:verify(node("AskResident")!=null and node("AskResident").disabled,label+" does not ask twice")
        verify(journey.state.events[id].choices==original_choices,label+" no implicit choice")
        if label in ["counter-4","maya_fracture:1","maya_truth:0","radio:0","dog_gift:0","music_home:0"]:
            await shot("switch-"+label.replace(":","-")+"-"+language)
    for language:String in [other,en_locale]:
        host.preferences.set_value("language",language)
        await process_frame
    verify(node("SpokenLine").get_parsed_text()==row.before and node("Speaker").text==row.who and panel.get_meta("campaign_page")==row.page,label+" no drift after live translations")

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
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func launch(morning:bool,memory:int)->void:
    if morning:host.campaign.open_desk()
    elif memory>=0:host.campaign.intercept_actor("lookout",true)
    else:
        host.campaign.open_current(false,true)
        if node("PresentEnvelope")!=null:await show_carried_letter()
    await settle(.42)

func check_scene(event:Dictionary,n:int,variant:=false,memory:=-1,morning:=false)->void:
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
    if token=="radio:3":journey.remember(id,"radio_tuned",true)
    if memory>=0:
        journey.state.events.rae.done=true
        journey.state.events.rae.step=event.steps.size()
        journey.state.selected="radio"
        journey.state.flags.rae_memories_heard=memory
        label="Rae-revisit-"+str(memory)
        token=journey.token()
    var place:String="post_office" if morning else event.steps[n].place
    if place=="lookout":
        journey.state.minute=1020
        host.core.state.minute=1020
    if place!="post_office":await visit(place)
    await wait_ready()
    index_in_suite+=1
    var initial_errors:=errors.size()
    await launch(morning,memory)
    var panel=node("CampaignConversation")
    if not verify(panel!=null,label+" starts in "+host.view+" got "+(host.modal.name if is_instance_valid(host.modal) else "-")):return
    var skim=panel.get_node("DialogueSkim")
    var opening:Array=skim.pages[en_locale].duplicate(true)
    var asking:bool=node("AskResident")!=null
    var target_page:int=opening.size()-1 if asking else int(opening.size()/2)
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
    await launch(morning,memory)
    panel=node("CampaignConversation")
    if not verify(panel!=null,label+" reopens"):return
    row.after=node("SpokenLine").get_parsed_text()
    row.return_speaker=node("Speaker").text
    verify(row.after==text and row.return_speaker==who and panel.get_meta("campaign_page")==before,label+" same speaker and passage")
    if asking:verify(node("AskResident")!=null and node("AskResident").disabled,label+" stays in reply")
    if label in ["counter-1","counter-4","mayor:1","offer:1","theo:3","war_letter:2","maya_private:0 variant","rae:2","dog_gift:0","music_home:2"]:
        await shot(label.replace(":","-").replace(" ","-"))
    row.errors=errors.size()-initial_errors
    rows.append(row)
    print("RETURN ",label," ",before," ",row.errors)
    host._close()
    await process_frame

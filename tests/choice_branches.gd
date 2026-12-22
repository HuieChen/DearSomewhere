extends "res://tests/dialogue_return_matrix.gd"
## Isolated starting points. All choices go through the active paper or dialogue.
## Advance unrelated errands only between the pairs of branching visits.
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
    host.core.save_path="user://qa/forks/world.json"
    host.preferences.path="user://qa/forks/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/forks/campaign.json"
    if "--gifts" in OS.get_cmdline_user_args():
        for response:String in ["ask","decline"]:
            for photo:String in ["garden","desk"]:
                if errors.is_empty():await gift(response,photo)
        for destination:String in ["bag","attic"]:
            if not errors.is_empty():break
            await start_route("last_letter",2,5)
            await decide(destination,"last_letter_place")
    else:
        for method:String in ["intact","hold","contact","edit"]:
            if errors.is_empty():await dispute(method)
    var file:=FileAccess.open(evidence+"revisits.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(rows,"  "))
    file.close()
    print("BRANCH_CHOICES ",rows.size()," returns ",checks," checks ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func approach_step()->void:
    host._close()
    await settle(.25)
    var place:String=journey.current_step().place
    if place=="post_office":
        host.core.state.location=place
        host._post_office_room(0)
        await settle(.55)
    else:await visit(place)
    await wait_ready()
    await launch(false,-1)

func decide(option:String,flag:String)->void:
    var token:String=journey.token()
    var id:String=journey.current_id()
    var number:=token.get_slice(":",1)
    print("CHOOSE ",token," ",option)
    await approach_step()
    await key(KEY_ESCAPE)
    await settle(.4)
    if not verify(journey.load_journey() and journey.token()==token and not journey.state.events[id].choices.has(number),"no answer on cancel "+token):return
    host.preferences.set_value("language","zh" if english else "en")
    await launch(false,-1)
    await shot(token.replace(":","-")+"-"+option)
    if option=="edit":await extract_sheet()
    elif not await click("Choice_"+option):return
    await settle(.6)
    verify(journey.load_journey() and journey.token()!=token and journey.state.events[id].choices.get(number,{}).get("choice","")==option,option+" recorded once")
    if not flag.is_empty():verify(journey.state.flags.get(flag,"")==option,"decision remembered "+flag)
    host.preferences.set_value("language",en_locale)

func follow(label:String,first:String,other:String)->void:
    if not errors.is_empty():return
    var token:String=journey.token()
    print("LISTEN ",token," ",label)
    await approach_step()
    var panel:=node("CampaignConversation")
    if not verify(panel!=null,"conversation at "+label+" got "+str(host.modal)):return
    var skim=panel.get_node("DialogueSkim")
    var source:String=skim.pages.zh[0].text
    if not verify(first in source and other in str(skim.pages.en[0].text),label+" matches chosen reply in both languages: "+source+" / "+str(skim.pages.en[0].text)):return
    if skim.pages[en_locale].size()>1:
        await key(KEY_PAGEDOWN)
        await settle(.2)
    var row:={"label":label,"page":panel.get_meta("campaign_page"),"asked":false,"who":node("Speaker").text,"before":node("SpokenLine").get_parsed_text(),"first":source}
    var flags:Dictionary=journey.state.flags.duplicate(true)
    await check_round_trip(row,false,-1,token)
    rows.append(row)
    if not verify(journey.state.flags==flags and node("LastPhotoInvitation")==null and node("ResidentInvitation")==null,"no lost decisions or unrelated questions "+label):return
    await shot(label)
    if errors.is_empty():await finish_speech()
    await settle(.4)
    verify(journey.load_journey() and journey.token()!=token,"advance once "+label)

func move_to(id:String,index:int)->void:
    # Keep the actual choices and flags from preceding interactions.
    host._close()
    var day:int=journey.event(id).day
    journey.state.day=day
    journey.state.briefings[str(day)]=true
    journey.state.selected=id
    for dep:String in journey.event(id).after:
        journey.state.events[dep].step=journey.event(dep).steps.size()
        journey.state.events[dep].done=true
    journey.state.events[id].collected=true
    journey.state.events[id].step=index
    verify(journey.save() and journey.load_journey() and journey.token()==id+":"+str(index),"next checkpoint "+id)

func dispute(method:String)->void:
    await start_route("maya_truth",2,4)
    journey.state.flags.maya_letter_read=true
    journey.state.flags.maya_letter_permission=true
    verify(journey.save(),"permission precedes choice")
    var listen:=method in ["hold","edit"]
    if "--other-maya" in OS.get_cmdline_user_args():listen=not listen
    await decide("listen" if listen else "acknowledge","maya_response")
    if not errors.is_empty():return
    move_to("old_quarrel",2)
    await decide(method,"quarrel_route")
    if not errors.is_empty():return
    match method:
        "hold":await decide("resume","")
        "contact":await follow("naonao","给她吧","Go on")
        "edit":
            for step:int in [5,6]:
                if not verify(journey.token()=="old_quarrel:"+str(step),"only edit enters the private sheet"):return
                await approach_step()
                await operate(journey,journey.current_step(),journey.token(),en_locale,method)
                await settle(.7)
                if not errors.is_empty():return
            # JSON numbers are floating point after a reload. Check the
            # original stroke independently before comparing two loaded states.
            verify(journey.load_journey(),"reload ink before the handoff")
            for strokes:Array in [journey.state.flags.quarrel_strikes,journey.state.events.old_quarrel.choices["5"].strikes]:
                verify(strokes.size()==1 and strokes[0]==0,"only the first sentence was struck")
    if not verify(journey.token()=="old_quarrel:7","arrive at Xanni after "+method):return
    await follow("xanni-"+method,"涂掉" if method=="edit" else "和好了","blacked out" if method=="edit" else "made up")
    if not errors.is_empty():return
    move_to("maya_private",0)
    await follow("maya-"+method,"先前" if listen else "Anne","listening" if listen else "Anne")
    verify(journey.state.flags.quarrel_route==method,"retain route after returning to Maya")

func gift(response:String,photo:String)->void:
    await start_route("returned_mayor",2,2)
    await decide(response,"mayor_reply")
    if not errors.is_empty():return
    move_to("dog_gift",0)
    await follow("gift-"+response+"-"+photo,"报名" if response=="ask" else "野餐","sign up" if response=="ask" else "picnic")
    if not errors.is_empty():return
    await decide(photo,"dog_photo")
    if not errors.is_empty():return
    move_to("dog_gift",4)
    await follow("sent-"+response+"-"+photo,"办公桌这张" if photo=="garden" else "院子里这张","desk photo" if photo=="garden" else "garden photo")
    verify(journey.state.flags.mayor_reply==response and journey.state.flags.dog_photo==photo,"both choices retained")

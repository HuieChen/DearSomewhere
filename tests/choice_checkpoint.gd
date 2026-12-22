extends "res://tests/resident_story_priority.gd"
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var save_dir:="user://qa/after_choice/"
    host.core.save_path=save_dir+"world.json"
    host.preferences.path=save_dir+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="normal"
    journey=host.campaign.journey
    journey.path=save_dir+"campaign.json"
    await start_route("cat_letter",2,2)
    await visit("residential")
    host.campaign.open_current(false,true)
    await settle(.48)
    await shot("sealed-start")
    verify(node("DrawOutLetter")!=null,"original paw envelope available")
    verify(node("DeliverSealed")!=null,"an intact letter can be delivered without opening")
    await key(KEY_ESCAPE)
    await settle(.45)
    verify(journey.token()=="cat_letter:2" and not journey.state.flags.has("cat_open"),"cancel did not open it")
    for route:String in ["outside","open"]:
        await start_route("cat_letter",2,2)
        await visit("residential")
        host.campaign.open_current(false,true)
        await settle(.5)
        await key(KEY_ENTER)
        await settle(.5)
        verify(node("DeliverSealed")==null or not node("DeliverSealed").visible,"no contradictory second action")
        await key(KEY_ESCAPE)
        await settle(.5)
        verify(journey.load_journey() and journey.token()=="cat_letter:2" and not journey.state.flags.has("cat_open"),"only previewed")
        host.preferences.set_value("language","zh" if host.preferences.values.language=="en" else "en")
        host.campaign.open_current(false,true)
        await settle(.5)
        await shot("intact-"+route)
        if route=="outside":await click("DeliverSealed")
        else:await extract_sheet()
        await settle(.6)
        verify(journey.load_journey() and journey.state.flags.get("cat_open","")==route,"stored decision "+route)
        verify(journey.token()==("cat_letter:5" if route=="outside" else "cat_letter:3"),"correct next stop "+route)
        if route=="open":
            host._close()
            host.campaign.open_current(false,true)
            await settle(.5)
            await operate(journey,journey.current_step(),journey.token(),host.preferences.values.language,"edit")
            await settle(.6)
            host._close()
            host.campaign.open_current(false,true)
            await settle(.5)
            await operate(journey,journey.current_step(),journey.token(),host.preferences.values.language,"edit")
            await settle(.55)
        for locale:String in ["en","zh"]:
            host._close()
            if not verify(journey.load_journey() and journey.token()=="cat_letter:5","only the neighbour should be waiting"):break
            host.preferences.set_value("language",locale)
            host.campaign.open_current(false,true)
            if node("PresentEnvelope")!=null:await show_carried_letter()
            await settle(.5)
            await read_spoken_line()
            var expected:String=("玩具" if locale=="zh" else "toy") if route=="outside" else ("封口" if locale=="zh" else "seal")
            verify(node("SpokenLine")!=null and expected in node("SpokenLine").get_parsed_text(),"neighbour saw the seal "+locale+" "+route)
            await shot("neighbour-"+route+"-"+locale)
            await key(KEY_ESCAPE)
            await settle(.45)
    for option:String in ["later","rae"]:
        await start_route("somewhere",0,5)
        for id:String in ["performance","rae"]:
            journey.state.events[id].step=journey.event(id).steps.size()
            journey.state.events[id].done=true
        host.core.state.minute=1130
        journey.state.minute=1130
        await visit("lookout")
        host.campaign.offer_last_photo()
        await settle(.45)
        if not await click("LastPhotoOfferContinue"):break
        if not await click("Choice_"+option):break
        await settle(.42)
        verify(journey.load_journey() and journey.state.flags.get("last_photo_choice","")==option,"photo decision stored "+option)
        host.preferences.set_value("language","zh" if host.preferences.values.language=="en" else "en")
        host._supplied_conversation("lookout",true)
        await settle(.5)
        await read_spoken_line()
        await shot("asked-"+option)
        print("AFTER_PHOTO ",option," ",host.modal," ",node("SpokenLine").get_parsed_text() if node("SpokenLine") else "")
        verify(node("CampaignConversation")!=null and node("LastPhotoInvitation")==null,"conversation restored after "+option)
        if node("TakeDeferredPhoto")!=null:
            for locale:String in ["zh","en","zh" if english else "en"]:
                host.preferences.set_value("language",locale)
                await process_frame
                verify(node("TakeDeferredPhoto").text==("拿回照片" if locale=="zh" else "Take the photo"),"live translation of voluntary photo pickup")
            await key(KEY_SPACE)
            await settle(.4)
            var page:int=host.modal.get_meta("campaign_page")
            await read_spoken_line()
            await click("TakeDeferredPhoto")
            await settle(.55)
            await click("SheetAction_0")
            await settle(.48)
            verify(journey.load_journey() and journey.state.evidence.has("last_photo") and journey.state.flags.last_photo_choice=="keep","take once")
            host._supplied_conversation("lookout",true)
            await settle(.5)
            verify(node("TakeDeferredPhoto")==null and host.modal.get_meta("campaign_page",-1)==page,"same memory after taking")
        else:verify(false,"can take later")
        await key(KEY_ESCAPE)
        await settle(.4)
    print("CHOICE_CHECKPOINT ",checks," checks ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

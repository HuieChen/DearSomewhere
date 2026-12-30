extends "res://tests/five_day_playthrough.gd"
## Focused fixtures complement the fresh-game input route. No real save reads.
var frame_us:=PackedInt64Array()
var last_tick:=0
func sample_frame()->void:
    var now:=Time.get_ticks_usec()
    if last_tick:frame_us.append(now-last_tick)
    last_tick=now

func run()->void:
    process_frame.connect(sample_frame)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable=true
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var c=host.campaign
    var j=c.journey
    host.core.save_path="user://qa/rework/core.json"
    host.preferences.path="user://qa/rework/preferences.json"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    host.busy=false
    var source:=JSON.stringify(j.catalog)
    for language:String in ["zh","en"]:
        host.preferences.values.language=language
        root.size=Vector2i(1280,720) if language=="zh" else Vector2i(1920,1080)
        j.path="user://qa/rework/"+language+".json"
        verify(j.new_journey() and not j.state.has("private_sheet"),"old format needs no private sheet")
        j.state.intro_seen=true
        j.state.evidence.attic_key="key"
        c._build_loft()
        await settle(.6)
        await shot(language+"-loft")
        if not await click("PersonalStationery"):break
        var input:=node("PrivateWords") as TextEdit
        if not verify(input!=null,"stationery opens"):break
        input.insert_text_at_caret("A".repeat(2001))
        await settle()
        verify(node("KeepPrivateSheet").disabled,"no overlong import")
        input.text=""
        input.insert_text_at_caret("Thursday\n周四")
        await settle()
        await shot(language+"-private")
        if not await click("KeepPrivateSheet"):break
        verify(j.load_journey() and j.state.get("private_sheet","")=="Thursday\n周四","local Unicode and newline round trip")
        if not await click("PersonalStationery"):break
        node("PrivateWords").text="discard"
        await click("CancelPrivateSheet")
        verify(j.state.get("private_sheet","")=="Thursday\n周四","cancel preserves the existing sheet")
        j.state.day=5
        verify(j.select_chapter(1) and j.state.get("private_sheet","")=="Thursday\n周四","private sheet follows chapter replay")
        verify(not j.state.chapter_saves["5"].has("private_sheet") and j.select_chapter(5),"no hidden copy in the chapter slot")
        j.state.selected="somewhere"
        preload("res://tests/after_case_fixture.gd").ready_for_draft(j)
        for id:String in j.event("somewhere").get("after",[]):
            j.state.events[id].step=j.event(id).steps.size()
            j.state.events[id].done=true
        host._post_office_room(1)
        await settle(.5)
        host._close()
        c._open_paper(j.current_step())
        await settle(.45)
        if not verify(node("UsePrivateSheet")!=null and node("LetterText").text=="","final draft starts empty"):break
        await shot(language+"-choose")
        await click("UsePrivateSheet")
        var reuse:=node("UsePrivateSheet")
        verify(node("LetterText").text=="Thursday\n周四" and (reuse==null or not reuse.visible),"explicit import only once")
        await shot(language+"-brought")
        host._close()
        c._build_loft()
        await settle(.5)
        if not await click("PersonalStationery"):break
        node("PrivateWords").select_all()
        node("PrivateWords").delete_selection()
        await settle()
        await click("KeepPrivateSheet")
        verify(not j.state.has("private_sheet"),"clear the private sheet")
        verify(j.select_chapter(1) and j.select_chapter(5) and not j.state.has("private_sheet"),"cleared sheet stays gone when switching chapters")
        j.new_journey()
        j.state.intro_seen=true
        j.state.day=3
        j.state.selected="war_letter"
        for id:String in j.event("war_letter").get("after",[]):
            j.state.events[id].step=j.event(id).steps.size()
            j.state.events[id].done=true
        j.state.events.war_letter.step=2
        j.state.events.war_letter.collected=true
        j.state.flags.war_opened=true
        j.state.evidence.war_identity=j.event("war_letter").steps[1].gives.war_identity
        host._post_office_room(0)
        await settle(.5)
        c._start_conversation(j.current_step())
        await settle(.6)
        var opening:String=node("SpokenLine").text
        await click("AdvanceDialogue")
        await settle(.3)
        var second:String=node("SpokenLine").text
        verify(second!=opening and host.modal.get_meta("emotion")=="thoughtful","Arthur responds to the letter handoff")
        await shot(language+"-arthur")
        var other: String="zh" if language=="en" else "en"
        host.modal.locale=other
        host.modal.refresh_language.call()
        verify(node("SpokenLine").text!=second and host.modal.get_meta("emotion")=="thoughtful","language changes keep the same thought")
        host.modal.locale=language
        host.modal.refresh_language.call()
        verify(node("SpokenLine").text==second,"return to the same line in the original language")
        if not await click("PreviousSpokenLine"):break
        verify(node("SpokenLine").text==opening and not node("PreviousSpokenLine").visible,"go back without signing")
        await click("AdvanceDialogue")
        await settle(.25)
        await key(KEY_ESCAPE)
        await settle(.35)
        verify(j.load_journey() and j.token()=="war_letter:2","close and reload without delivery")
        c._start_conversation(j.current_step())
        await settle(.5)
        verify(node("SpokenLine").text==second,"resume exact spoken turn")
        for i in 8:
            if node("AskResident").visible:break
            await click("AdvanceDialogue")
        if not await click("AskResident"):break
        await settle(.4)
        verify(j.token()=="war_letter:2" and not node("AskResident").visible,"voluntary conversation does not sign")
        await shot(language+"-story")
        await key(KEY_ESCAPE)
        await settle(.3)
        host.sound.set_muted(true)
        c._start_conversation(j.current_step())
        await settle(.6)
        verify(host.modal._reaction==null and not node("AskResident").visible,"resume a silent follow-up without restarting it")
        host._close()
        host.sound.set_muted(false)
    # Isolate direction from signature state. Use catalogue beats and the real audio bus.
    var talk=preload("res://scripts/rebuild/scene_dialogue.gd").new()
    var direction=preload("res://scripts/campaign/conversation_direction.gd")
    host.add_child(talk)
    talk.configure("Anne","…",[])
    talk.set_line_immediately("Anne","…")
    await settle(.55)
    for id:String in ["offer:1/0","offer:1/2","offer:1/14","offer:1/art3"]:
        talk.direct_page({"beat":direction.beat(id),"line_id":id},host.sound)
        verify(talk.get_meta("emotion")==direction.beat(id)[0],"authored beat "+id)
    await settle(.1)
    verify(is_instance_valid(talk._reaction) and talk._reaction.stream!=null,"understated paper cue loads")
    # Repeat the actual final comic beat. Its mood changes when the art changes.
    for i in 3:
        talk.direct_page({"beat":direction.beat("offer:1/art3"),"line_id":"same"+str(i)},host.sound)
        verify(talk._pending_sound.is_empty(),"no cue for repeated mood")
    talk.direct_page({"beat":["angry",""],"line_id":"example"},host.sound)
    talk.direct_page({},host.sound)
    verify(talk.get_meta("emotion")=="neutral","unmarked line clears previous mood")
    talk.direct_page({"beat":direction.beat("returned_mayor:1/1"),"line_id":"returned_mayor:1/1"},host.sound)
    verify(not talk._pending_sound.is_empty(),"the mayor’s first bark is queued")
    talk.direct_page({},host.sound)
    verify(talk._pending_sound.is_empty() and is_instance_valid(talk._reaction) and not talk._reaction.playing,"quick advance drops a queued response")
    talk.queue_free()
    verify(JSON.stringify(j.catalog)==source,"original text and translations are immutable")
    process_frame.disconnect(sample_frame)
    frame_us.sort()
    if frame_us.size()>0:
        print("FRAME_US count=",frame_us.size()," p95=",frame_us[ceili(frame_us.size()*.95)-1]," p99=",frame_us[ceili(frame_us.size()*.99)-1]," peak_static=",OS.get_static_memory_peak_usage())
    print("EXPERIENCE_REWORK checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

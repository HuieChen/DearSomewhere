extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    var lang:="en" if en else "zh"
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language=lang
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var campaign=host.campaign
    var j=campaign.journey
    j.path="user://qa/short-counter.json"
    j.new_journey()
    j.state.intro_seen=true
    for day in range(1,6):
        host._close()
        j.state.day=day
        host._post_office_room(0)
        await wait_ready()
        var before:String=campaign._morning_transcript(en)
        var heading:="Day %d"%day if en else "第 %d 天"%day
        verify(heading not in before,"unheard morning cannot be read")
        if not await click("OpeningMossnerBubble"):break
        if day==1:
            await key(KEY_ESCAPE)
            verify(j.token()=="grandmother:0" and campaign._morning_transcript(en).is_empty(),"leaving a handoff does not collect or advance")
            await click("OpeningMossnerBubble")
        var pages:int=0
        while node("CampaignConversation")!=null and pages<10:
            await settle(.28)
            var spoken=node("SpokenLine")
            if not is_instance_valid(spoken):break
            verify(spoken.get_theme_font_size("normal_font_size")*root.get_final_transform().get_scale().x>=19.5,"counter ink at 960 "+str(day))
            verify(spoken.get_content_height()<=spoken.size.y+1,"current handoff fits the actual paper "+str(day))
            if pages==0:await shot("morning-"+str(day))
            await click(host.modal.advance_name)
            pages+=1
        print("MORNING ",day," advances=",pages)
        verify(pages>0 and pages<=(4 if day==1 else 3),"at most four advances to handle the mail")
        if not verify(node("DailyMailDesk")!=null,"counter is already playable"):break
        await key(KEY_ESCAPE)
        verify(j.load_journey(),"handoff survives reload")
        campaign.show_mail_records()
        await settle(.4)
        var normal:String=node("CampaignJournalText").text
        if not await click("MorningChat"):break
        var body=node("CampaignJournalText")
        for line:Dictionary in campaign._counter_exchange(day):verify(line[lang] in body.text,"every archived turn is present")
        verify(heading in body.text,"the latest public discussion is present")
        if day<5:
            verify(("Day %d"%(day+1) if en else "第 %d 天"%(day+1)) not in body.text,"tomorrow remains private")
        await shot("counter-notes-"+str(day))
        if await click("MorningChat"):verify(body.text==normal,"return to the same field notes")
    print("COUNTER_READ ",checks," / failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

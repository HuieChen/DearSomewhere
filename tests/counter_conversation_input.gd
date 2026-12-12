extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    var lang:="en" if en else "zh"
    var ask_more:bool="--ask-mossner" in OS.get_cmdline_user_args()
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
    var consecutive:Array=campaign._dialogue_pages([
        {"speaker":"Mossner","en":"Your grandma never threw away the stub under the old label."},
        {"speaker":"Mossner","en":"Both addresses were right, just a week apart. Good thing I checked the date it went back out."}
    ],"en")
    for page:Dictionary in consecutive:
        verify(not page.text.is_empty() and page.text==page.text.strip_edges(),"paragraph break stays off the edge of a page")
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
        var reply:Array=campaign._counter_reply(day)
        if ask_more:
            await settle(.4)
            var question:=await reach_question()
            if not verify(question!=null and question.visible,"a question beside the normal continue arrow"):break
            verify(question.text==campaign.COUNTER_QUESTIONS[day][int(en)],"today’s question in the current language")
            var font:=question.get_theme_font("font")
            var width:=font.get_string_size(question.text,HORIZONTAL_ALIGNMENT_LEFT,-1,question.get_theme_font_size("font_size")).x
            verify(width<=question.size.x-question.get_theme_stylebox("normal").get_minimum_size().x,"whole question is visible "+str(day))
            verify(not question.get_global_rect().intersects(node("SpokenLine").get_global_rect()),"question clear of dialogue")
            await shot("question-"+str(day))
            if not await click("AskResident"):break
            await settle(.4)
            verify(not question.visible and campaign._morning_transcript(en)==before,"asking alone creates no journal entry")
            await shot("reply-"+str(day))
            await key(KEY_ESCAPE)
            verify(campaign._morning_transcript(en)==before and not campaign._morning_seen(),"interrupted answer is retryable")
            if not await click("OpeningMossnerBubble"):break
            await settle(.35)
            if not await reach_question():break
            if not await click("AskResident"):break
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
        verify(pages>0 and pages<=(8 if ask_more else 3),"ordinary handoff stays short and the extra story is optional")
        if not verify(node("DailyMailDesk")!=null,"counter is already playable"):break
        await key(KEY_ESCAPE)
        verify(j.load_journey(),"handoff survives reload")
        campaign.show_mail_records()
        await settle(.4)
        var normal:String=node("CampaignJournalText").text
        if not await click("MorningChat"):break
        var body=node("CampaignJournalText")
        for line:Dictionary in campaign._morning_words(day):verify(line[lang] in body.text,"every archived turn is present")
        for line:Dictionary in reply:
            verify((line[lang] in body.text)==ask_more,"only the completed optional conversation is archived")
        verify(heading in body.text,"the latest public discussion is present")
        if day<5:
            verify(("Day %d"%(day+1) if en else "第 %d 天"%(day+1)) not in body.text,"tomorrow remains private")
        await shot("counter-notes-"+str(day))
        if await click("MorningChat"):verify(body.text==normal,"return to the same field notes")
    if ask_more and errors.is_empty():
        host._close()
        j.new_journey()
        j.state.intro_seen=true
        host._post_office_room(0)
        await wait_ready()
        await click("OpeningMossnerBubble")
        await settle(.4)
        var handoff:=node("PersonalLetterHandoff")
        if verify(handoff!=null and node("AskResident").visible,"first letter and question are available together"):
            var letter:=handoff.get_node("DeskLetter_grandmother") as Control
            await click_at(letter.get_global_rect().get_center())
            await settle(.8)
            verify(j.load_journey() and j.state.events.grandmother.get("collected",false),"clicking the physical letter still takes it immediately")
            verify(campaign._morning_words(1)==campaign._counter_exchange(1),"taking the letter does not record the extra conversation")
    print("COUNTER_READ ",checks," / failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func reach_question()->Button:
    var question:=node("AskResident") as Button
    for page in 3:
        if question==null or question.visible:break
        await click(host.modal.advance_name)
        await settle(.3)
    return question

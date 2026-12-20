extends "res://tests/five_day_playthrough.gd"

# Capture rendered ink, independently of the arrays used by the archive.
# Adjacent pages of one speech may have split mid-sentence.
var shown:Array[String]=[]
var last_speaker:=""
var page_separator:=""

func capture_turn(who:String,words:String)->void:
    if who!=last_speaker:
        shown.append(who+"\n"+words)
        last_speaker=who
    else:
        shown[-1]+=page_separator+words

func capture_page()->void:
    var speaker:=node("Speaker") as Label
    var line:=node("SpokenLine") as RichTextLabel
    if not verify(speaker!=null and line!=null and not line.get_parsed_text().is_empty(),"rendered speaker and line"):return
    capture_turn(speaker.text,line.get_parsed_text())

func compare_record(body:RichTextLabel,heading:String,before:String,day:int)->void:
    var full:=body.get_parsed_text()
    var tail:="" if before.is_empty() else "\n\n"+before
    verify(full.ends_with(tail),"earlier mornings stay in order "+str(day))
    var entry:=full.trim_suffix(tail)
    var actual:=heading+"\n\n"+"\n\n".join(shown)
    verify(entry==actual,"record equals the visible exchange on day "+str(day))
    var proof:=FileAccess.open(evidence+"day-%d.json"%day,FileAccess.WRITE)
    if verify(proof!=null,"save comparison for day "+str(day)):
        proof.store_string(JSON.stringify({"screen":actual,"journal":entry},"  "))
        proof.close()

var counter_layout:Dictionary={}

func check_counter_frame(day:int,phase:String)->void:
    var label:="day %d %s "%[day,phase]
    var paper=node("CampaignConversation")
    if not verify(is_instance_valid(paper),label+"dialogue open"):return
    var interior=node("PostOfficeInterior")
    if not verify(is_instance_valid(interior) and interior.is_visible_in_tree(),label+"live room"):return
    verify(host.post_office_room_index==0 and interior.counter_foreground.is_visible_in_tree(),label+"left room")
    verify(not paper.has_node("PersonalLetterHandoff") and paper.find_child("DeskLetter_*",true,false)==null,label+"no second desk or loose letter")
    verify(paper.get_child(0).name=="ConversationShade" and paper.get_child(1)==paper._left_portrait,label+"no cutaway between room and cast")
    verify(paper._left_portrait.is_visible_in_tree() and paper._right_portrait.is_visible_in_tree(),label+"both portraits")
    var parts:Dictionary={
        "Anne":paper._left_portrait, "Mossner":paper._right_portrait,
        "paper":paper.get_node("DialogueLeaf"), "name":paper.get_node("Speaker"),
        "close":paper.get_node("CloseDialogue"), "next":paper.get_node(paper.advance_name),
        "room":interior.counter_foreground,
    }
    if phase=="question":parts["question"]=paper.get_node("AskResident")
    for role:String in parts:
        var actual:Rect2=parts[role].get_global_rect()
        if not counter_layout.has(role):counter_layout[role]=actual
        var expected:Rect2=counter_layout[role]
        verify(actual.is_equal_approx(expected),label+role+" aligned: %s vs %s"%[actual,expected])

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    var lang:="en" if en else "zh"
    page_separator=" " if en else ""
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
        if ask_more:verify(j.save(),"save before talking on day "+str(day))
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
        shown.clear()
        last_speaker=""
        var reply:Array=campaign._counter_reply(day)
        if ask_more:
            await settle(.4)
            var question:=await reach_question(true)
            if not verify(question!=null and question.visible,"a question beside the normal continue arrow"):break
            verify(question.text==campaign.COUNTER_QUESTIONS[day][int(en)],"today’s question in the current language")
            var font:=question.get_theme_font("font")
            var width:=font.get_string_size(question.text,HORIZONTAL_ALIGNMENT_LEFT,-1,question.get_theme_font_size("font_size")).x
            verify(width<=question.size.x-question.get_theme_stylebox("normal").get_minimum_size().x,"whole question is visible "+str(day))
            verify(not question.get_global_rect().intersects(node("SpokenLine").get_global_rect()),"question clear of dialogue")
            var arrow:Control=host.modal.get_node(host.modal.advance_name)
            verify(question.position.x>=300 and question.position.x+question.size.x<=arrow.position.x,"question stays on paper and clear of continue "+str(day))
            check_counter_frame(day,"question")
            await shot("question-"+str(day))
            if not await click("AskResident"):break
            await settle(.4)
            verify(not question.visible and campaign._morning_transcript(en)==before,"asking alone creates no journal entry")
            check_counter_frame(day,"reply")
            var answer_text:String=node("SpokenLine").get_parsed_text()
            var prompt_text:String=question.text
            await shot("reply-"+str(day))
            await key(KEY_ESCAPE)
            verify(j.load_journey(),"reload after interrupted answer")
            verify(campaign._morning_transcript(en)==before and not campaign._morning_seen(),"interrupted answer is retryable")
            if not await click("OpeningMossnerBubble"):break
            await settle(.35)
            if not verify(node("AskResident")!=null and node("AskResident").disabled and not node("AskResident").visible,"resume without asking twice"):break
            verify(node("SpokenLine").get_parsed_text()==answer_text,"return to Mossner’s answer")
            # Anne also speaks the final line of the first day's exchange.
            # Her optional question is its own entry, not another wrapped page.
            last_speaker=""
            capture_turn("Anne",prompt_text)
        var pages:int=0
        while node("CampaignConversation")!=null and pages<10:
            await settle(.28)
            var spoken=node("SpokenLine")
            if not is_instance_valid(spoken):break
            verify(spoken.get_theme_font_size("normal_font_size")*root.get_final_transform().get_scale().x>=19.5,"counter ink at 960 "+str(day))
            verify(spoken.get_content_height()<=spoken.size.y+1,"current handoff fits the actual paper "+str(day))
            capture_page()
            if day==1 and ("书信事务所" in spoken.get_parsed_text() or "Letter Office" in spoken.get_parsed_text()):
                verify(node("Speaker").text=="Mossner","Mossner points out the Letter Office")
                await shot("letter-office-intro-"+str(pages))
            if pages==0:
                check_counter_frame(day,"morning")
                await shot("morning-"+str(day))
            await click(host.modal.advance_name)
            pages+=1
        print("MORNING ",day," advances=",pages)
        var source:Array=reply if ask_more else campaign._counter_exchange(day)
        verify(pages>0 and pages==campaign._dialogue_pages(source,lang).size(),"all pages of the chosen exchange before handoff")
        if not verify(node("DailyMailDesk")!=null,"counter is already playable"):break
        await key(KEY_ESCAPE)
        verify(j.load_journey(),"handoff survives reload")
        campaign.show_mail_records()
        await settle(.4)
        var normal:String=node("CampaignJournalText").text
        if not await click("MorningChat"):break
        var body=node("CampaignJournalText")
        compare_record(body,heading,before,day)
        if day==1:
            for phrase:String in (["Letter Office","on the right","desk","neighbour"] if en else ["书信事务所","右边","桌前","代写"]):
                verify(phrase in body.text,"heard the writing invitation without asking: "+phrase)
        for line:Dictionary in campaign._counter_exchange(day):verify(line[lang] in body.text,"the handoff is present")
        for line:Dictionary in reply:
            verify((line[lang] in body.text)==ask_more,"only the completed optional conversation is archived")
        verify(heading in body.text,"the latest public discussion is present")
        if day<5:
            verify(("Day %d"%(day+1) if en else "第 %d 天"%(day+1)) not in body.text,"tomorrow remains private")
        await shot("counter-notes-"+str(day))
        if await click("MorningChat"):verify(body.text==normal,"return to the same field notes")
    verify(j.state.day==5 and j.state.briefings.get("5",false),"all five morning handoffs completed")
    if ask_more and errors.is_empty():
        host._close()
        j.new_journey()
        j.state.intro_seen=true
        host._post_office_room(0)
        await wait_ready()
        await click("OpeningMossnerBubble")
        await settle(.4)
        check_counter_frame(1,"reopened")
        await reach_question()
        verify(node("AskResident").visible,"the first question is available before taking the letter")
        # The former envelope shortcut must not accept mail through a conversation.
        await click_at(Vector2(800,525))
        await settle(.24)
        verify(j.token()=="grandmother:0" and not j.state.events.grandmother.get("collected",false),"no invisible pickup in the middle of the scene")
        if await click("AdvanceDialogue"):
            await settle(.6)
            var desk:=node("DailyMailDesk")
            if verify(is_instance_valid(desk) and j.token()=="grandmother:1","the physical desk takes over after dialogue"):
                var letter:=desk.get_node("DeskLetter_grandmother") as Control
                await shot("first-desk")
                await click_at(letter.get_global_rect().get_center())
                await settle(.8)
                verify(j.load_journey() and j.state.events.grandmother.get("collected",false),"clicking the physical letter still takes it immediately")
                verify(campaign._morning_words(1)==campaign._counter_exchange(1),"taking the letter does not record the extra conversation")
    # The last surface is the journal or the opened cord. Close it through
    # the player path before retiring paper sounds and freeing the host.
    if is_instance_valid(host.modal):
        await key(KEY_ESCAPE)
        await wait_ready()
    verify(not is_instance_valid(host.modal),"last counter surface closed before teardown")
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1600
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"counter audio retired before teardown")
    host.queue_free()
    await process_frame
    await process_frame
    print("COUNTER_READ ",checks," / failures=",errors.size())
    quit(0 if errors.is_empty() else 1)

func reach_question(record_pages:=false)->Button:
    var question:=node("AskResident") as Button
    for page in 10:
        if record_pages:capture_page()
        if question==null or question.visible:break
        await click(host.modal.advance_name)
        await settle(.3)
    return question

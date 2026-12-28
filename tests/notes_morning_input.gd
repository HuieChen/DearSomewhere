extends "res://tests/five_day_playthrough.gd"
## Rebuild the physical room as well as the slip. The first conversation
## must never come from a previous day's stack or start a delivery.

const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")

func morning(day:int, initial:Dictionary)->bool:
    var c=host.campaign
    var j=c.journey
    j.state=initial.duplicate(true)
    host.core.state.day=day
    host.core.state.minute=540
    j.state.day=day
    j.state.selected=""
    j.state.briefings={}
    for old_day in range(1,day):
        j.state.briefings[str(old_day)]=true
    for event:Dictionary in j.catalog.events:
        if int(event.day)>=day and event.id!="grandmother":continue
        var item:Dictionary=j.state.events[event.id]
        item.done=true
        if event.id=="grandmother":item.collected=true
        item.step=event.steps.size()
    host._post_office_room(0)
    await wait_ready()
    var pile:=node("CounterMailPile")
    if not verify(pile!=null and node("OpeningMossnerBubble")!=null,"morning counter %d"%day):return false
    var letters:=pile.find_children("DeskLetter_*","",false,false)
    var batch:Array=Desk.BATCHES[day-1]
    verify(letters.size()==batch.size(),"only this batch on day %d"%day)
    for id:String in batch:
        verify(pile.has_node("DeskLetter_"+id),"present at dawn "+id)
    var token:String=j.token()
    if not verify(not j.current_id().is_empty() and int(j.event(j.current_id()).day)==day,"current day before handoff %d"%day):return false
    if not await click("OpenTasks"):return false
    await settle(.32)
    if not verify(node("TasksToBag")!=null and node("TasksToMap")==null and node("FollowTask")!=null,"local handoff, day %d"%day):return false
    await shot("morning-%d"%day)
    if not await click("TasksToBag"):return false
    await key(KEY_ESCAPE)
    await settle(.34)
    if not verify(not c._morning_seen() and node("FollowTask")!=null and j.token()==token,"a look in the bag never takes today's assignment"):return false
    if not await click("FollowTask"):return false
    await settle(.55)
    if not verify(node("CampaignConversation")!=null and node("MapInspection")==null,"Mossner speaks on day %d"%day):return false
    verify(j.token()==token and not c._morning_seen(),"still waiting for the player on day %d"%day)
    await shot("greeting-%d"%day)
    if day in [3,4]:
        if not await check_morning_record(day):return false
    host._close()
    await settle(.22)
    return true

func check_morning_record(day:int)->bool:
    var c=host.campaign
    var en:bool=host.preferences.values.language=="en"
    var heard:=""
    var pages:=0
    while node("CampaignConversation")!=null and pages<12:
        await settle(.3)
        var line:=node("SpokenLine") as RichTextLabel
        if not verify(line!=null and line.get_content_height()<=line.size.y+1,"every word fits on page %d"%pages):return false
        var words:=line.get_parsed_text()
        heard+=words.replace(" ","").replace("\n","")
        if "Visible" in words:await shot("check-visible")
        if not await click(host.modal.advance_name):return false
        pages+=1
    if not verify(c._morning_seen() and node("DailyMailDesk")!=null,"the conversation ends at the desk"):return false
    await key(KEY_ESCAPE)
    await settle(.4)
    if not await click("OpenFieldNotes"):return false
    await settle(.35)
    if not await click("MorningChat"):return false
    await settle(.28)
    var body:=node("CampaignJournalText")
    if not verify(body!=null,"handovers are available in the journal"):return false
    var recalled:String=body.text.replace(" ","").replace("\n","")
    var clues:Array
    if day==3:
        clues=["Threeletters","cloth","oldaddress","forwarded"] if en else ["三封","布面","旧地址","转了好几手"]
        verify(Desk.BATCHES[day-1].size()==3 and "blank" in Desk.BATCHES[day-1],"two immediate choices plus cloth")
    else:
        clues=["Visible","open","whohe’swritingto"] if en else ["Visible","拆开核对","写给谁"]
        verify("社区中心" not in heard and "communitycentre" not in heard,"no destination before reading Visible's letter")
    for clue:String in clues:
        verify(clue in heard and clue in recalled,"heard and remembered "+clue)
    await shot("conversation-%d"%day)
    return true

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        quit(2)
        return
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.core.save_path="user://qa/morning-world.json"
    host.preferences.path="user://qa/morning-settings.json"
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/morning-desk.json"
    verify(j.new_journey(),"isolated mornings")
    j.state.intro_seen=true
    var initial:Dictionary=j.state.duplicate(true)
    for day in range(1,6):
        if not await morning(day,initial):break
    print("MORNING_NOTES checks=",checks," failures=",errors)
    host.sound.shutdown()
    await settle(.35)
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

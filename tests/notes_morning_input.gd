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
    host._close()
    await settle(.22)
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

extends "res://tests/five_day_playthrough.gd"

class LongAssignment extends "res://scripts/campaign/five_day_campaign.gd":
    func _task_summary()->String:
        return host._tr("等南星在社区中心签收后，再把有爪印的回执带回邮局。把回执留在书桌边，顺便看看外婆留在阁楼里的信。",
            "Wait for Nanxing at the community centre, then carry his paw-signed receipt back to the post office. Leave it by the writing desk, then look for Grandma’s letter upstairs.")

func run()->void:
    var locale:="en" if OS.get_cmdline_user_args().has("--english") else "zh"
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540) if locale=="en" else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language=locale
    var journey=host.campaign.journey
    journey.path="user://qa/slip-pages.json"
    if not verify(journey.new_journey(),"create isolated game"):quit(1);return
    journey.state.intro_seen=true
    host._post_office_room(0)
    await settle(.6)
    var hud:=node("OpenTasks")
    var artwork:=preload("res://scripts/campaign/task_slip.gd").texture("clipped")
    verify(hud.size.y <= 160 and is_equal_approx(hud.size.aspect(),artwork.get_size().aspect()),"compact HUD keeps the supplied drawing in proportion")
    await shot("counter-"+locale)
    await click("OpenTasks")
    verify(node("CurrentTask")!=null and node("NextTaskPage")==null,"one task needs no pagination")
    var page_bounds:=node("TaskSlip").get_global_rect()
    var footer:=node("TasksToBag").get_global_rect()
    verify(node("TaskSlip").texture==artwork,"single-row page uses the full source artwork")
    await shot("single-"+locale)
    await key(KEY_ESCAPE)
    var ids:Array[String]=[]
    for item:Dictionary in journey.catalog.events:
        if item.id==journey.current_id() or item.id in host.campaign.State.PERSONAL_LETTERS:continue
        journey.state.events[item.id].collected=true
        ids.append(str(item.id))
        if ids.size()==6:break
    journey.state["task_marks"]={str(journey.state.day):["briefing"]}
    var snapshot:String=JSON.stringify(journey.state)
    await click("OpenTasks")
    if not verify(node("TaskPageNumber")!=null,"overflow mail has pages"):quit(1);return
    verify(node("TaskPageNumber").text=="1 / 3" and node("PreviousTaskPage").disabled,"first page and start boundary")
    var seen:Array[String]=[]
    for index in 3:
        var sheet:=node("TaskSlip")
        verify(sheet.texture==artwork and sheet.get_global_rect()==page_bounds and node("TasksToBag").get_global_rect()==footer,"sheet and footer stay in place on page %d"%index)
        verify(sheet.get_global_rect().encloses(node("TasksToBag").get_global_rect()),"footer fits page %d"%index)
        verify(not node("TaskPageNumber").get_global_rect().intersects(node("TasksToBag").get_global_rect()),"page count clears bag link")
        var counter:=node("TaskPageNumber")
        verify(absf(counter.get_global_rect().get_center().y-node("NextTaskPage").get_global_rect().get_center().y)<4.0,"page number shares the arrows’ baseline")
        for line in sheet.find_children("*","Label",false,false):
            if line.name=="LastTaskMark" or line.name=="CurrentTask" or str(line.name).begins_with("PendingTask"):
                verify(line.get_line_count()==line.get_visible_line_count(),"all ink fits "+str(line.name))
        for button in sheet.find_children("FindMail_*","Button",true,false):
            seen.append(str(button.name).trim_prefix("FindMail_"))
        verify(node("FindMail_grandmother")==null,"private envelope is absent")
        if index==0:
            await shot("tasks-first-"+locale)
            await click("NextTaskPage")
        elif index==1:
            await key(KEY_PAGEDOWN)
    verify(node("TaskPageNumber").text=="3 / 3" and node("NextTaskPage").disabled,"last page and end boundary")
    verify(node("LastTaskMark")!=null,"latest completion stays available after the pending mail")
    for id in ids:verify(seen.count(id)==1,"listed once "+id)
    await shot("tasks-last-"+locale)
    await key(KEY_PAGEUP)
    verify(node("TaskPageNumber").text=="2 / 3","keyboard goes back one page")
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(host.modal) and JSON.stringify(journey.state)==snapshot,"closing restores room with all progress intact")
    var long_task:=LongAssignment.new()
    long_task.host=host
    long_task.journey=journey
    preload("res://scripts/campaign/task_slip.gd").open(long_task)
    await settle(.32)
    var line:=node("CurrentTask") as Label
    var pieces:PackedStringArray=[line.text]
    await shot("long-"+locale)
    while true:
        for continuation in node("TaskSlip").find_children("TaskContinuation*","Label",false,false):
            pieces.append(continuation.text)
            verify(continuation.size.y<=72 and continuation.get_line_count()==continuation.get_visible_line_count(),"continued ink fits its printed row")
        verify(node("TaskSlip").texture==artwork and node("TaskSlip").get_global_rect()==page_bounds and node("TasksToBag").get_global_rect()==footer,"long copy preserves the paper, clip, and footer position")
        var next:=node("NextTaskPage")
        if next==null or next.disabled:break
        await key(KEY_PAGEDOWN)
    verify(pieces.size()>1 and "".join(pieces).replace(" ","")==long_task._task_summary().replace(" ",""),"every word of the long task remains readable")
    await key(KEY_ESCAPE)
    long_task.free()
    for day in range(1,6):
        journey.state.day=day
        journey.state.selected=""
        for event:Dictionary in journey.catalog.events:
            journey.state.events[event.id].done=int(event.day)<day
            journey.state.events[event.id].collected=false
        var id:String=journey.current_id()
        verify(not id.is_empty() and int(journey.event(id).day)==day,"exercise an authored task from day %d"%day)
        await key(KEY_T)
        var sheet:=node("TaskSlip")
        if not verify(sheet!=null,"open task slip on day %d"%day):quit(1);return
        var destination:=node("TasksToBag")
        if destination==null:destination=node("TasksToMap")
        verify(destination!=null and sheet.texture==artwork and sheet.get_global_rect()==page_bounds and destination.get_global_rect()==footer,"day %d keeps the original geometry"%day)
        verify(node("TaskSlipHeading").text.contains(str(day)) and node("CurrentTask").size.y<=72 and not node("CurrentTask").text.is_empty(),"day %d has its own heading and task"%day)
        await key(KEY_ESCAPE)
    print("TASK_PAGES ",locale," checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)

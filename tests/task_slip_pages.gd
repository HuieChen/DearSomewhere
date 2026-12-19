extends "res://tests/five_day_playthrough.gd"

class LongAssignment extends "res://scripts/campaign/five_day_campaign.gd":
    func _task_summary()->String:
        return host._tr("等南星在社区中心签收后，再把有爪印的回执带回邮局。把回执留在书桌边，顺便看看外婆留在阁楼里的信。",
            "Wait for Star South at the community centre, then carry his paw-signed receipt back to the post office. Leave it by the writing desk, then look for Grandma’s letter upstairs.")

func run()->void:
    var locale:="en" if OS.get_cmdline_user_args().has("--english") else "zh"
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540)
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
    print("TASK_STOCK ",hud.position," ",hud.size," stock ",artwork.get_size())
    verify(hud.position.is_equal_approx(Vector2(10,132)) and hud.size.is_equal_approx(artwork.get_size()*.420),"counter task paper keeps the street door clear at the enlarged size")
    verify(hud.material==null,"HUD shows the original untextured stock")
    var preview:=hud.get_node("TaskPreview0") as Label
    verify(hud.get_meta("current_task")==host.campaign._task_summary() and not preview.text.is_empty(),"current task is visible without opening the sheet")
    verify(preview.is_visible_in_tree() and preview.get_line_count()==preview.get_visible_line_count(),"HUD task ink fits the printed row")
    for action in ["PostOfficeExit","ToWorkroom","AtticEntry"]:
        var door:=node(action)
        if door:verify(not hud.get_global_rect().has_point(door.get_global_rect().get_center()),"the task slip leaves "+action+" reachable")
    await shot("counter-"+locale)
    await click("OpenTasks")
    verify(node("CurrentTask")!=null and node("NextTaskPage")==null,"one task needs no pagination")
    var page_bounds:=node("TaskSlip").get_global_rect()
    var footer:=node("TasksToBag").get_global_rect()
    verify(node("TaskSlip").texture==artwork and node("TaskSlip").material==null,"single-row page uses the untextured source artwork")
    var field_notes := node("OpenMailRecords") as Button
    var ink_width:=field_notes.get_theme_font("font").get_string_size(field_notes.text,HORIZONTAL_ALIGNMENT_LEFT,-1,field_notes.get_theme_font_size("font_size")).x
    verify(ink_width+field_notes.get_theme_stylebox("normal").get_minimum_size().x<=field_notes.size.x,"field note label fits between the paper margins")
    await shot("single-"+locale)
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(node("TaskSlip")==null and node("OpenTasks")!=null,"closing the original sheet returns to the job slip"):quit(1);return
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
    await click_at(node("PreviousTaskPage").get_global_rect().get_center())
    verify(node("TaskPageNumber").text=="1 / 3","a click past the start does not close or turn the page")
    var middle:=page_bounds.get_center()
    await roll_paper(middle,-1)
    await roll_paper(Vector2(1440,370),1)
    verify(node("TaskPageNumber").text=="1 / 3","wheel ignores first boundary and desk outside paper")
    await roll_paper(middle,1)
    verify(node("TaskPageNumber").text=="2 / 3","wheel follows the page arrows")
    await roll_paper(middle,-1)
    verify(node("TaskPageNumber").text=="1 / 3","wheel can retrace one page")
    var seen:Array[String]=[]
    for index in 3:
        var sheet:=node("TaskSlip")
        verify(sheet.texture==artwork and sheet.get_global_rect()==page_bounds and node("TasksToBag").get_global_rect()==footer,"sheet and footer stay in place on page %d"%index)
        verify(sheet.get_global_rect().encloses(node("TasksToBag").get_global_rect()),"footer fits page %d"%index)
        verify(not node("TaskPageNumber").get_global_rect().intersects(node("TasksToBag").get_global_rect()),"page count clears bag link")
        var counter:=node("TaskPageNumber")
        var header:=[node("TaskSlipHeading"),node("PreviousTaskPage"),counter,node("NextTaskPage"),node("CloseTaskSlip")]
        for column in range(1,header.size()):
            var left:Rect2=header[column-1].get_global_rect()
            var right:Rect2=header[column].get_global_rect()
            verify(left.end.x+3.0<=right.position.x,"header gap on page %d between %s and %s"%[index+1,header[column-1].name,header[column].name])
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
    await roll_paper(middle,1)
    verify(node("TaskPageNumber").text=="3 / 3","wheel stops at the last mark")
    await click("OpenMailRecords")
    await click("MapFromMailRecords")
    await wait_ready()
    await click("ClosePaperMap")
    await wait_ready()
    await click("BackToTasks")
    verify(node("TaskPageNumber").text=="3 / 3" and node("LastTaskMark")!=null,"notes and map return to the same last task")
    await shot("returned-"+locale)
    await key(KEY_PAGEUP)
    verify(node("TaskPageNumber").text=="2 / 3","keyboard goes back one page")
    # Even when the footer offers the bag instead of a map, M is available.
    await key(KEY_M)
    await wait_ready()
    if not verify(node("ClosePaperMap")!=null,"keyboard opens map from the middle task page"):quit(1);return
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(node("TaskPageNumber")!=null and node("TaskPageNumber").text=="2 / 3","keyboard returns to the middle page"):quit(1);return
    await click("CloseTaskSlip")
    await wait_ready()
    verify(not is_instance_valid(host.modal) and JSON.stringify(journey.state)==snapshot,"mouse close from a later page preserves the original state")
    await click("OpenTasks")
    verify(node("TaskPageNumber").text=="1 / 3","reopening after exploration shows the current assignment")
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
        journey.state["briefings"]={}
        journey.state.task_marks.erase(str(day))
        for event:Dictionary in journey.catalog.events:
            journey.state.events[event.id].done=int(event.day)<day
            journey.state.events[event.id].collected=false
        var id:String=journey.current_id()
        verify(not id.is_empty() and int(journey.event(id).day)==day,"exercise an authored task from day %d"%day)
        host.campaign._refresh_task_caption()
        await process_frame
        verify(hud.get_meta("current_task")==host.campaign._task_summary() and preview.get_line_count()==preview.get_visible_line_count(),"day %d current task updates directly on the HUD"%day)
        verify(hud.get_node("TaskCaption").text.contains(str(day)),"day %d HUD heading follows the actual day"%day)
        for row in range(3):
            var ink:=hud.get_node("TaskPreview%d"%row) as Label
            var shaded:=Rect2(769,[394,518,650][row],405,78)
            var scale:=hud.size.x/artwork.get_width()
            var source_rect:=Rect2(ink.position/scale+Vector2(688,181),ink.size/scale)
            if day==1:print("INK ",row," area ",shaded," control ",source_rect," font height ",ink.get_line_height()," logical size ",ink.size," ink ",ink.text)
            verify(shaded.encloses(source_rect) and ink.get_line_count()==ink.get_visible_line_count(),"day %d ink stays in shaded slot %d"%[day,row+1])
        await key(KEY_T)
        var sheet:=node("TaskSlip")
        if not verify(sheet!=null,"open task slip on day %d"%day):quit(1);return
        var next_action:=node("TasksToMap") if node("TasksToMap")!=null else node("TasksToBag")
        verify(sheet.texture==artwork and sheet.get_global_rect()==page_bounds and next_action!=null and next_action.get_global_rect()==footer,"day %d keeps the original geometry"%day)
        await settle(.32)
        await shot("before-handoff-%d-%s"%[day,locale])
        verify(node("CurrentTask").text.contains("Mossner"),"before handoff the slip names the person to talk to on day %d"%day)
        verify(node("TaskSlipHeading").text.contains(str(day)) and node("CurrentTask").size.y<=72 and not node("CurrentTask").text.is_empty(),"day %d has its own heading and task"%day)
        await key(KEY_ESCAPE)
        var old_ink:=preview.text
        var tick:=hud.get_node("TaskHudCompletionTick") as Control
        if day==1:
            verify(journey.submit("grandmother:0",{"heard":true},"post_office").is_empty(),"day 1 can save the handoff")
        else:
            journey.state.briefings[str(day)]=true
            verify(journey.save_with_mark("briefing"),"day %d can save the morning briefing"%day)
        verify(tick.visible and preview.text==old_ink,"day %d checks the old assignment first"%day)
        await settle(1.15)
        verify(not tick.visible and preview.text!=old_ink and not preview.text.is_empty(),"day %d shows the new assignment in the same slip"%day)
        await key(KEY_T)
        await settle(.32)
        var after:=node("CurrentTask") as Label
        if verify(after!=null,"reopen updated task after day %d handoff"%day):
            verify(not after.text.contains("Mossner") and not after.text.is_empty(),"new task replaces briefing on day %d"%day)
            verify(after.get_line_count()==after.get_visible_line_count(),"next instruction is fully visible on day %d"%day)
            if day==5 and locale=="en":
                verify(after.text.replace("\n"," ")=="Check on Star South at the community centre.","day 5 keeps Star South and the destination in one task row")
            await shot("after-handoff-%d-%s"%[day,locale])
        await key(KEY_ESCAPE)
        if day==1:
            var anne_task:String=hud.get_meta("current_task")
            verify(journey.collect_mail("offer",["offer"]),"another envelope can be collected first")
            verify(tick.visible and host.campaign.task_hud_checks.front()!=anne_task,"collecting the flyer does not check off Anne’s letter")
            await settle(1.15)
    journey.state.day=3
    journey.state.briefings["3"]=true
    journey.state.selected="war_letter"
    journey.state.events.war_letter.done=false
    journey.state.events.war_letter.collected=true
    journey.state.events.war_letter.step=1
    host._shop_room("record_store")
    await settle(.35)
    hud=node("OpenTasks")
    preview=hud.get_node("TaskPreview0") as Label
    var written:=PackedStringArray()
    for row:Label in hud.rows:
        if not row.text.is_empty():written.append(row.text)
    var expected:String=host.campaign._task_summary().replace(" ","")
    verify(not expected.is_empty() and " ".join(written).replace(" ","").replace("\n","")==expected,"away from the post office, the clipped slip shows the destination and the full letter name")
    await shot("remote-return-"+locale)
    for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
        root.size=size
        await settle(.12)
        verify(Rect2(Vector2.ZERO,Vector2(1600,900)).encloses(hud.get_global_rect()),"HUD fits canvas at "+str(size))
        verify(hud.get_global_rect().encloses(preview.get_global_rect()),"task stays on supplied stationery at "+str(size))
        await shot("hud-"+locale+"-"+str(size.x))
    var other:="zh" if locale=="en" else "en"
    host.preferences.values.language=other
    host.campaign._refresh_task_caption()
    verify(hud.get_meta("current_task")==host.campaign._task_summary(),"HUD switches to the selected language immediately")
    print("TASK_PAGES ",locale," checks=",checks," failures=",errors)
    if errors.is_empty():
        host._close_window_after_save()
    else:
        quit(1)

extends "res://tests/five_day_playthrough.gd"

class LongAssignment extends "res://scripts/campaign/five_day_campaign.gd":
    func _task_summary()->String:
        return host._tr("等南星在社区中心签收后，再把有爪印的回执带回邮局。把回执留在书桌边，顺便看看外婆留在阁楼里的信。",
            "Wait for Star South at the community center, then carry his paw-signed receipt back to the post office. Leave it by the writing desk, then look for Grandma’s letter upstairs.")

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
    verify(hud.position.is_equal_approx(Vector2(10,132)) and is_equal_approx(hud.size.x,artwork.get_width()*.420) and hud.size.y<artwork.get_height()*.420 and hud.sheet==artwork,"counter task paper keeps the street door clear at the enlarged size")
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
    verify(node("TaskSlip").stock_sheet==artwork and node("TaskSlip").material==null and node("TaskSlip").fold==224,"single-row page folds the unused paper without a shader")
    verify(page_bounds.encloses(footer) and node("CurrentTask").get_global_rect().end.y+12<footer.position.y,"folded footer stays below the current task")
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
    var folded_center:=page_bounds.get_center()
    page_bounds=node("TaskSlip").get_global_rect()
    footer=node("TasksToBag").get_global_rect()
    verify(page_bounds.get_center().distance_to(folded_center)<1,"opening the full task list keeps the same centre")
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
    verify(node("LastTaskMark")==null and node("DailyTaskMarks")!=null,"completed mail leaves the pending list and counts towards the tally")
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
    verify(node("TaskPageNumber").text=="3 / 3" and node("LastTaskMark")==null and node("DailyTaskMarks")!=null,"notes and map return to the same pending mail, with history separate")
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
        verify(node("TaskSlip").stock_sheet==artwork and node("TaskSlip").get_global_rect().get_center().distance_to(folded_center)<1.0 and node("TaskSlip").get_global_rect().encloses(node("TasksToBag").get_global_rect()),"long copy preserves the clip, centre and footer")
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
        # The private letter is already upstairs before the first welcome.
        journey.state.events.grandmother.done=true
        journey.state.events.grandmother.collected=true
        journey.state.events.grandmother.step=journey.event("grandmother").steps.size()
        var id:String=journey.current_id()
        if day==1:verify(journey.token()=="mayor:0","first assignment is the pink letter")
        verify(not id.is_empty() and int(journey.event(id).day)==day,"exercise an authored task from day %d"%day)
        host.campaign._refresh_task_caption()
        await process_frame
        verify(hud.get_meta("current_task")==host.campaign._task_summary() and preview.get_line_count()==preview.get_visible_line_count(),"day %d current task updates directly on the HUD"%day)
        verify(hud.get_node("TaskCaption").text.contains(str(day)),"day %d HUD heading follows the actual day"%day)
        for row in range(3):
            var ink:=hud.get_node("TaskPreview%d"%row) as Label
            if ink.text.is_empty():continue
            verify(ink.get_line_count()==ink.get_visible_line_count() and ink.get_rect().end.x+3.0<=node("TaskHudCompletionTick").position.x,"day %d ink stays left of the check %d"%[day,row+1])
            verify(ink.position.y>=102 and ink.get_rect().end.y<=hud.size.y-37,"day %d line %d fits one continuous action band"%[day,row+1])
        await key(KEY_T)
        var sheet:=node("TaskSlip")
        if not verify(sheet!=null,"open task slip on day %d"%day):quit(1);return
        var next_action:=node("TasksToBag")
        verify(node("TasksToMap")==null,"day %d stays at the counter until handoff"%day)
        verify(sheet.stock_sheet==artwork and sheet.get_global_rect().get_center().distance_to(folded_center)<1.0 and next_action!=null and sheet.get_global_rect().encloses(next_action.get_global_rect()),"day %d keeps the original paper and footer alignment"%day)
        await settle(.32)
        await shot("before-handoff-%d-%s"%[day,locale])
        var snapshot_day:Dictionary=journey.state.duplicate(true)
        if not await click("TasksToBag"):quit(1);return
        await settle(.3)
        if not verify(node("CampaignSatchel")!=null,"bag from day %d before greeting"%day):quit(1);return
        if day%2:await key(KEY_ESCAPE)
        else:await click("CloseBag")
        await settle(.42)
        if not verify(node("TaskSlip")!=null and journey.state==snapshot_day,"day %d still needs its greeting after returning"%day):quit(1);return
        verify(root.gui_get_focus_owner()==node("TasksToBag"),"day %d restores the bag link"%day)
        verify(node("CurrentTask").text.contains("Mossner"),"before handoff the slip names the person to talk to on day %d"%day)
        verify(node("TaskSlipHeading").text.contains(str(day)) and node("CurrentTask").size.y<=72 and not node("CurrentTask").text.is_empty(),"day %d has its own heading and task"%day)
        await key(KEY_ESCAPE)
        var old_ink:=preview.text
        var tick:=hud.get_node("TaskHudCompletionTick") as Control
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
                verify(after.text.replace("\n"," ")=="Check on Star South at the community center.","day 5 keeps Star South and the destination in one task row")
            await shot("after-handoff-%d-%s"%[day,locale])
        await key(KEY_ESCAPE)
        if day==1:
            var pink_task:String=hud.get_meta("current_task")
            verify(journey.collect_mail("offer",["offer"]),"another envelope can be collected first")
            verify(tick.visible and host.campaign.task_hud_checks.front()!=pink_task,"collecting the flyer does not check off the pink letter")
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

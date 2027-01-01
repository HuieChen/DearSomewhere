extends "res://tests/five_day_playthrough.gd"
## Direct inspection, page turns with a parked lens and the second-day return docket.
const Paper=preload("res://scripts/campaign/campaign_paper.gd")

func on_desk(id:String,index:int)->Control:
    host._close()
    var j=host.campaign.journey
    var event:Dictionary=j.event(id)
    j.state.day=int(event.day)
    j.state.briefings={str(j.state.day):true}
    for dep:String in event.get("after",[]):
        j.state.events[dep].done=true
        j.state.events[dep].step=j.event(dep).steps.size()
    j.state.selected=id
    j.state.events[id].step=index
    j.state.events[id].collected=true
    if id=="tarot_damage":
        host._shop_room("tarot_shop")
        await settle(.4)
    if id=="maya_truth":
        j.state.flags.maya_letter_permission=true
        j.state.flags.maya_letter_read=true
        if host.view!="bookstore":
            host._shop_room("bookstore")
            await settle(.35)
    var paper=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    if not verify(j.current_step().get("kind")=="inspect","active inspection for "+id):
        quit(1)
        return null
    paper.configure(host.campaign,j.current_step())
    await settle(.4)
    var tab:=node("CampaignClose") as Button
    verify(tab.get_global_rect().size.x>=80 and not tab.get_theme_stylebox("normal") is StyleBoxEmpty,"return tab is visible on "+id)
    verify(Rect2(0,0,1600,900).encloses(tab.get_global_rect()) and not tab.get_global_rect().intersects(paper.finish_button.get_global_rect()),"separate close and finish actions on "+id)
    return paper

func check_source_returns(en:bool)->void:
    var c=host.campaign
    var sources:={
        "mayor:2":[host._tr("名牌","name tag"),host._tr("存根","stub")],
        "tarot_damage:0":[host._tr("外箱","carton"),host._tr("牌盒","case")],
        "maya_fracture:0":[host._tr("节目单","programme"),host._tr("访谈","interview")],
        "rae:0":[host._tr("索引","index"),host._tr("登记","register")]
    }
    for token:String in sources:
        for first in 2:
            var work:={"page":first,"seen":[float(first)],"enclosure_returned":true}
            for face in [first,1-first,first]:
                work.page=face
                var saved:=work.duplicate(true)
                for brief in [true,false]:
                    var next:String=c._resume_inspection(token,work,brief)
                    verify(sources[token][1-first] in next,"resume at missing source "+token+str(first))
                verify(work==saved,"reopening a hint never moves the bookmark or adds evidence")
    var back:Dictionary=Paper.InspectionPages.data["returned_mayor:0"]
    var register_first:={"page":1,"seen":[]}
    verify(host._tr("签收簿","register") in Paper.source_question("returned_mayor:0",back,register_first,en),"starting at the register needs no prior print")
    register_first.seen=[1.0]
    verify(Paper.source_question("returned_mayor:0",back,register_first,en).is_empty(),"the register is already checked")
    register_first.page=0
    verify(host._tr("收件栏","address") in Paper.source_question("returned_mayor:0",back,register_first,en),"now inspect the address side")
    var parcel:Dictionary=Paper.InspectionPages.data["tarot_damage:0"]
    var draft:={"page":1,"seen":[]}
    var inside:=Paper.source_question("tarot_damage:0",parcel,draft,en)
    verify(host._tr("牌盒","case") in inside and host._tr("折","bent") not in inside,"inner case question gives no finding away")
    draft.seen=[1.0]
    verify(Paper.source_question("tarot_damage:0",parcel,draft,en).is_empty(),"do not question an inspected case")
    draft.page=0
    var outer:=Paper.source_question("tarot_damage:0",parcel,draft,en)
    verify(host._tr("外箱","carton") in outer and host._tr("牌盒","case") not in outer,"only the carton is left")
    verify(host._tr("折","bent") in parcel.pages[1].note[int(en)] and host._tr("装箱单","packing slip") not in parcel.pages[1].note[int(en)],"the note records the visible damage without the later handoff")

func check_parcel_reentry(en:bool)->void:
    var j=host.campaign.journey
    var parcel:=(await on_desk("tarot_damage",0)) as Paper
    if not verify(parcel!=null,"the parcel opens at the tarot shop"):return
    if not await click("PageNext"):return
    await settle(.25)
    await inspect_detail()
    if not verify(parcel.page==1 and parcel.answer.seen==[1],"check only the case first"):return
    if node("InspectionLoupe").visible:await key(KEY_ESCAPE)
    if not await click("CampaignClose"):return
    var key_word:String=host._tr("外箱","carton")
    var tab:=node("CampaignInteract") as Button
    if not verify(tab!=null and key_word in tab.text and tab.accessibility_name==tab.text and key_word in host.campaign._task_summary(),"the missing carton is named on the counter and task slip"):return
    var findings:Array=host.campaign._observed_facts("tarot_damage",en)
    var pages:Array=Paper.InspectionPages.data["tarot_damage:0"].pages
    verify(pages[1].note[int(en)] in findings and pages[0].note[int(en)] not in findings,"the case did not reveal the seal")
    if not verify(j.load_journey() and not j.recovered_backup and j.token()=="tarot_damage:0","load the original case checkpoint"):return
    if not await click("CampaignInteract"):return
    await settle(.4)
    parcel=host.modal as Paper
    if not verify(parcel!=null and parcel.page==1 and parcel.answer.seen==[1] and parcel.finish_button.disabled,"resume at the case with the carton still unchecked"):return
    if not await click("PagePrevious"):return
    await settle(.25)
    await inspect_detail()
    verify(parcel.answer.seen.count(0)==1 and parcel.answer.seen.count(1)==1 and not parcel.finish_button.disabled,"inspect the carton last without repeating the case")
    if node("InspectionLoupe").visible:await key(KEY_ESCAPE)
    await click("CampaignClose")
    await wait_ready()

func run()->void:
    var en:=OS.get_cmdline_user_args().has("--english")
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.path="user://qa/desk-settings.json"
    host.core.save_path="user://qa/desk-core.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/desk-turn.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await settle(.35)
    check_source_returns(en)
    var first=await on_desk("mayor",2)
    if not await click("LoupeDock"):
        quit(1)
        return
    var dock=node("MagnifierRestTag")
    if not verify(is_instance_valid(dock),"the loupe has a label"):
        quit(1)
        return
    var in_hand:String=dock.text
    await key(KEY_PAGEDOWN)
    var desk=node("EvidenceDesk")
    verify(first.page==1 and desk.lens.visible and not desk.carrying,"Page Down keeps the glass parked")
    verify(node("MagnifierRestTag").text==in_hand,"the visible action still returns the glass")
    verify(first.answer.seen.is_empty(),"turning never records evidence")
    verify(host._tr("存根","stub") in host.campaign._resume_inspection("mayor:2",first.answer,true),"unchecked bookmark opens on the stub")
    await click("MagnifierRestTag")
    verify(not desk.lens.visible and node("MagnifierRestTag").text!=in_hand,"the tag matches the action")
    await click("LoupeDock")
    var wheel=InputEventMouseButton.new()
    wheel.button_index=MOUSE_BUTTON_WHEEL_UP
    wheel.pressed=true
    wheel.position=root.get_final_transform()*desk.get_global_transform()*desk.OBJECT.get_center()
    wheel.global_position=wheel.position
    Input.parse_input_event(wheel)
    await settle(.4)
    verify(first.page==0 and node("EvidenceDesk").lens.visible and node("MagnifierRestTag").text==in_hand,"wheel and keyboard agree")
    await click("MagnifierRestTag")
    await inspect_detail()
    verify(first.answer.seen==[0] and first.finish_button.disabled,"only the photo has been checked")
    if node("InspectionLoupe").visible:await key(KEY_ESCAPE)
    await click("CampaignClose")
    await wait_ready()
    for brief in [true,false]:
        var destination:String=host.campaign._return_visit(j.current_step(),brief)
        verify(host._tr("存根","stub") in destination,"the return trip names the unchecked stub")
    var reopened=await on_desk("mayor",2)
    verify(reopened.page==0 and reopened.answer.seen==[0],"reopening at the photo does not count the stub")
    await click("CampaignClose")
    await wait_ready()
    j.state.events.mayor.step=j.event("mayor").steps.size()
    j.state.events.mayor.done=true
    j.state.events.mayor.choices["4"]={"choice":"paw"}
    j.state.evidence.receipt=j.event("mayor").steps.back().gives.receipt
    var returned=await on_desk("returned_mayor",0)
    host.campaign._refresh_task_caption()
    verify(host.campaign.task_hud_text==("Smooth the folds" if en else "展开纸角，抚平折痕"),"begin with the fold before consulting the register")
    await solve_address()
    await inspect_detail()
    await click("CampaignClose")
    verify(("register" in host.campaign.task_hud_text if en else "签收簿" in host.campaign.task_hud_text),"leaving mid-inspection points to the other source")
    host.campaign.show_tasks()
    await settle()
    if not await click("TasksToInspect"):
        quit(1)
        return
    returned=host.modal
    await click("PageNext")
    var ledger=node("EvidenceDesk")
    if not await click("LedgerPencil"):return
    await click("PencilRow0")
    verify(0 in ledger.crossed_rows and not ledger.found,"cross out a candidate without choosing it")
    await click("PencilRow0")
    verify(ledger.crossed_rows.is_empty(),"erase the exclusion")
    await click("LedgerPencil")
    await click("RegisterEntry1")
    if not await wait_for_table_write("returned letter and register"):return
    await click("PagePrevious")
    if not await wait_for_table_write("back to the returned envelope"):return
    await settle(.28)
    var register:String=host._tr("签收簿","register")
    verify(returned.page==0 and node("ReturnDocket")==null and returned.finish_button.disabled,"there is no filing control on the envelope")
    verify(register in returned.notice.text and register in host.campaign._task_summary(),"the note and checklist say where to turn for the slips")
    verify(returned.answer.seen.size()==2 and not returned.answer.has("return_disposition"),"no automatic filing decision")
    await click("PageNext")
    if not await wait_for_table_write("return to filing slips"):return
    await settle(.28)
    verify(("filing slip" in host.campaign._task_summary() if en else "归档签" in host.campaign._task_summary()),"the two findings leave a decision for the player")
    var docket=node("ReturnDocket")
    if verify(is_instance_valid(docket),"a filing choice remains after checking both documents"):
        for removed in ["ComparisonSlip","OpenReferenceSlip"]:
            verify(node(removed)==null,"no redundant return control "+removed)
        for name in ["MagnifierRestTag","LedgerPencil","LoupeDock","PageNext","CampaignClose"]:
            var tool=node(name)
            verify(is_instance_valid(tool) and not docket.get_global_rect().intersects(tool.get_global_rect()),"filing choices clear "+name)
        verify(not docket.get_global_rect().intersects(returned.finish_button.get_global_rect()),"finish button clears the filing choices")
        for option in ["unclaimed","mailroom","signed_return"]:
            var label:=node("FilingText_"+option) as Label
            verify(label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x,"filing choice fits "+option)
        var margin:=node("LedgerMargin") as Label
        var last_row:=node("LedgerInk2")
        print("Ledger layout ",last_row.get_rect()," ",margin.get_rect()," text lines ",margin.get_line_count()," height ",margin.get_line_height())
        verify(margin.position.y>=last_row.get_rect().end.y and margin.get_rect().end.y<=340,"the final note clears the last row and the bottom edge")
        await shot("return-filing")
        await click("ReturnDisposition_signed_return")
        verify(not returned.finish_button.disabled,"file after comparing the receipt")
        await shot("return-picked")
        await click("PagePrevious")
        if not await wait_for_table_write("keep the chosen slip"):return
        await settle(.28)
        verify(not returned.finish_button.disabled and register not in returned.notice.text and returned.answer.get("return_disposition")=="signed_return","a valid choice needs no extra turn")
        await click("CampaignClose")
        verify(("File the return" in host.campaign.task_hud_text if en else "确认退件" in host.campaign.task_hud_text),"the small slip remembers the selection")
    await check_parcel_reentry(en)
    var comparison=await on_desk("maya_truth",1)
    var blank=node("ComparisonText1")
    if not verify(is_instance_valid(blank),"second paper on the desk"):
        quit(1)
        return
    await click_at(blank.get_global_transform()*Vector2(75,376))
    verify(comparison.answer.seen.is_empty() and not node("EvidenceDesk").lens.visible,"the blank margin gives no clue")
    for i in 2:
        var body=node("ComparisonText"+str(i))
        if not verify(is_instance_valid(body),"Maya shows source "+str(i)):break
        var original:String=body.get_parsed_text()
        var entry:Dictionary=Paper.InspectionPages.data["maya_truth:1"].pages[i]
        for pair:Array in entry.pencil_quotes:
            verify(original.contains(pair[int(en)]),"pencil marks come from the actual text")
        verify(body.get_content_height()<=body.size.y+1,"the full passage fits on sheet "+str(i))
        await click_at(body.get_global_transform()*Vector2(60,26))
        await settle(.5)
        verify(node("EvidenceDesk").lens.visible and i in comparison.answer.seen,"the first line on sheet "+str(i)+" picks up the lens and records only that source")
        verify(comparison.answer.seen.size()==i+1 and comparison.finish_button.disabled==(i==0),"both sources are still required")
        verify(body.get_parsed_text()==original and body.get_content_height()<=body.size.y+1,"the marked copy keeps the entire original")
        verify(comparison.notice.text.is_empty(),"no duplicate caption under the marked copies")
        if node("EvidenceDesk").lens.visible:await key(KEY_L)
        if i==0:
            await shot("one-source")
            await click("CampaignClose")
            comparison=await on_desk("maya_truth",1)
            verify(comparison.answer.seen==[0] and comparison.finish_button.disabled,"returning to the bookshop keeps just one marked copy")
            verify(node("ComparisonText0").get_parsed_text()==original,"returning keeps the complete marked manuscript")
            await shot("reopened")
    var give:=comparison.finish_button as Button
    verify(give.get_theme_font("font").get_string_size(give.text,HORIZONTAL_ALIGNMENT_LEFT,-1,give.get_theme_font_size("font_size")).x+give.get_theme_stylebox("normal").get_minimum_size().x<=give.size.x,"the full return caption fits")
    await shot("two-sources")
    await click("CampaignClose")
    await wait_ready()
    verify(not is_instance_valid(host.modal),"the comparison sheet closes before teardown")
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"desk audio retired before teardown")
    host.queue_free()
    await process_frame
    await process_frame
    print("DESK_CONTINUITY checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)


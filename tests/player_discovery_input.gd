extends "res://tests/five_day_playthrough.gd"

func move_glass(desk:Control,point:Vector2)->void:
    var event:=InputEventMouseMotion.new()
    event.position=root.get_final_transform()*desk.get_global_transform()*point
    event.global_position=event.position
    Input.parse_input_event(event)
    await process_frame

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var campaign=host.campaign
    var j=campaign.journey
    var folder:="user://qa/discovery/"
    j.path=folder+"journey.json"
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"settings.json"
    host.preferences.values.language="en" if en else "zh"
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await settle()
    verify("Mossner" in campaign._task_summary(),"fresh slip identifies the counter handoff")
    # This checkpoint opens the published second-day register with the same
    # papers and dependencies a player has after collecting Theo's request.
    j.state.day=2
    j.state.briefings={"2":true}
    j.state.selected="theo"
    for dep in j.event("theo").get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
        j.state.events[dep].done=true
    j.state.events.theo.collected=true
    j.state.events.theo.step=1
    j.save()
    if verify(campaign.can_inspect_here(),"the player has the item at the counter"):
        campaign.show_tasks()
        await settle()
        await click("TasksToInspect")
    var desk=node("EvidenceDesk")
    if not verify(is_instance_valid(desk),"task action reaches the actual inspection desk"):
        finish_run()
        return
    verify(not desk.lens.visible and not desk.found,"a player chooses when to take the lens")
    for index in desk.ledger_hits.size():
        var ink_line:=node("LedgerInk%d"%index) as Label
        verify(ink_line!=null and ink_line.get_line_count()*ink_line.get_line_height()<=ink_line.size.y and ink_line.get_theme_font("font")==desk.Trace.HAND,"complete legible register entry "+str(index))
    var pencil=node("LedgerPencil")
    var tag=node("MagnifierRestTag")
    verify(not tag.get_global_rect().intersects(pencil.get_global_rect()),"the two wood-mounted controls have separate targets")
    await click("LedgerPencil")
    await click("PencilRow0")
    await click("PencilRow2")
    verify(0 in desk.crossed_rows and 2 in desk.crossed_rows and not desk.found,"any candidate can be marked without earning evidence")
    await key(KEY_ESCAPE)
    verify(is_instance_valid(desk) and not desk.pencilling,"one Escape puts the pencil down on this desk")
    await shot("ledger-pencil")
    await click("CampaignClose")
    verify(j.load_journey(),"saved game loads")
    campaign.open_current()
    await settle()
    desk=node("EvidenceDesk")
    if not verify(is_instance_valid(desk),"the same envelope reopens from disk"):
        finish_run()
        return
    verify(0 in desk.crossed_rows and 2 in desk.crossed_rows and not desk.found,"pencil hypotheses survive closing and reloading")
    await click("LedgerPencil")
    await click("PencilRow0")
    verify(0 not in desk.crossed_rows and 2 in desk.crossed_rows,"the player can reverse a guess")
    await key(KEY_L)
    verify(desk.lens.visible and not desk.pencilling,"L puts the pencil down and takes the lens")
    var row:Rect2=desk.other_rows[-1].rect
    var edge:=Vector2(row.end.x+15,row.get_center().y)
    await move_glass(desk,edge)
    verify(desk.lens.focus_marks.proximity>0 and not desk.found,"a nearby nonmatching entry gives a visible optical cue")
    await move_glass(desk,row.get_center())
    await settle(.55)
    verify(not desk.found and not desk.last_comparison.is_empty(),"reading the wrong candidate gives its real information")
    await move_glass(desk,desk.mark.get_center())
    await settle(.16)
    verify(desk.lens.focus_marks.progress>0 and not desk.found,"the ring fills before the clue is read")
    await shot("lens-focusing")
    await settle(.55)
    verify(not desk.found and host.modal.answer.seen.is_empty() and node("ClaimPickup").highlighted==-1,"the glass never identifies the right object or confirms a row")
    await key(KEY_L)
    verify(not desk.lens.visible,"the shortcut returns the tool")
    await click_at(desk.get_global_transform()*row.get_center())
    verify(node("ClaimPickup").active_tag>=0,"touching a loose claim selects that tag")
    await key(KEY_L)
    verify(desk.lens.visible,"glass is available alongside pairing")
    await click("MagnifierRestTag")
    verify(not desk.lens.visible,"the same tray tab returns the lens")
    var slip=node("ComparisonSlip")
    if is_instance_valid(slip):
        verify(not slip.get_global_rect().intersects(node("LedgerPencil").get_global_rect()),"the comparison slip has a separate place")
        verify(desk.reference_paper.visible,"both sources are already on the counter")
        await click("ComparisonSlip")
        verify(not desk.reference_paper.visible,"fold the reference away")
        await click("ComparisonSlip")
        verify(desk.reference_paper.visible,"the actual reference can be opened beside the register")
        var claim:=desk.reference_paper.get_node("ClaimText") as RichTextLabel
        verify(claim.get_content_height()<=claim.size.y,"the complete claim is legible at once")
        await shot("compare-register")
        await click("ComparisonSlip")
    host._close()
    host._post_office_room(1)
    await settle()
    verify(not campaign.can_inspect_here(),"the task never jumps across the office to inspect")
    # Check the printed words at the narrow viewport after the fifth morning briefing.
    j.state.day=5
    j.state.briefings["5"]=true
    j.state.selected="dog_gift"
    for event:Dictionary in j.catalog.events:
        if int(event.day)<5:
            j.state.events[event.id].step=event.steps.size()
            j.state.events[event.id].done=true
    j.state.events.dog_gift.step=0
    j.state.events.dog_gift.collected=true
    campaign._refresh_task_caption()
    var hud=node("OpenTasks")
    var ink:=""
    for line:Label in hud.rows:ink+=line.text
    verify(("centre" in ink and "Star South" in ink) if en else ("社区中心" in ink and "南星" in ink),"the day-five slip shows both place and resident without opening it")
    await shot("fifth-morning-slip")
    finish_run()

func finish_run()->void:
    print("DISCOVERY_INPUT checks=%d failures=%d"%[checks,errors.size()])
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)


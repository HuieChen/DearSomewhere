extends "res://tests/five_day_playthrough.gd"
const Tasks = preload("res://scripts/campaign/task_slip.gd")
const CoverTag = preload("res://scripts/ui/cover_paper_button.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    for locale in ["zh","en"]:
        await inspect_locale(locale)
    print("UI_REFERENCE_FLOW checks=%d failures=%d" % [checks,errors.size()])
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    quit(0 if errors.is_empty() else 1)

func inspect_locale(locale:String)->void:
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var path:="user://qa/ui-reference/"+locale+"/"
    host.core.save_path=path+"legacy.json"
    host.preferences.path=path+"settings.json"
    host.preferences.values.language=locale
    var journey=host.campaign.journey
    journey.path=path+"story.json"
    verify(journey.new_journey(),"write isolated existing journey "+locale)
    var initial:=FileAccess.get_sha256(journey.path)
    host._title()
    await settle(.85)
    if not await click("NewShift"):return
    await settle(.35)
    var paper:=node("PaperSheet")
    var action:=node("SheetAction_0") as CoverTag
    if not verify(paper!=null and node("CoverConfirmationPaper")!=null and action!=null,"restart uses cover colors and the original tag interaction"):
        return
    verify(action.art.texture.atlas==preload("res://assets/authoring/opening_cover_20261204/elements/start.png"),"restart uses original tag texture")
    verify(action.translated_ink.text==("开始新旅程" if locale=="zh" else "Start over"),"restart has localized ink")
    verify(action.blank_ink.get_shader_parameter("colored_stock") and action.blank_ink.get_shader_parameter("stock_ink")==CoverTag.START_INK and action.translated_ink.get_theme_color("font_color")==Color.WHITE,"restart uses the original Start ink on the tag with a white caption")
    verify(paper.get_global_rect().grow(-22).encloses(node("SheetBody").get_global_rect()) and not node("SheetBody").get_global_rect().intersects(action.get_global_rect()),"backup explanation fits above the action")
    for dimensions:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
        root.size=dimensions
        await settle(.20)
        verify(Rect2(0,0,1600,900).encloses(paper.get_global_rect()) and paper.get_global_rect().get_center().distance_to(Vector2(800,450))<2,"cover prompt remains centered "+locale+str(dimensions))
        await shot("cover_"+locale+"_"+str(dimensions.x))
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(host.modal) and FileAccess.get_sha256(journey.path)==initial,"Esc leaves the existing save byte-identical")
    await click("NewShift")
    await click("CloseSheet")
    verify(not is_instance_valid(host.modal) and FileAccess.get_sha256(journey.path)==initial,"cross leaves the existing save byte-identical")
    journey.state.intro_seen=true
    host._post_office_room(0)
    await settle(.7)
    var task:=node("OpenTasks") as TextureButton
    if not verify(task!=null and task.texture_normal==Tasks.texture("clipped") and task.texture_click_mask!=null,"task HUD uses the author’s red-clip sheet and real alpha hit target"):
        return
    verify(task.position.x<50 and task.get_global_rect().position.y>node("OpenMap").get_global_rect().end.y-9 and is_equal_approx(task.size.aspect(),task.texture_normal.get_size().aspect()),"the task slip sits under the tools in the top left without changing the art ratio")
    verify(not task.get_global_rect().has_point(node("PostOfficeExit").get_global_rect().get_center()),"the center of the painted door stays clickable")
    verify(node("TaskCaption").text==host._tr("第 1 天 · 任务","Day 1 · Tasks") and node("TaskCaption1")==null and not node("TaskCaption").text.contains(host.campaign._task_summary()),"closed paper shows its name without printing the next instruction")
    var door:=node("PostOfficeExit") as Button
    var cue:=door.get_node_or_null("InteractionAccent") as Control
    verify(cue!=null and door.get_theme_stylebox("focus") is StyleBoxEmpty,"painted door uses the shared light instead of a focus border")
    await shot("hud_"+locale)
    if cue!=null:
        door.grab_focus()
        await settle(.20)
        verify(cue.get("amount")>.95 and Rect2(Vector2.ZERO,door.size).grow(-5).encloses(cue.get("surface_light")),"the stationary painted door responds to keyboard focus")
        await shot("door_focus_"+locale)
        door.release_focus()
        await settle(.20)
        door.mouse_entered.emit()
        var motion:Tween=cue.get("motion")
        door.grab_focus()
        verify(motion!=null and motion==cue.get("motion"),"focus does not restart a running hover")
        door.button_down.emit()
        door.mouse_exited.emit()
        door.button_up.emit()
        door.release_focus()
        await settle(.2)
        verify(not cue.get("held") and cue.get("amount")<.01,"release off the door leaves no highlight")
    await click("OpenTasks")
    await settle(.35)
    paper=node("TaskSlip")
    if not verify(paper!=null,"top-left paper opens its full checklist"):return
    verify(paper.texture==task.texture_normal and paper.size==Tasks.REGIONS.clipped.size,"a single task uses the intact sheet at its original aspect ratio")
    var current:=node("CurrentTask") as Label
    verify(current.get_visible_line_count()==current.get_line_count(),"the active task fits on the printed row in "+locale)
    for id in ["TaskSlipHeading","CurrentTask","TasksToBag","OpenMailRecords","CloseTaskSlip"]:
        verify(paper.get_global_rect().grow(-5.0).encloses(node(id).get_global_rect()),"task field fits its paper "+id)
    verify(node("TaskSlipHeading").get_global_rect().end.y<node("CurrentTask").get_global_rect().position.y,"heading stays above the first printed row")
    await shot("slip_"+locale)
    var notes:=node("OpenMailRecords") as Button
    verify(not notes.get_rect().intersects(node("TasksToBag").get_rect()),"the notes and mailbag buttons have independent tap areas")
    await press_footer_button(notes,"notes_"+locale)
    await settle(.35)
    paper=node("DeliveryRecordsPaper")
    if not verify(paper!=null and paper.get_global_rect().grow(-25.0).encloses(node("CampaignJournalText").get_global_rect()),"task flip reads field notes on unprinted stock"):return
    await shot("notes_"+locale)
    await press_footer_button(node("BackToTasks") as Button,"back_"+locale)
    await click("CloseTaskSlip")
    verify(not is_instance_valid(host.modal),"both sides of the task slip remain dismissible")
    if is_instance_valid(host._street_road) and is_instance_valid(host._street_road.field_sound):
        host._street_road.field_sound.shutdown()
    host.process_mode=Node.PROCESS_MODE_DISABLED
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"cover and task slip audio retired "+locale)
    host.queue_free()
    await settle(.3)


func press_footer_button(button:Button,evidence_name:String)->void:
    if not verify(button!=null and not button.text.is_empty(),"both page controls expose a visible caption"):return
    for state:String in ["normal","hover","pressed","hover_pressed"]:
        verify(button.get_theme_stylebox(state) is StyleBoxTexture,"the "+state+" state has a full paper face")
    var extent:=button.get_global_rect()
    var point:=root.get_final_transform()*extent.get_center()
    var hover:=InputEventMouseMotion.new()
    hover.position=point
    hover.global_position=point
    Input.parse_input_event(hover)
    await settle(.08)
    var down:=InputEventMouseButton.new()
    down.position=point
    down.global_position=point
    down.button_index=MOUSE_BUTTON_LEFT
    down.pressed=true
    Input.parse_input_event(down)
    await settle(.12)
    var pressed:=button.get_global_rect().size
    verify(button.button_pressed and pressed.is_equal_approx(extent.size),
        "holding the mouse keeps a full button face")
    await shot(evidence_name+"_held")
    var up:=down.duplicate() as InputEventMouseButton
    up.pressed=false
    Input.parse_input_event(up)
    await settle(.3)

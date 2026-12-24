extends "res://tests/five_day_playthrough.gd"

func read_notes(first: String, second: String, expected: Vector2i) -> void:
    await key(KEY_T)
    await click("OpenMailRecords")
    if not verify(is_instance_valid(host.modal) and host.modal.name == "MailRecords", "T opens the task list"):
        return
    var body: RichTextLabel = host.modal.find_children("*", "RichTextLabel", true, false)[0]
    verify(body.text.count(first) == expected.x, "observed envelope appears %d times" % expected.x)
    verify(body.text.count(second) == expected.y, "signed register row appears %d times" % expected.y)
    if expected == Vector2i(1, 0): await shot("envelope-only-" + str(host.view))
    if expected == Vector2i(1, 1): await shot("after-register")
    await key(KEY_ESCAPE)
    await settle(.4)

func run() -> void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
        quit(2)
        return
    var english := "--english" in OS.get_cmdline_user_args()
    var locale := int(english)
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600, 900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(1280, 720) if english else Vector2i(1920, 1080)
    if "--large" in OS.get_cmdline_user_args(): root.size = Vector2i(2560, 1440)
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.preferences.values.language = "en" if english else "zh"
    var journey = host.campaign.journey
    verify(journey.new_journey(), "isolated journey created")
    journey.state.day = 2
    journey.state.intro_seen = true
    journey.state.selected = "returned_mayor"
    journey.state.events.returned_mayor.collected = true
    journey.state.evidence.receipt = journey.event("mayor").steps.back().gives.receipt
    verify(journey.save(), "returned envelope is ready at the counter")
    host._post_office_room(1)
    await wait_ready()
    var pages: Array = preload("res://data/campaign/inspection_pages.json").data["returned_mayor:0"].pages
    var first: String = pages[0].note[locale]
    var second: String = pages[1].note[locale]
    var book_icon:=node("OpenBook")
    verify(book_icon!=null and not book_icon.is_visible_in_tree(), "unearned notebook has no toolbar icon")
    await key(KEY_J)
    verify(not is_instance_valid(host.modal), "J cannot open an unearned book")
    var slot:=node("OpenFieldNotes")
    if verify(slot!=null and slot.is_visible_in_tree(),"field notes hold the notebook's place"):
        var bag_x:float=node("OpenBag").position.x
        var slot_x:float=slot.position.x
        await click("OpenFieldNotes")
        await settle(.35)
        verify(is_instance_valid(host.modal) and host.modal.name=="MailRecords","the placeholder is a real notes entry")
        await click("CloseMailRecords")
        await settle(.4)
        journey.state.evidence.notebook="earned"
        await settle(.15)
        verify(not slot.visible and book_icon.is_visible_in_tree() and book_icon.position.x==slot_x and node("OpenBag").position.x==bag_x,"same slot, no shift on receiving the notebook")
        journey.state.evidence.erase("notebook")
        await settle(.15)
    await click("OpenTasks")
    var line:=node("CurrentTask") as Label
    if verify(line!=null,"the first assignment occupies the first printed row"):
        var paper:=line.get_parent() as Control
        verify(Rect2(Vector2.ZERO,paper.size).encloses(line.get_rect()) and line.get_line_height()*line.get_line_count()<=line.size.y,"the assignment fits on the supplied writing paper")
    await shot("tasks-open")
    verify(is_instance_valid(node("CurrentTask")) and not (node("CurrentTask") as Label).text.is_empty(), "task button opens a current, localized assignment")
    await key(KEY_ESCAPE)
    await settle(.4)
    await read_notes(first, second, Vector2i.ZERO)
    host.campaign.open_current()
    await settle(.4)
    await inspect_detail()
    await shot("examined-envelope")
    await key(KEY_ESCAPE)
    await settle(.4)
    verify(journey.load_journey(), "desk checkpoint reloads from disk")
    verify(int(journey.state.events.returned_mayor.step) == 0, "looking at the envelope leaves delivery pending")
    if not await travel("community_center"):
        quit(1)
        return
    verify(host.campaign.persist(), "street and unfinished examination saved together")
    DirAccess.copy_absolute(journey.path, evidence.path_join("street-checkpoint.json"))
    await read_notes(first, second, Vector2i(1, 0))
    if not await travel("post_office"):
        quit(1)
        return
    host.campaign.open_current()
    await settle(.4)
    await click("PageNext")
    await click("RegisterEntry0")
    await key(KEY_ESCAPE)
    await settle(.4)
    await read_notes(first, second, Vector2i(1, 0))
    host.campaign.open_current()
    await settle(.4)
    var row := node("RegisterEntry1")
    if verify(row != null, "desk reopens on the register"):
        row.grab_focus()
        await key(KEY_ENTER)
        await shot("matched-register")
        verify(node("CampaignFinish").disabled,"observing both sources leaves the choice of docket to the player")
        await click("ReturnDisposition_unclaimed")
        await click("CampaignFinish")
        verify(journey.token()=="returned_mayor:0","an unclaimed docket cannot account for the signed receipt")
        await click("ReturnDisposition_signed_return")
        await shot("return-docket")
        await key(KEY_ESCAPE)
        await settle(.45)
        host.campaign.open_current()
        await settle(.5)
        verify(host.modal.answer.get("return_disposition")=="signed_return","the handling decision survives closing the desk")
        await click("CampaignFinish")
        await wait_ready()
        if is_instance_valid(host.modal): await key(KEY_ESCAPE)
        await settle(.4)
        verify(journey.load_journey() and int(journey.state.events.returned_mayor.step) == 1, "confirmed comparison saved")
        await read_notes(first, second, Vector2i.ONE)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    FileAccess.open(evidence.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify({"checks": checks, "failures": errors}, "  "))
    print("JOURNAL_CHECKPOINT ", checks, " checks / ", errors.size(), " failures")
    quit(0 if errors.is_empty() else 1)

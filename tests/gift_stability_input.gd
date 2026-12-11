extends "res://tests/five_day_playthrough.gd"

func put(id: String, cell: Vector2, rotated := false) -> void:
    var previous: Array = host.modal.answer.positions.get(id, [-1,-1,false])
    if bool(previous[2]) != rotated:
        await click("Pack_"+id)
        await click("PackRotate")
    var piece := node("Pack_"+id)
    var grip := piece.get_global_transform() * Vector2(18,14)
    var start := root.get_final_transform()*grip
    var grid := node("PackingBox")
    var target: Vector2 = root.get_final_transform()*(grid.get_global_transform()*(cell*host.modal.cell_size) + grip - piece.global_position)
    var press := InputEventMouseButton.new()
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    press.position = start
    press.global_position = start
    Input.parse_input_event(press)
    await process_frame
    var move := InputEventMouseMotion.new()
    move.position = target
    move.global_position = target
    move.button_mask = MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(move)
    await process_frame
    var release := press.duplicate() as InputEventMouseButton
    release.pressed = false
    release.position = target
    release.global_position = target
    Input.parse_input_event(release)
    await settle(.32)

func open_packing(day: int, id: String, index: int) -> bool:
    var j = host.campaign.journey
    j.state.day = day
    j.state.intro_seen = true
    j.state.selected = id
    j.state.briefings = {str(day):true}
    for dependency: String in j.event(id).get("after", []):
        j.state.events[dependency].step = j.event(dependency).steps.size()
        j.state.events[dependency].done = true
    j.state.events[id].step = index
    j.state.events[id].collected = true
    host._post_office_room(1)
    await wait_ready()
    return await open_current()

func focus_lost_during_pickup(id: String) -> void:
    var carried := node("Pack_"+id)
    var start := root.get_final_transform() * carried.get_global_rect().get_center()
    var press := InputEventMouseButton.new()
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    press.position = start
    press.global_position = start
    Input.parse_input_event(press)
    await process_frame
    var move := InputEventMouseMotion.new()
    move.position = start + Vector2(80, 40)
    move.global_position = move.position
    move.button_mask = MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(move)
    await process_frame
    verify(host.modal.moving_piece, "the held paper follows the pointer before the focus changes")
    host.modal.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    verify(host.modal.drag_item.is_empty() and carried.position == carried.get_meta("resting_position"), "losing focus returns the paper home")
    press.pressed = false
    press.position = move.position
    press.global_position = move.position
    Input.parse_input_event(press)
    await settle()
    verify(not host.modal.answer.positions.has(id), "a release after focus loss does not change the save")

func do_sealing_action() -> void:
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.28)

func verify_carton() -> void:
    var paper = host.modal
    var carton := node("SealingCartonContents")
    if not verify(carton != null, "the lid is beside the box that was just packed"):
        return
    var j = host.campaign.journey
    var prior := "1" if paper.event_id == "portfolio" else "2"
    var layout: Dictionary = j.event(paper.event_id).steps[int(prior)]
    var saved: Dictionary = j.state.events[paper.event_id].choices[prior].positions
    var pitch: float = carton.size.x / float(layout.columns)
    for item: Dictionary in layout.items:
        var piece := node("Packed_"+str(item.id))
        var cell: Array = saved[item.id]
        verify(piece != null and piece.position.is_equal_approx(Vector2(cell[0], cell[1]) * pitch), "sealing shows the saved slot for "+str(item.id))
        if piece != null:
            var leaf := piece.get_child(0) as Control
            verify(is_equal_approx(leaf.rotation, PI*.5 if bool(cell[2]) else 0.0), "sealing preserves the rotation of "+str(item.id))

func verify_print(leaf: Control, caption: Label) -> void:
    var font := caption.get_theme_font("font")
    var font_size := caption.get_theme_font_size("font_size")
    var lines := caption.text.split("\n")
    for line: String in lines:
        verify(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x < caption.size.x, "the full line fits: "+line)
    verify(font.get_height(font_size) * lines.size() <= caption.size.y, "printed lines fit vertically")
    var printing: Rect2 = caption.get_transform() * Rect2(Vector2.ZERO, caption.size)
    verify(Rect2(Vector2.ZERO, leaf.size).grow(.1).encloses(printing), "rotated printing stays on its paper")

func verify_application_print() -> void:
    for id: String in ["cv", "portfolio", "attachments", "process_template", "contact_slip"]:
        var leaf := node("Pack_"+id).get_node("ApplicationDocument") as Control
        for child: Node in leaf.get_children():
            if child is Label:
                verify_print(leaf, child)

func application() -> void:
    var j = host.campaign.journey
    if not verify(await open_packing(1, "portfolio", 1), "application carton opens on day one"):return
    verify_application_print()
    await shot("application-open")
    await focus_lost_during_pickup("cv")
    await put("cv",Vector2(0,0))
    verify(not host.modal.answer.positions.has("cv"),"the lining rejects a placement that used to fit")
    verify("内衬" in node("PackingHint").text or "lining" in node("PackingHint").text,"the failed fit identifies the cardboard")
    await click("Pack_cv")
    var grid := node("PackingBox")
    await click_at(grid.get_global_transform() * (Vector2(1.5,.5) * host.modal.cell_size))
    verify(host.modal.answer.positions.get("cv",[])==[1,0,false],"clicking the piece and an empty slot still places the paper")
    await put("portfolio",Vector2(3,0))
    await put("contact_slip",Vector2(2,3))
    verify(host.modal.answer.positions.contact_slip==[2,3,false],"the card fits but blocks the bottom strip")
    verify(host.modal.finish_button.disabled,"an incomplete arrangement cannot close")
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(await open_current(),"the partial box reopens"):return
    verify(host.modal.answer.positions.contact_slip==[2,3,false],"reopening keeps the player's placement")
    await put("contact_slip",Vector2(0,0))
    await put("attachments",Vector2(2,3),true)
    await put("process_template",Vector2(4,3))
    verify(host.modal.answer.positions.attachments==[2,3,true],"the turned papers fit in the narrow strip")
    verify(is_equal_approx(node("Pack_attachments").get_node("ApplicationDocument").rotation,PI*.5),"the print rotates with the paper")
    var packed_box := node("PackingBox")
    var move := InputEventMouseMotion.new()
    move.position = root.get_final_transform() * (packed_box.get_global_transform() * (Vector2(.5,1.5) * host.modal.cell_size))
    move.global_position = move.position
    Input.parse_input_event(move)
    await settle(.1)
    verify(not node("PackingFootprint").visible,"a successful drop clears the guide while the pointer passes over the packed box")
    verify_application_print()
    await shot("application-packed")
    await click("CampaignFinish")
    verify(j.token()=="portfolio:2","the application advances straight to closing its lid")
    verify_carton()
    await shot("application-lid")
    await do_sealing_action()
    verify(host.modal.answer.actions==["封口"], "closing the lid saves the first step without refolding the material")
    await key(KEY_ESCAPE)
    await wait_ready()
    var saved_work: Dictionary = j.work("portfolio").get("answer", {})
    verify(saved_work.actions==["封口"], "leaving the desk preserves the closed box")
    saved_work.actions = ["合上文件夹", "放进外封", "封口"]
    verify(j.remember("portfolio", "answer", saved_work), "an older closed box is written to the isolated save")
    if not await open_current():return
    verify(host.modal.answer.actions==["封口"] and node("SequenceAction")!=null, "an older save also resumes with the stamp after closing the lid")
    verify(not node("StampCorners").visible and node("SequenceAction").size.x < 100.0, "the stamp picks up at its own paper and leaves the desk free of an idle marker")
    await click("SequenceAction")
    verify(node("StampCorners").visible, "picking up the stamp reveals its corner marks on the closed box")
    var good_path: String = j.path
    var saved_bytes := FileAccess.get_file_as_bytes(good_path)
    j.path = good_path + "/blocked.json"
    await click("SequenceTarget")
    await settle(.28)
    verify(j.token()=="portfolio:2" and host.modal.answer.actions==["封口"] and node("SequenceAction")!=null, "failed final save leaves the stamp available for another try")
    verify(FileAccess.get_file_as_bytes(good_path)==saved_bytes, "the failed stamp attempt preserves saved progress")
    await shot("application-stamp-retry")
    j.path = good_path
    await do_sealing_action()
    verify(j.state.events.portfolio.done and j.state.events.portfolio.choices["2"].actions==["封口", "贴邮票"], "the retry stamps and files the same carton")
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)

func gift() -> void:
    var j = host.campaign.journey
    if not verify(await open_packing(5,"dog_gift",2),"the gift carton opens on day five"):return
    await put("bone",Vector2(1,3))
    await put("toy",Vector2(1,1))
    await put("frame",Vector2(3,1))
    var before: Dictionary = host.modal.answer.positions.duplicate(true)
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and host.modal.answer.positions==before,"scraping leaves saved placements alone")
    verify("骨头" in node("CampaignNotice").text or "bone" in node("CampaignNotice").text,"the shake identifies hard contact")
    await put("bone",Vector2(0,3))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("转" in node("CampaignNotice").text or "turn" in node("CampaignNotice").text),"the ball by itself can leave the frame free to turn")
    await shot("gift-turns")
    await click("PackReset")
    await put("bone",Vector2(0,3))
    await put("toy",Vector2(1,1))
    await put("frame",Vector2(4,0),true)
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("滑" in node("CampaignNotice").text or "slides" in node("CampaignNotice").text),"an isolated frame still slides")
    await put("toy",Vector2(2,1))
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await open_current():return
    verify(host.modal.answer.positions.toy==[2,1,false],"rearrangement survives leaving the desk")
    var frame := node("Pack_frame")
    var inscriptions := frame.find_children("*", "Label", true, false).filter(func(label: Label): return label.clip_contents)
    if verify(inscriptions.size()==1, "the frame has one fitted caption"):
        var caption := inscriptions[0] as Label
        verify_print(caption.get_parent(), caption)
    await shot("gift-protected")
    await click("CampaignFinish")
    await settle(.25)
    verify(j.token()=="dog_gift:3","a supported frame advances to the sealing sequence")
    verify_carton()
    await shot("gift-lid")
    await do_sealing_action()
    await do_sealing_action()
    await do_sealing_action()
    verify(j.token()=="dog_gift:4", "closing, banding and tagging prepares the original gift for delivery")
    var english: bool = host.preferences.values.language=="en"
    var notes: Array = host.campaign._observed_facts("dog_gift",english)
    verify(notes.any(func(line:String):return "ball braces the frame" in line or "胶球抵着相框" in line),"the journal records the chosen photo and packing")

func run() -> void:
    if not OS.get_user_data_dir().contains("gift"):
        quit(2)
        return
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1024,768) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    verify(host.campaign.journey.new_journey(),"isolated packing save opens")
    await application()
    await gift()
    print("GIFT_STABILITY checks=",checks," failures=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)

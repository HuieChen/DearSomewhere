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
    await put("cv",Vector2(0,0))
    verify(not host.modal.answer.positions.has("cv"),"the lining rejects a placement that used to fit")
    verify("内衬" in node("PackingHint").text or "lining" in node("PackingHint").text,"the failed fit identifies the cardboard")
    await put("cv",Vector2(1,0))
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
    var move := InputEventMouseMotion.new()
    move.position = root.get_final_transform() * Vector2(534, 698)
    move.global_position = move.position
    Input.parse_input_event(move)
    await settle(.1)
    verify_application_print()
    await shot("application-packed")
    await click("CampaignFinish")
    verify(j.token()=="portfolio:2","the application advances to sealing")
    await key(KEY_ESCAPE)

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
    verify(j.token()=="dog_gift:3","a supported frame advances to the sealing sequence")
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

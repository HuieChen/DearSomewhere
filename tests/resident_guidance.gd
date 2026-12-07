extends SceneTree
## Check what players actually read before work begins and what remains during play.
const Host = preload("res://scripts/rebuild/final_playable.gd")
var host: Control
var output := ""
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
        quit(1)
        return
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="): output = arg.trim_prefix("--qa-out=")
    run.call_deferred()

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures.append(detail)
        push_error(detail)

func conversation() -> Control:
    return host.modal if is_instance_valid(host.modal) and host.modal.name == "CampaignConversation" else null

func take_dialogue_cue() -> void:
    if not is_instance_valid(host.modal): return
    var bubble := host.modal.get_node_or_null("TalkPrompt") as BaseButton
    if bubble: bubble.pressed.emit()

func capture(filename: String) -> void:
    if output.is_empty() or DisplayServer.get_name() == "headless": return
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(output.path_join(filename + ".png")) == OK, filename)

func hear_until_end(cue: String, filename: String) -> bool:
    var found := false
    for turn in 48:
        var dialogue := conversation()
        if dialogue == null: return found
        await create_timer(.28).timeout
        var spoken := dialogue.get_node("SpokenLine") as RichTextLabel
        check(spoken.get_content_height() <= spoken.size.y + 1, "spoken page fits " + filename)
        if cue.to_lower() in spoken.get_parsed_text().to_lower() and not found:
            check(not (dialogue.get_node("Speaker") as Label).text.is_empty(), "visible speaker " + filename)
            await capture(filename)
            found = true
        var advance := InputEventKey.new()
        advance.keycode = KEY_SPACE
        advance.pressed = true
        Input.parse_input_event(advance)
        await process_frame
        advance = advance.duplicate()
        advance.pressed = false
        Input.parse_input_event(advance)
        await process_frame
    check(false, "conversation did not finish " + filename)
    return found

func run() -> void:
    var sample := "When someone asks about it, have them describe it. Once you know you’re talking about the same card, it’s theirs."
    var pages: Array = preload("res://scripts/rebuild/supplied_dialogue.gd").paginate([{"text":sample}])
    check(pages.size()==2 and pages[0].text.strip_edges().ends_with("describe it."), "end a spoken page at the sentence break")
    var restored := ""
    for page: Dictionary in pages: restored += str(page.text)
    check(restored==sample, "pagination preserves every character")
    root.unfocusable = true
    root.size = Vector2i(1280,720)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.core.new_game()
    host.preferences.values.text_speed = "instant"
    if not output.is_empty(): DirAccess.make_dir_recursive_absolute(output)
    var journey = host.campaign.journey
    for lang in ["zh","en"]:
        host.preferences.set_value("language",lang)
        host.core.state.location = "post_office"
        journey.path = "user://qa/guidance-" + lang + "/campaign.json"
        check(journey.new_journey(), "isolated progress " + lang)
        var cues := ["放大镜","那格就空着","迎着光","还想不想寄","这卡是送谁的"] if lang == "zh" else ["magnifying glass","missing","towards the light","still want to send it","who it was for"]
        for day in range(1,6):
            host._close()
            journey.state.day = day
            host._post_office_room(0)
            if day == 1:
                host._open_mossner_guide()
            else:
                host.campaign.open_desk()
                take_dialogue_cue()
            check(conversation() != null, lang + " morning briefing " + str(day))
            check(await hear_until_end(cues[day-1],lang+"-day-"+str(day)), lang+" spoken method "+str(day))
        # Follow the shared letter from reader to reader, up to the real posting step.
        host._close()
        journey.state.day = 4
        journey.state.selected = "solmere"
        journey.state.events.solmere.collected = true
        journey.state.events.solmere.step = 1
        journey.state.evidence.merge(journey.event("solmere").steps[0].get("gives",{}))
        var readers := ["唱片店","书店","餐车","Arthur","公开栏"] if lang == "zh" else ["record shop","bookshop","food truck","Arthur","noticeboard"]
        for offset in readers.size():
            var step: Dictionary = journey.current_step()
            host.core.state.location = step.place
            if step.place in host.SHOP_INTERIORS:
                host._shop_room(step.place)
            else:
                host._world(step.place)
                host.walker.foot.x = host.campaign._anchor(step.place)
            check(host.campaign.at(step.place),"fixture reaches "+str(step.place))
            host.campaign._talk(step)
            take_dialogue_cue()
            check(await hear_until_end(readers[offset],lang+"-reader-"+str(offset)),lang+" resident passes on the letter")
            check(journey.token()=="solmere:"+str(offset+2),lang+" the spoken handoff advances one reader")
            host._close()
        check(journey.current_step().place=="post_office" and journey.current_step().kind=="sequence",lang+" letter returns to the public board")
        journey.state.day = 5
        journey.state.minute = 660
        host.core.state.location = "chess_stall"
        host._world("chess_stall")
        host.campaign.open_chess()
        check(host.modal.name=="ResidentInvitation" and host.modal._choices.is_empty() and root.find_child("Chess_4_4",true,false)==null, "Arthur asks about the empty side before offering a game")
        host._close()
        check(not journey.state.flags.get("arthur_explained_chess",false), "leaving mid-turn preserves introduction")
        host.campaign.open_chess()
        host.modal.advanced.emit()
        host.modal.chosen.emit("accept")
        check(await hear_until_end("黑子" if lang=="zh" else "black",lang+"-arthur"), "Arthur speaks the rules")
        check(journey.state.flags.get("arthur_explained_chess",false), "intro recorded on completion")
        host._close()
        host.campaign.open_chess()
        var tile: Node = host.modal.find_child("Chess_4_4",true,false)
        check(tile != null and conversation()==null, "return goes straight to the board")
        if tile != null:
            check(host.modal.caption.text == ("轮到你 · 黑子" if lang=="zh" else "Your turn · Black"), "short board status")
            await capture(lang+"-board")
        check(root.find_child("TutorialCard",true,false)==null, "scene has no floating tutorial")
        host._close()
    print("RESIDENT_GUIDANCE checks=%d failures=%d" % [checks,failures.size()])
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if failures.is_empty() else 1)

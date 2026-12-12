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
    if not bubble: return
    # Let the newly mounted prompt receive its deferred focus before activation.
    await process_frame
    check(bubble.has_focus(), "the dialogue cue receives keyboard focus")
    for pressed in [true, false]:
        var event := InputEventKey.new()
        event.keycode = KEY_ENTER
        event.pressed = pressed
        Input.parse_input_event(event)
        await process_frame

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
        var cues := ["外婆托我","回执","迎着光","还想不想寄","掀开听听"] if lang == "zh" else ["grandma","receipt","towards the light","still want it sent","have a listen"]
        for day in range(1,6):
            host._close()
            journey.state.day = day
            host._post_office_room(0)
            if day == 1:
                host._open_mossner_guide()
            else:
                host.campaign.open_desk()
                await take_dialogue_cue()
            check(conversation() != null, lang + " morning briefing " + str(day))
            check(await hear_until_end(cues[day-1],lang+"-day-"+str(day)), lang+" spoken method "+str(day))
        # Follow the shared letter from reader to reader, up to the real posting step.
        host._close()
        journey.state.day = 4
        for prerequisite in journey.event("solmere").get("after",[]):journey.state.events[prerequisite].done=true
        journey.state.minute=journey.event("solmere").minute
        journey.state.selected = "solmere"
        journey.state.events.solmere.collected = true
        journey.state.events.solmere.step = 1
        journey.state.evidence.merge(journey.event("solmere").steps[0].get("gives",{}))
        var readers := ["唱片店","书店","餐车","Arthur","公开栏"] if lang == "zh" else ["record shop","bookshop","get to the truck","Arthur","noticeboard"]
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
            await take_dialogue_cue()
            check(await hear_until_end(readers[offset],lang+"-reader-"+str(offset)),lang+" resident passes on the letter")
            check(journey.token()=="solmere:"+str(offset+2),lang+" the spoken handoff advances one reader")
            host._close()
        check(journey.current_step().place=="post_office" and journey.current_step().kind=="sequence",lang+" letter returns to the public board")
        journey.state.day = 5
        journey.state.minute = 660
        host.core.state.location = "chess_stall"
        host._world("chess_stall")
        var visitor=host._street_road.world.get_node("ChessVisitor")
        visitor.invite()
        check(host.modal.name=="ChessInvitation" and host.modal.has_node("SpokenLine"),"guest invitation precedes game")
        check(not host.modal.get_node("SpokenLine").text.is_empty(),"authored invitation in "+lang)
        await capture(lang+"-invitation")
        host._close()
        check(journey.state.get("chess_corner",{}).is_empty(),"leaving the invitation makes no move")
        visitor.invite()
        check(host.modal.name=="ChessInvitation","return starts with the resident")
        check(root.find_child("TutorialCard",true,false)==null, "scene has no floating tutorial")
        host._close()
    print("RESIDENT_GUIDANCE checks=%d failures=%d" % [checks,failures.size()])
    await process_frame
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if failures.is_empty() else 1)

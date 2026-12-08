extends SceneTree

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
        quit(1)
        return
    run.call_deferred()

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures.append(detail)
        push_error(detail)

func run() -> void:
    Engine.max_fps = 60
    root.content_scale_size = Vector2i(1600, 900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var host = load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600, 900)
    host.core.new_game()
    host.preferences.values.text_speed = "instant"
    host.core.state.location = "residential"
    host._world("residential")
    await process_frame
    var resident: Node = host._street_road.world.get_node("Resident_resident")
    for language in ["zh", "en"]:
        host.preferences.set_value("language", language)
        resident.emit_signal("talk_requested")
        await create_timer(.65).timeout
        check(host.modal.get_node("Speaker").text == "Arthur", "residential resident named Arthur in " + language)
        var line: String = host.modal.get_node("SpokenLine").get_parsed_text()
        check(line.begins_with("棋摊还要开") if language == "zh" else line.begins_with("I still have to open the chess stall"), "street greeting in " + language)
        check(host.modal._right_art == "cast/resident_portrait.png", "existing old man portrait")
        host._close()
    check(host.campaign.journey.new_journey(), "isolated campaign started")
    var scenes := [["food_application", 2], ["war_letter", 2], ["solmere", 5], ["radio", 0], ["radio", 3]]
    for scene: Array in scenes:
        var event_id: String = scene[0]
        var step_index: int = scene[1]
        var journey = host.campaign.journey
        var event: Dictionary = journey.event(event_id)
        for id: String in journey.state.events:
            journey.state.events[id].done = true
        journey.state.day = event.day
        journey.state.selected = event_id
        journey.state.events[event_id] = {"step":step_index, "done":false, "work":{}, "choices":{}}
        if event_id=="food_application":journey.state.events[event_id].work["2"]={"stash_recovered":true}
        var step: Dictionary = journey.current_step()
        host.core.state.location = "chess_stall"
        host._world("chess_stall")
        await process_frame
        check(is_instance_valid(host.campaign.supplied_actor) and host.campaign.supplied_actor.texture != null, "Arthur staged at chess table for " + event_id)
        for language in ["zh", "en"]:
            host.preferences.set_value("language", language)
            check(host.campaign.at("chess_stall"), "scene opens at its actual location")
            host.campaign.open_current()
            await create_timer(.65).timeout
            if is_instance_valid(host.modal) and host.modal.name == "ShowCarriedLetter":
                host.modal.get_node("PresentEnvelope").pressed.emit()
                host.modal.get_node("OfferToResident").pressed.emit()
                await create_timer(.65).timeout
            if is_instance_valid(host.modal) and host.modal.name == "ResidentDialogueCue":
                host.modal.get_node("TalkPrompt").pressed.emit()
                await create_timer(.65).timeout
            var dialogue = host.modal
            var line: String = dialogue.get_node("SpokenLine").get_parsed_text()
            check(line.begins_with(str(step.turns[0][language]).left(12)), "authored opening in " + event_id + "/" + language)
            check(dialogue._right_art == "cast/resident_portrait.png", "Arthur portrait in " + event_id)
            if event_id == "war_letter":
                check(not dialogue._entering, "dialogue is ready for input")
                dialogue._advance()
                await create_timer(.25).timeout
                check(dialogue.get_node("Speaker").text == "Arthur", "Anne hands over the letter, Arthur replies")
                check(dialogue.get_node("SpokenLine").get_parsed_text() == str(step.turns[1][language]), "Arthur's authored reply")
            host._close()
            check(journey.token() == event_id + ":" + str(step_index), "interrupted scene keeps progress")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("ARTHUR_DIALOGUE checks=%d failures=%d" % [checks, failures.size()])
    quit(0 if failures.is_empty() else 1)

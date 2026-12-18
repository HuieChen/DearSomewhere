
extends "res://tests/five_day_playthrough.gd"
## Exercise the actual installed table and its controls in both languages for all five mail batches.
const Counter := preload("res://scripts/campaign/daily_mail_desk.gd")

func run() -> void:
    DirAccess.make_dir_recursive_absolute(evidence)
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    for language: String in ["zh","en"]:
        root.size = Vector2i(1280,720) if language == "zh" else Vector2i(1920,1080)
        host = Host.new()
        host.allow_display_changes = false
        root.add_child(host)
        host.size = Vector2(1600,900)
        var journey = host.campaign.journey
        var save_root := "user://qa/sorting-counter/"+language+"/"
        host.core.save_path = save_root+"legacy.json"
        journey.path = save_root+"story.json"
        host.preferences.path = save_root+"prefs.json"
        host.preferences.values.language = language
        host.preferences.values.text_speed = "instant"
        host.core.new_game()
        verify(journey.new_journey(), "create an isolated journey")
        journey.state.intro_seen = true
        host._post_office_room(0)
        await settle(.35)
        verify(node("DailyMailDesk") == null and node("DeskLetter_grandmother") != null and not journey.state.events.grandmother.get("collected",false), "morning mail rests unclaimed on the counter before the briefing")
        await click("TalkToOpeningMossner")
        for line in 30:
            if node("ReadDialogue") == null:
                break
            await click(host.modal.advance_name)
        await settle(.90)
        if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","Mossner sets the first batch on the sorting counter"):
            quit(1)
            return
        await key(KEY_ESCAPE)
        for day in range(1,6):
            journey.state.day = day
            journey.state.briefings = {str(day):true}
            host.campaign.mount()
            await settle(.15)
            var id: String = Counter.BATCHES[day-1][0]
            var fixture := language+"-day-"+str(day)
            var unopened := node("DeskLetter_"+id)
            if not verify(is_instance_valid(unopened), fixture+" today's first envelope appears in the room"):
                quit(1)
                return
            var save_before := FileAccess.get_file_as_bytes(journey.path)
            await click_at(unopened.get_global_transform()*(unopened.size*.5))
            await settle(.45)
            if not verify(is_instance_valid(host.modal) and host.modal.name == "DailyMailDesk",fixture+" clicking actual mail approaches the workbench"):
                quit(1)
                return
            verify(not journey.state.events[id].get("collected",false),fixture+" approaching never collects or advances mail")
            var background := node("PostalCounter") as TextureRect
            verify(background != null and background.texture == Counter.COUNTER and background.scale==Vector2.ONE,fixture+" close artwork uses its full frame without stretch")
            var dock := node("LoupeDock")
            var rectangles: Array[Rect2] = []
            for mail_id: String in Counter.BATCHES[day-1]:
                var letter := host.modal.get_node("DeskLetter_"+mail_id) as Button
                var bounds := transformed_bounds(letter)
                verify(letter.size.x*letter.size.y>=75000 and minf(letter.size.x,letter.size.y)>=210,fixture+" "+mail_id+" is a full-size counter piece")
                if mail_id=="music_home":
                    var cover:=letter.get_node("LetterFace/Authored_music_folded").get_child(0) as TextureRect
                    verify(cover.size==letter.size and absf(cover.texture.get_size().aspect()-letter.size.aspect())<.005,fixture+" closed card art fills its hit area")
                    verify(letter.size.y>350 and letter.size.x>245,fixture+" card matches the held leaf")
                verify(Counter.MAIL_SURFACE.grow(10).encloses(bounds),fixture+" "+mail_id+" rests within the usable wood")
                verify(not bounds.intersects(dock.get_global_rect()),fixture+" "+mail_id+" stays clear of the loupe")
                for prior in rectangles:
                    verify(not prior.intersects(bounds),fixture+" all letters remain separately reachable")
                rectangles.append(bounds)
            var first := host.modal.get_node("DeskLetter_"+id) as Button
            var rest := first.get_global_transform()
            var motion := InputEventMouseMotion.new()
            motion.position = root.get_final_transform() * Vector2(800,230)
            motion.global_position = motion.position
            Input.parse_input_event(motion)
            await settle(.25)
            motion = InputEventMouseMotion.new()
            motion.position = root.get_final_transform() * (rest * (first.size*.5))
            motion.global_position = motion.position
            Input.parse_input_event(motion)
            await settle(.24)
            verify(first.get_global_transform()==rest and first.get_node("LetterFace").position.y<0.0,fixture+" hover lifts the artwork while the hit area stays fixed")
            await shot(fixture)
            # Start a pickup, then back out before the lifted letter reaches the hand.
            for pressed:bool in [true,false]:
                var mouse:=InputEventMouseButton.new()
                mouse.position=motion.position
                mouse.global_position=mouse.position
                mouse.button_index=MOUSE_BUTTON_LEFT
                mouse.pressed=pressed
                Input.parse_input_event(mouse)
                await process_frame
            verify(is_instance_valid(host.modal) and host.modal.lifting,fixture+" the letter is in flight")
            await key(KEY_ESCAPE)
            verify(not is_instance_valid(host.modal) and save_before==FileAccess.get_file_as_bytes(journey.path), fixture+" leaving restores the room and leaves mail untouched")
            var pile:=host.stage.get_node("CounterMailPile") as Control
            var glass:int=pile.get_node("CounterMagnifier").get_instance_id()
            host.campaign.mount()
            verify(host.stage.get_node("CounterMailPile/CounterMagnifier").get_instance_id()==glass,fixture+" cancel keeps the room pile intact")
            # Recreate a save rollback without touching the actual file.
            journey.state.events[id].collected=true
            host.campaign.mount()
            verify(not host.stage.has_node("CounterMailPile/DeskLetter_"+id),fixture+" collected paper has no stale target")
            journey.state.events[id].collected=false
            host.campaign.mount()
            verify(host.stage.has_node("CounterMailPile/DeskLetter_"+id),fixture+" restoring an earlier step brings the paper back")
            var restored:=host.stage.get_node("CounterMailPile/DeskLetter_"+id) as Control
            await click_at(restored.get_global_transform()*(restored.size*.5))
            await settle(.45)
            verify(node("DailyMailDesk")!=null and node("DailyMailDesk").has_node("DeskLetter_"+id),fixture+" the restored paper still opens the counter")
            await key(KEY_ESCAPE)
        host.queue_free()
        await process_frame
    print("SORTING_COUNTER checks=%d failures=%d"%[checks,errors.size()])
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    quit(0 if errors.is_empty() else 1)

func transformed_bounds(node: Control) -> Rect2:
    var pose := node.get_global_transform()
    var bounds := Rect2(pose * Vector2.ZERO,Vector2.ZERO)
    for corner: Vector2 in [Vector2(node.size.x,0),node.size,Vector2(0,node.size.y)]:
        bounds = bounds.expand(pose * corner)
    return bounds


extends "res://tests/food_truck_cooking_input.gd"

func run() -> void:
    var lang := "en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.size = Vector2i(1280, 720)
    if "--small" in OS.get_cmdline_user_args():
        root.mode = Window.MODE_WINDOWED
        root.size = Vector2i(960, 540)
    root.content_scale_size = Vector2i(1600, 900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable = true
    if current_scene == null:
        change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
        await scene_changed
    host = current_scene
    host.allow_display_changes = false
    # The full-rect host already follows the logical viewport set above.
    await process_frame
    host.core.new_game()
    host.campaign.journey.new_journey()
    host.campaign.journey.state.intro_seen = true
    host.campaign.journey.state.minute = 780
    host.core.state.minute = 780
    host.preferences.values.language = lang
    host.preferences.values.text_speed = "instant"
    host.core.state.location = "food_truck"
    host._world("food_truck")
    await create_timer(.4).timeout
    await host._open_food_truck_kitchen(true)
    await create_timer(.6).timeout
    var view = host.modal
    if not is_instance_valid(view) or not "kitchen" in view:
        check(false, "the serving window is available")
        quit(1)
        return
    var game = view.kitchen
    var room = game.truck_room
    await press_control(view, room.open_service)
    var note: Control = room.window_note
    var center: Vector2 = note.get_global_transform_with_canvas() * (note.size * .5)
    var away: Vector2 = note.get_global_transform_with_canvas() * Vector2(-35, note.size.y * .5)
    var guest: Dictionary = game.session.current_customer
    var arrived := str(game.toast_label.text)
    # A short greeting replaces the named greeting in the projected kitchen.
    # Match the full localized line so the other language cannot pass.
    var short_arrival := "Someone’s here." if lang == "en" else "来客了。"
    var named_arrival: String = game._word(str(guest.name) + " 来了，聊聊再决定今晚的主厨推荐。")
    print("TRUCK_ARRIVAL ", lang, " ", arrived)
    check(arrived == short_arrival or arrived == named_arrival, "the arrival notice uses the current language")
    var font: Font = note.heading.get_theme_font("font")
    var width := font.get_string_size(note.heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, note.heading.get_theme_font_size("font_size")).x
    check(width <= note.size.x, "the complete heading fits on the painted paper")
    check(not note.body.text.contains(str(guest.quote)), "the paper cannot tell Anne the request before she asks")
    var initial_pages := ceili(float(note.body.get_line_count()) / note.page_lines)
    check(initial_pages <= 1 and note.footer.text == ("Ask about tastes" if lang == "en" else "问问客人的口味"), "one click reaches the question in either language")
    for page in range(1, initial_pages):
        await press_control(view, note)
    check(not guest.is_empty() and not guest.get("preferences_known", false), "service starts with a guest who has not been asked")
    await pointer(view, center, "move")
    await pointer(view, center, "down")
    check(not game.modal.visible, "pressing the note waits for a committed click")
    await pointer(view, away, "move")
    await pointer(view, away, "up")
    check(not game.modal.visible and not guest.get("preferences_known", false), "dragging off the paper cancels the question")
    if game.modal.visible:
        await send_key(KEY_ESCAPE)
    await press_control(view, note)
    check(game._modal_kind == "guest_talk" and guest.get("preferences_known", false), "asking on the actual note opens the guest's reply")
    await send_key(KEY_ESCAPE)
    check(not game.modal.visible and room.station == "room" and game.world.controls_enabled, "Escape returns to the same kitchen")
    check(game.toast_time == 0.0 and not game.toast_label.visible, "answering retires the invitation to ask, even on a quick return")
    check(note.body.text.begins_with(str(guest.quote)), "the next glance at the note shows the guest’s own words first")
    check(note.heading.text == game._word(str(guest.name)), "the resident’s name stays on their own ticket")
    check(note.has_focus(), "keyboard focus returns to the order note")
    check(note.get_tooltip().is_empty() and not note.accessibility_description.is_empty(), "the instructions remain available without covering the painted order")
    check(note.body.get_line_count() > note.page_lines, "the guest's tastes fill multiple lines of the order")
    var ink_height: int = note.body.get_line_height() * note.page_lines + note.body.get_theme_constant("line_spacing") * (note.page_lines - 1)
    check(note.body.position.y + ink_height <= note.footer.position.y - 8, "the last line of tastes leaves clear paper above the footer")
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("window-note.png"))
    var turns := [0]
    note.page_turned.connect(func(): turns[0] += 1)
    var before_sound: int = game.world.audio._last_effect.get("paper", -1)
    await press_control(view, note)
    var second: int = note.body.lines_skipped
    check(second > 0 and not game.modal.visible, "clicking the first page turns to the next lines")
    check(turns[0] == 1 and game.world.audio._last_effect.get("paper", -1) > before_sound, "one actual page turn reaches the shared kitchen paper sound")
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("window-detail.png"))
    var top: Vector2 = note.get_global_transform_with_canvas() * Vector2(11, 16)
    await pointer(view, top, "move")
    await pointer(view, top, "down")
    await pointer(view, center, "move")
    await pointer(view, center, "up")
    check(turns[0] == 1 and note.body.lines_skipped == second, "a press on the name released over the page cancels")
    await pointer(view, center, "down")
    note.get_window().focus_exited.emit()
    note.get_window().focus_entered.emit()
    await pointer(view, center, "up")
    check(turns[0] == 1 and note.body.lines_skipped == second, "window focus loss cancels an unfinished turn")
    await press_control(view, note, Vector2(.45,.075))
    check(turns[0] == 2 and note.body.lines_skipped == 0 and not game.modal.visible, "click the guest name to return to the order immediately")
    await send_key(KEY_LEFT)
    check(turns[0] == 2, "no audio cue when the page did not move")
    await send_key(KEY_RIGHT)
    await send_key(KEY_HOME)
    check(turns[0] == 4 and note.body.lines_skipped == 0, "home goes directly to the order")
    await send_key(KEY_RIGHT)
    await send_key(KEY_LEFT)
    check(note.body.lines_skipped == 0 and not game.modal.visible, "go back to reread without asking the guest again")
    await send_key(KEY_LEFT)
    check(note.body.lines_skipped == 0 and not game.modal.visible, "turning back at the beginning stays on the first page")
    await send_key(KEY_RIGHT)
    check(note.body.lines_skipped == second and not game.modal.visible, "go forward with the keyboard")
    var wheel := InputEventMouseButton.new()
    wheel.button_index = MOUSE_BUTTON_WHEEL_UP
    wheel.pressed = true
    wheel.position = root.get_final_transform() * view.container.get_global_transform_with_canvas() * view.viewport.get_final_transform() * center
    wheel.global_position = wheel.position
    Input.parse_input_event(wheel)
    await process_frame
    var wheel_up := wheel.duplicate() as InputEventMouseButton
    wheel_up.pressed = false
    Input.parse_input_event(wheel_up)
    await process_frame
    check(note.body.lines_skipped == 0 and not game.modal.visible, "scroll back over the paper without starting another reply")
    var pages := ceili(float(note.body.get_line_count()) / note.page_lines)
    for page in pages:
        await send_key(KEY_RIGHT)
    check(note.body.lines_skipped == (pages - 1) * note.page_lines and not game.modal.visible, "turning forward at the end keeps the last page open")
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("window-care.png"))
    await press_control(view, note)
    check(not game.modal.visible and note.body.lines_skipped==0,"after hearing the guest once the last page returns to the front")
    await press_control(view, game._stove_knob, Vector2(.36,.26))
    check(game.session.heating and game.session.heat_level == "low", "the stove responds after reading")
    await press_control(view, game._stove_knob, Vector2(.20,.42))
    var receipt := {"checks":checks, "failures":failures}
    FileAccess.open(out.path_join("note.json"), FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
    print("WINDOW_NOTE checks=%d failures=%d" % [checks,failures.size()])
    if failures.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func send_key(code: Key) -> void:
    for down: bool in [true, false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.physical_keycode = code
        event.pressed = down
        Input.parse_input_event(event)
        await process_frame
    await create_timer(.2).timeout

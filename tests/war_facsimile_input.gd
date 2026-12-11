extends "res://tests/five_day_playthrough.gd"

const Paper = preload("res://scripts/campaign/campaign_paper.gd")


func mount_letter(step: Dictionary) -> void:
    var paper := Paper.new()
    host.modal = paper
    host.add_child(paper)
    paper.size = Vector2(1600, 900)
    paper.configure(host.campaign, step)


func visible_scrollbars(sheet: ScrollContainer) -> int:
    var count := 0
    for child in sheet.get_parent().get_children():
        if child is ScrollContainer and child.get_v_scroll_bar().is_visible_in_tree():
            count += 1
    return count


func wheel_over(sheet: ScrollContainer, relative_y: float) -> void:
    var bounds := sheet.get_global_rect()
    var point := root.get_final_transform() * (bounds.position + bounds.size * Vector2(.5, relative_y))
    var event := InputEventMouseButton.new()
    event.position = point
    event.global_position = point
    event.button_index = MOUSE_BUTTON_WHEEL_DOWN
    event.pressed = true
    Input.parse_input_event(event)
    await process_frame
    event = event.duplicate()
    event.pressed = false
    Input.parse_input_event(event)
    await settle()


func run() -> void:
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600, 900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600, 900)
    host.preferences.values.language = "en"
    var journey = host.campaign.journey
    journey.path = "user://qa/war-reader/campaign.json"
    host.core.save_path = "user://qa/war-reader/legacy.json"
    host.core.new_game()
    journey.new_journey()
    var letter: Dictionary = journey.event("war_letter")
    for requirement: String in letter.get("after", []):
        journey.state.events[requirement].done = true
        journey.state.events[requirement].step = journey.event(requirement).steps.size()
    journey.state.day = letter.day
    journey.state.intro_seen = true
    journey.state.selected = "war_letter"
    journey.state.events.war_letter.collected = true
    journey.state.events.war_letter.step = 1
    host._post_office_room(0)
    var step: Dictionary = letter.steps[1]
    for width: int in [960, 1280, 1600]:
        root.size = Vector2i(width, width * 9 / 16)
        journey.state.events.war_letter.work["1"] = {"answer": {"extracted": true}}
        mount_letter(step)
        await settle(.35)
        var first := node("WarFacsimileScroll") as ScrollContainer
        if not verify(first != null, "the first original opens directly at %d" % width):
            quit(1)
            return
        verify(visible_scrollbars(first) == 1, "exactly one scroll bar on opening at %d" % width)
        var scan := first.get_child(0) as TextureRect
        var bounds := scan.get_global_rect()
        var print_width := minf(bounds.size.x, bounds.size.y * float(scan.texture.get_width()) / scan.texture.get_height())
        var rail_gap := first.get_v_scroll_bar().get_global_rect().position.x - (bounds.get_center().x + print_width * .5)
        verify(rail_gap >= 0.0 and rail_gap <= 20.0, "the scroll bar sits next to the actual inked sheet at %d" % width)
        verify(host.modal.finish_button.disabled, "the letter starts unread at %d" % width)
        await wheel_over(first, .50)
        verify(first.scroll_vertical > 0, "the middle of the print scrolls at %d" % width)
        await wheel_over(first, .32)
        if not verify(host.modal.page == 0 and is_instance_valid(first), "the upper part scrolls without turning the page at %d" % width):
            quit(1)
            return
        var position := first.scroll_vertical
        for i in range(1, 7):
            if not await click("PageNext"):
                quit(1)
                return
            var current := node("WarFacsimileScroll") as ScrollContainer
            if host.modal.page != i:
                print("WAR_PAGE_INPUT wanted=", i, " actual=", host.modal.page,
                    " save=", journey.last_error, " focus=", root.gui_get_focus_owner(),
                    " hover=", root.gui_get_hovered_control())
            verify(current != null and visible_scrollbars(current) == 1, "only page %d has a scroll bar at %d" % [i+1, width])
            verify(host.modal.page == i and host.modal.finish_button.disabled == (i < 6),
                "page %d updates the reading progress at %d" % [i+1, width])
        await shot("war-last-%d" % width)
        for i in 6:
            if not await click("PagePrevious"):
                quit(1)
                return
        verify(node("WarFacsimileScroll") == first and first.scroll_vertical == position,
            "returning to page one restores the scroll position at %d" % width)
        verify(not host.modal.finish_button.disabled, "going back preserves completion at %d" % width)
        await key(KEY_PAGEDOWN)
        verify(host.modal.page == 1, "Page Down advances to the next original at %d" % width)
        await key(KEY_PAGEUP)
        if host.modal.page != 0 or not is_instance_valid(first) or first.scroll_vertical != position:
            print("WAR_KEY_RETURN page=", host.modal.page, " original=", is_instance_valid(first),
                " expected_offset=", position, " actual_offset=", (node("WarFacsimileScroll") as ScrollContainer).scroll_vertical)
        verify(is_instance_valid(first) and node("WarFacsimileScroll") == first and first.scroll_vertical == position,
            "Page Up restores the same original and scroll position at %d" % width)
        await key(KEY_ESCAPE)
        await settle(.3)
        verify(not is_instance_valid(host.modal), "Escape returns to the counter at %d" % width)
    print("WAR_FACSIMILE checks=", checks, " failures=", errors.size())
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

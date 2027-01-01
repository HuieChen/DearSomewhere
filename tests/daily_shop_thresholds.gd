extends "res://tests/five_day_playthrough.gd"
## Check the normal door input and return route for each day, including closures.

const VISITS := {
    "bookstore": [1, 3, 4, 5],
    "record_store": [1, 2, 3, 4, 5],
    "tarot_shop": [2, 3, 4, 5],
}

func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600, 900)
    root.size = Vector2i(960, 540) if english else Vector2i(1600, 900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600, 900)
    host.preferences.path = evidence + "settings.json"
    host.preferences.values.language = "en" if english else "zh"
    host.core.save_path = evidence + "world.json"
    host.core.new_game()
    var journey = host.campaign.journey
    journey.path = evidence + "campaign.json"
    journey.new_journey()
    journey.state.intro_seen = true
    for day in range(1, 6):
        journey.state.day = day
        await check_card_stall(day)
        for place: String in VISITS:
            await visit(day, place, 750, day in VISITS[place])
            # Anne's fourth-day appointment with Maya remains available after hours.
            var maya_appointment := day == 4 and place == "bookstore"
            if maya_appointment:
                verify(journey.current_step().get("place") == "bookstore", "day four has a story appointment at the bookshop")
            await visit(day, place, 1230, maya_appointment)
    print("DAILY_SHOP_THRESHOLDS checks=%d failures=%d" % [checks, errors.size()])
    if errors.is_empty():
        host._close_window_after_save.call_deferred()
    else:
        quit(1)

func check_card_stall(day: int) -> void:
    host.core.state.location = "community_center"
    host.campaign.journey.state.minute = 719
    host.campaign.sync_time()
    host._world("community_center")
    await wait_ready()
    for minute: int in [719, 720, 989, 990]:
        host.campaign.journey.state.minute = minute
        host.campaign.sync_time()
        host.campaign.refresh_street_residents()
        var expected := day == 3 and minute >= 720 and minute < 990
        for id: String in ["WednesdayCardReader", "TalkAtCardTable"]:
            var item := node(id)
            verify((item != null and item.is_visible_in_tree()) == expected,
                "day %d at %d: %s follows the stall hours" % [day, minute, id])

func visit(day: int, place: String, minute: int, open: bool) -> void:
    var journey = host.campaign.journey
    var district: String = host.campaign._district(place)
    journey.state.minute = minute
    host.core.state.minute = minute
    host.core.state.location = district
    host._world(place)
    await wait_ready()
    var label := "day %d %s at %d" % [day, place, minute]
    var hint:Control = node("EntryHint_"+place)
    if verify(is_instance_valid(hint) and hint.is_visible_in_tree(), "street paper is visible: "+label):
        var entry := ("E  Enter" if host.preferences.values.language=="en" else "E  进入")
        var closed := ("Closed" if host.preferences.values.language=="en" else "已关门")
        for actor in host._street_road.world.get_children():
            if actor.name.begins_with("Resident_") and actor.is_visible_in_tree():
                verify(not hint.get_rect().intersects(actor.portrait.get_rect()),"door hint clears "+str(actor.name)+" "+label)
        verify(hint.caption==(entry if open else closed),"street caption matches hours: "+label)
    if minute==750 and day<=2:await shot("door-%d-%s" % [day,place])
    if day==1 and open:
        await click("EntryHint_"+place)
    elif day==4 and minute==750:
        await click("Enter_"+place)
    else:
        await key(KEY_E)
    var limit:=Time.get_ticks_msec()+4500
    while open and host.view=="world" and not host.busy and Time.get_ticks_msec()<limit:await process_frame
    await wait_ready()
    if not verify(host.view == (place if open else "world"), "front door follows today's hours: " + label):
        await shot("missed-%d-%s-%d" % [day, place, minute])
        host._close()
        return
    if not open:
        verify(node("LeaveShop") == null, "closed door cannot mount the interior: " + label)
        return
    if place == "tarot_shop" and day == 3:
        verify(node("CardTableNote") != null and node("ShopResident") == null,
            "Wednesday has the card reader's note and the room stays empty")
    var leave := node("LeaveShop") as Button
    if not verify(leave != null and leave.is_visible_in_tree(), "reachable exit on the painting: " + label):
        return
    var ink_width := leave.get_theme_font("font").get_string_size(leave.text, HORIZONTAL_ALIGNMENT_LEFT,
        -1, leave.get_theme_font_size("font_size")).x
    if leave.icon != null:
        ink_width += leave.icon.get_width() + leave.get_theme_constant("h_separation")
    verify(ink_width + leave.get_theme_stylebox("normal").get_minimum_size().x <= leave.size.x,
        "exit label and direction fit: " + label)
    await shot("day-%d-%s" % [day, place])
    await click("LeaveShop")
    await wait_ready()
    verify(host.view == "world" and host.core.state.location == district,
        "leaving returns to the same street: " + label)

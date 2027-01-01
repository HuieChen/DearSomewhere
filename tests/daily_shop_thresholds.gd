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
    if "--qa-xia-visit" not in OS.get_cmdline_user_args():
        await check_opening_hours()
    await check_deferred_visit(4, 540)
    await check_deferred_visit(4, 1200)
    await check_deferred_visit(5, 668)
    print("DAILY_SHOP_THRESHOLDS checks=%d failures=%d" % [checks, errors.size()])
    if errors.is_empty():
        host._close_window_after_save.call_deferred()
    else:
        quit(1)

func check_opening_hours() -> void:
    var journey = host.campaign.journey
    for day in range(1, 6):
        journey.state.day = day
        await check_card_stall(day)
        if "--qa-stall-only" in OS.get_cmdline_user_args():continue
        for place: String in VISITS:
            await visit(day, place, 750, day in VISITS[place])
            # Anne's fourth-day appointment with Maya remains available after hours.
            var maya_appointment := day == 4 and place == "bookstore"
            if maya_appointment:
                verify(journey.current_step().get("place") == "bookstore", "day four has a story appointment at the bookshop")
            await visit(day, place, 1230, maya_appointment)
    await check_late_round()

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

func check_late_round() -> void:
    # The sorting table only unlocks after Maya's programme. By then the
    # ordinary noon stall is closed. Keep the same street under the map.
    var j = host.campaign.journey
    j.state.day = 3
    j.state.briefings = {"3": true}
    for event: Dictionary in j.catalog.events:
        if int(event.day) <= 3 and not event.get("optional", false):
            j.state.events[event.id].done = true
            j.state.events[event.id].step = event.steps.size()
    j.state.minute = j.progress_minute()
    if not verify(j.state.minute >= 990 and j.select("anonymous") and j.sort_unsigned(3), "sort after the regular stall closes"):return
    host.campaign.sync_time()
    host.core.state.location = "tarot_shop"
    host._world("tarot_shop")
    await wait_ready()
    await key(KEY_E)
    await wait_ready()
    var note := node("CardTableNote")
    if not verify(host.view == "tarot_shop" and note != null, "the late visitor finds the Wednesday note"):return
    for number: int in [1, 3]:
        if not verify(j.sort_unsigned(number), "change envelope in the empty shop"):return
        host.campaign.mount()
        await settle(.2)
        verify(is_instance_valid(note) and node("CardTableNote") == note and note.is_visible_in_tree()
            and node("ShopResident") == null, "changing letters leaves the handwritten note on the same table")
    verify(not j.work("anonymous").get("read_shop_note", false), "passing the note does not mark it read")
    if not await click("LeaveShop"):return
    await wait_ready()
    host.core.state.location = "community_center"
    host._world("community_center")
    await wait_ready()
    var reader := node("WednesdayCardReader")
    if not verify(reader != null and reader.is_visible_in_tree(), "Xia is still putting the cards away"):return
    var feet := reader.get_rect().get_center().x
    var space: float = host.campaign.Arrival.PERSONAL_SPACE
    verify(absf(host.walker.foot.x - feet) >= space - .01, "map arrival leaves room for Xia")
    for number: int in [1, 2, 3]:
        if not verify(j.sort_unsigned(number) and j.load_journey(), "reload envelope %d" % number):return
        host.campaign.mount()
        await settle(.2)
        verify(reader == node("WednesdayCardReader") and reader.is_visible_in_tree()
            and is_equal_approx(reader.get_rect().get_center().x, feet), "one stationary reader on envelope %d" % number)
        verify(node("SuppliedCampaignActor") == null and host.campaign.can_enter_shop("tarot_shop")
            and host.campaign.keeper_location("tarot_shop") == "away", "empty shop and stall agree on envelope %d" % number)
        if number != 2:await shot("stall-envelope-%d" % number)
    if not verify(host.campaign.supplied_actor == reader and node("CommunityConversation") != null, "same reader hosts the delivery"):return
    for trigger: String in ["TalkAtCardTable", "CampaignInteract"]:
        if not await click(trigger):return
        await wait_ready()
        var recipient := node("OfferToResident")
        if not verify(recipient != null and recipient.accessibility_name == host._tr("给夏透明看","Show to Xia Touming"), "right addressee via " + trigger):return
        if trigger == "TalkAtCardTable":await key(KEY_ESCAPE)
        elif not await click("ClosePresentEnvelope"):return
        await wait_ready()
        verify(not is_instance_valid(host.modal) and reader.is_visible_in_tree() and j.unsigned_remaining() == [1, 2, 3], "cancel keeps all three envelopes via " + trigger)
    # Check a deferred third envelope, then return to the same Wednesday
    # checkpoint and sign hers first. Neither path should recreate Xia.
    for day: int in [4, 5]:
        j.state.day = day
        host.campaign.refresh_street_residents()
        verify(not reader.is_visible_in_tree() and j.step_place() == "tarot_shop"
            and host.campaign.keeper_location("tarot_shop") == "inside", "Xia is back in the shop on day %d" % day)
    if not verify(j.load_journey() and j.state.day == 3 and j.token() == "anonymous:3", "resume the unsigned Wednesday handoff"):return
    host.campaign.mount()
    if not verify(j.submit("anonymous:3", {"heard": true}, "community_center") == "" and j.load_journey(), "sign Xia’s letter first and reload"):return
    host.campaign.mount()
    await settle(.2)
    verify(j.unsigned_remaining() == [1, 2] and node("WednesdayCardReader") == reader and reader.is_visible_in_tree()
        and node("CommunityConversation") == null, "Xia stays after signing and the invitation clears")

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

# Before opening, after closing, and while the usual D5 keeper is in the doorway.
func check_deferred_visit(day: int, minute: int) -> void:
    host._close()
    host.core.new_game()
    var c = host.campaign
    var j = c.journey
    j.new_journey()
    j.state.day = day
    j.state.intro_seen = true
    j.state.briefings = {str(day): true}
    for event: Dictionary in j.catalog.events:
        if int(event.day) > day or event.get("optional", false):continue
        if int(event.day) < day or minute == 1200 or (minute == 668 and event.id == "dog_gift"):
            j.state.events[event.id].done = true
            j.state.events[event.id].step = event.steps.size()
    if minute == 668:j.state.events.music_home.step = 1
    j.state.minute = j.progress_minute()
    var tag := "D%d-%d" % [day, minute]
    if not verify(j.state.minute == minute and j.select("anonymous") and j.sort_unsigned(3), "carry Xia's letter "+tag):return
    host.core.state.location = "tarot_shop"
    host._world("tarot_shop")
    await wait_ready()
    await key(KEY_E)
    await wait_ready()
    var xia := node("ShopResident")
    var deck := node("TarotDeck")
    if not verify(host.view == "tarot_shop" and xia != null and deck != null and node("CardTableNote") == null, "admitted for a late letter "+tag):return
    if not await click("ShopConversation"):return
    await wait_ready()
    if not verify(node("OfferToResident") != null, "the letter precedes the reading "+tag):return
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(j.sort_unsigned(1), "switch before the handoff "+tag):return
    c.mount()
    await settle(.25)
    var normally_open := minute == 668
    verify(c.can_enter_shop("tarot_shop") == normally_open, "cancelling does not extend street hours "+tag)
    if not verify(is_instance_valid(xia) and node("ShopResident") == xia and node("TarotDeck") == deck
        and j.unsigned_remaining() == [1, 2, 3], "no vanishing, duplicate or early receipt "+tag):return
    if not verify(c.persist() and c.resume(), "resume inside with another envelope "+tag):return
    await wait_ready()
    xia = node("ShopResident")
    deck = node("TarotDeck")
    if not verify(xia != null and deck != null and j.token() == "anonymous:1" and node("KeeperDoorNote") == null, "same occupied table on continue "+tag):return
    if not verify(j.sort_unsigned(3), "select the original letter again "+tag):return
    c.mount()
    await wait_ready()
    if not await click("TalkToShopKeeper"):return
    if not await click("PresentEnvelope") or not await click("OfferToResident"):return
    for turn in 30:
        if j.token() != "anonymous:3":break
        if not await click("AdvanceDialogue"):return
    if not verify(j.unsigned_remaining() == [1, 2] and node("ShopResident") == xia
        and node("TarotDeck") == deck and is_instance_valid(xia), "signing keeps Xia and her deck in view "+tag):return
    if node("DeliveryContinue") != null:await click("DeliveryContinue")
    await wait_ready()
    if not verify(c.resume(), "restore the signed checkpoint "+tag):return
    await wait_ready()
    verify(node("ShopResident") != null and node("TarotDeck") != null and node("CardTableNote") == null
        and j.unsigned_remaining() == [1, 2], "restored receipt and table "+tag)
    await shot("signed-at-table-"+tag)
    if not await click("LeaveShop"):return
    await wait_ready()
    verify(host.view == "world" and c.can_enter_shop("tarot_shop") == normally_open
        and c.keeper_location("tarot_shop") == ("doorstep" if normally_open else "away")
        and not c._location_snapshot().exploration.has("xia_at_table_day"), "leaving restores normal street schedule "+tag)

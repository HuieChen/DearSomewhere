extends "res://tests/five_day_playthrough.gd"
## Exercise the two corrected anonymous stops through travel, presentation and saved dialogue.
func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var folder := "user://qa/authored_recipients/%d/" % Time.get_ticks_usec()
    host.core.save_path = folder+"legacy.json"
    host.preferences.path = folder+"preferences.json"
    host.preferences.values.text_speed = "instant"
    host.preferences.set_value("language","en" if english else "zh")
    var journey = host.campaign.journey
    journey.path = folder+"campaign.json"
    journey.new_journey()
    journey.state.day = 3
    journey.state.minute = 900
    journey.state.selected = "anonymous"
    for dep in journey.event("anonymous").after:
        journey.state.events[dep].step = journey.event(dep).steps.size()
        journey.state.events[dep].done = true
    if not verify(journey.sort_unsigned(1),"choose the lookout first"):return
    if not verify(journey.submit("anonymous:1",{"heard":true},"lookout").is_empty(),"first receipt is in the same save"):return
    verify(journey.event("cat_letter").steps[5].speaker == "闹闹", "Doubao’s household accepts the complaint")
    verify(journey.event("cat_letter").steps[3].pages[0].begins_with("豆包一家"), "Naonao shares the complaint addressed to her household")
    verify(not journey.DELIVERY_MILESTONES.has("dog_gift:4"), "posting a gift never signs it for the sender")
    host._post_office_room(1)
    await settle(.5)
    for stop in [["咸鱼","food_truck"],["夏透明","community_center"]]:
        var current:Dictionary = journey.current_step()
        var token:String = journey.token()
        verify(current.speaker == stop[0] and current.place == stop[1], "authored recipient and address: " + str(stop))
        verify(host.campaign.has_mail_to_present(), "envelope in hand at both stops")
        if not await open_current(): break
        if stop[0] == "夏透明":
            var reader := node("WednesdayCardReader") as TextureRect
            verify(is_instance_valid(reader) and reader.texture != null and host.campaign.supplied_actor == reader
                and reader.get_meta("depicted_speaker") == stop[0] and node("SuppliedCampaignActor") == null,
                "the handoff uses the original Wednesday stall keeper")
        for turn in 30:
            if journey.token() != token:break
            if not verify(node("AdvanceDialogue") != null, "recipient opened her own conversation"):break
            await key(KEY_SPACE)
            await settle(.22)
        verify(journey.token()!=token, "signed and saved "+token)
    verify(journey.state.events.anonymous.done, "round completed")
    var saved = load("res://scripts/campaign/five_day_state.gd").new()
    saved.path=journey.path
    verify(saved.load_journey() and saved.state.events.anonymous.done,"completed round survives restart")
    journey.state.events.anonymous.done = false
    journey.state.events.anonymous.step = 3
    journey.state.day = 5
    verify(journey.current_step("anonymous").place == "tarot_shop","a late delivery finds her back at her shop")
    print("AUTHORED_RECIPIENTS checks=", checks, " failures=",errors.size())
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)


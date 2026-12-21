extends "res://tests/five_day_playthrough.gd"

const GROCERY := Vector2(6660, 850)
const TRUCK := Vector2(11680, 850)
const MARKET_X := 9420.0

var ming: Control
var road: Control

func _stand_at(x: float) -> void:
    host.walker.cancel()
    host.walker.foot = Vector2(x, 872)
    host.walker.target = host.walker.foot
    road.camera_director.frame_foot(x, road.world.size.x, true)
    road.world.position.x = -road.camera_director.scroll

func _recipe(step: int) -> void:
    var j = host.campaign.journey
    j.state.events.recipe.step = step
    j.state.events.recipe.done = step == j.event("recipe").steps.size()
    j.state.minute = j.progress_minute()
    host.campaign.sync_time()
    host.campaign.refresh_street_residents()

func _pose() -> Array:
    return [ming.foot, ming.portrait.get_rect(), ming.get_node("TalkToChef").get_rect(), ming.bubble.get_rect()]

func _check_stop(where: Vector2, label: String) -> void:
    verify(ming.foot == where, label + " feet")
    var rect: Rect2 = ming.portrait.get_rect()
    verify((rect.position + rect.size * Vector2(.5, 1)).is_equal_approx(where), label + " grounded")
    verify(rect.is_equal_approx(ming.get_node("TalkToChef").get_rect()), label + " hit area")
    var speech:Rect2=ming.bubble.get_rect()
    verify(speech.end.y<=rect.position.y-12 and speech.position.x>=rect.get_center().x and speech.position.x<=rect.end.x, label + " speech bubble clears the head")

func _measure() -> void:
    var original := _pose()
    await shot("truck-before")
    _recipe(3)
    verify(host.campaign.journey.token() == "recipe:3" and host.campaign.resident_foot("grocer") == GROCERY, "Mingming can head home during the photo conversation")
    var changed := 0
    for frame in 45:
        await process_frame
        if _pose() != original: changed += 1
    print("TRUCK start=", original[0], " after=", ming.foot, " changed_frames=", changed)
    await shot("truck-after")
    verify(changed == 0, "no sliding while the truck is visible")
    _stand_at(MARKET_X)
    await settle(.1)
    print("MARKET first stop=", ming.foot)
    verify(ming.foot == GROCERY, "switch offscreen even with the market between the two stops")
    _recipe(0)
    await settle(.65)
    print("MARKET return=", ming.foot)
    await shot("market")
    verify(ming.foot == TRUCK, "never walk through the market on the way back")

func _check_edges() -> void:
    _stand_at(TRUCK.x - 250)
    await settle(.2)
    _check_stop(TRUCK, "after returning to truck")
    var pose := _pose()
    # Simulate a close-up covering the street. A hidden actor has already spawned.
    ming.hide()
    _recipe(3)
    ming.show()
    await settle(.2)
    verify(_pose() == pose, "briefly covering the street cannot move her")
    _recipe(0)
    _recipe(3)
    _recipe(0)
    _stand_at(MARKET_X)
    await settle(.1)
    verify(_pose() == pose, "superseded errands never play back")
    # Keep the street camera at exact edges. Exercise the actor's regular process loop.
    road.photo_composition_active = true
    road.world.position.x = 8.0 - ming.bubble.get_rect().end.x
    _recipe(3)
    await settle(.1)
    verify(_pose() == pose, "old speech cue still at the left edge")
    road.world.position.x = 1592.0 - (ming.portrait.position.x + GROCERY.x - TRUCK.x)
    await settle(.1)
    verify(_pose() == pose, "no pop-in at the right edge of the destination")
    road.photo_composition_active = false
    _stand_at(MARKET_X)
    await settle(.1)
    _check_stop(GROCERY, "both sites clear")

func _try_conversation() -> void:
    _stand_at(GROCERY.x - 255)
    await settle(.25)
    var hit: Control = ming.get_node("TalkToChef")
    await click_at(hit.get_global_rect().get_center())
    verify(ming.conversation_requested and ming.bubble.is_visible_in_tree(), "click on relocated portrait")
    await shot("grocery")
    await click_at(ming.bubble.get_global_rect().get_center())
    verify(is_instance_valid(host.modal) and not ming.conversation_requested, "talk at the new stop")
    if is_instance_valid(host.modal): await key(KEY_ESCAPE)
    await settle(.4)
    verify(not is_instance_valid(host.modal), "close the conversation")
    _check_stop(GROCERY, "after talking")
    _recipe(0)
    await settle(.25)
    _check_stop(GROCERY, "do not leave the grocery on screen")
    _stand_at(MARKET_X)
    await settle(.1)
    _check_stop(TRUCK, "before the photo")
    _stand_at(TRUCK.x - 255)
    _recipe(3)
    await settle(.15)
    _recipe(4)
    await settle(.3)
    _check_stop(TRUCK, "after the photo")
    _stand_at(MARKET_X)
    await settle(.1)
    _check_stop(GROCERY, "errand complete")

func run() -> void:
    if "--isolated-save" not in OS.get_cmdline_user_args():
        quit(2)
        return
    var english := "--english" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600, 900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(960, 540) if english else Vector2i(1280, 720)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600, 900)
    host.preferences.values.language = "en" if english else "zh"
    var folder := "user://qa/mingming-%d/" % Time.get_ticks_usec()
    host.core.save_path = folder + "world.json"
    host.core.new_game()
    var j = host.campaign.journey
    j.path = folder + "round.json"
    verify(j.new_journey(), "isolated round")
    j.state.intro_seen = true
    var fresh: Dictionary = j.state.duplicate(true)
    j.state.day = 2
    j.state.briefings = {"2": true}
    j.state.selected = "recipe"
    for id: String in ["returned_mayor", "cat_letter", "food_application", "theo"]:
        j.state.events[id].step = j.event(id).steps.size()
        j.state.events[id].done = true
    j.state.events.recipe.collected = true
    j.state.minute = j.progress_minute()
    host.core.state.location = "food_truck"
    host._world("food_truck")
    await wait_ready()
    road = host._street_road
    ming = road.world.get_node("Resident_grocer")
    verify(j.token() == "recipe:0" and ming.is_visible_in_tree() and road.can_walk.call(), "day 2 truck is live")
    verify(root.get_visible_rect().intersects(ming.portrait.get_global_rect()), "Mingming is in frame")
    _check_stop(TRUCK, "initial arrival")
    await _measure()
    if errors.is_empty():
        await _check_edges()
        await _try_conversation()
        _stand_at(GROCERY.x - 255)
        for day in [1, 3, 4, 5]:
            j.state = fresh.duplicate(true)
            j.state.day = day
            j.state.minute = 720
            host.campaign.sync_time()
            host.campaign.refresh_street_residents()
            await settle(.1)
            verify(ming.is_visible_in_tree() and host.campaign.resident_foot("grocer") == GROCERY, "day %d grocery" % day)
            _check_stop(GROCERY, "day %d" % day)
            j.state.minute = 1110
            host.campaign.refresh_street_residents()
            await settle(.05)
            verify(not ming.is_visible_in_tree() and not ming.ready_to_talk, "day %d off duty" % day)
    print("MINGMING checks=", checks, " failures=", errors.size(), " ", errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)

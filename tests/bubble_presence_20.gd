extends "res://tests/five_day_playthrough.gd"
## Rendered fixtures on the community street. Input is routed through the viewport.
## --script res://tests/bubble_presence_20.gd -- --qa-out=<directory> [--english]

const FRAME := Rect2(0, 0, 1600, 900)
var _locale := "zh"
var _chef: Control
var _chef_calls := 0
var _guest_calls := 0
var _arrivals := 0

func _bounds(item: Control) -> Rect2:
    return item.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, item.size)

func _painted(item: Control) -> bool:
    if not is_instance_valid(item) or not item.is_visible_in_tree():return false
    var alpha := item.self_modulate.a
    var ancestor: Node = item
    while ancestor is CanvasItem:
        alpha *= ancestor.modulate.a
        ancestor = ancestor.get_parent()
    return alpha > .01 and FRAME.intersects(_bounds(item))

func _snap(tag: String) -> void:
    var label := _locale + "-" + tag
    await shot(label)
    verify(FileAccess.file_exists(evidence + label + ".png"), "saved " + label)

func _stand(x: float) -> void:
    var road = host._street_road
    host.walker.cancel()
    host.walker.foot = Vector2(x, 872)
    host.walker.target = host.walker.foot
    road.camera_director.frame_foot(x, road.world.size.x, true)
    road.world.position.x = -road.camera_director.scroll

func _clock_at(day: int, minute: int) -> void:
    var j = host.campaign.journey
    j.state.day = day
    j.state.minute = minute
    host.campaign.sync_time()
    host.campaign.refresh_street_residents()
    await settle(.12)

func _hover(point: Vector2) -> Control:
    var motion := InputEventMouseMotion.new()
    motion.position = root.get_final_transform() * point
    motion.global_position = motion.position
    Input.parse_input_event(motion)
    await process_frame
    await process_frame
    return root.gui_get_hovered_control()

func _anchored(cue: Control, person: Control, tag: String) -> bool:
    if not verify(_painted(person) and _painted(cue), tag + " speaker and cue visible"):return false
    var b := _bounds(cue)
    var p := _bounds(person)
    var gap := p.position.y - b.end.y
    var courier: Rect2 = host.walker.get_global_transform_with_canvas() * host.walker._actor_rect()
    print("BUBBLE_GEOMETRY ", tag, " speaker=", p, " cue=", b, " gap=", gap)
    verify(FRAME.encloses(b) and not b.intersects(courier), tag + " in frame and clear of Anne")
    verify(gap >= 2.0 and gap <= 90.0 and p.position.x < b.end.x and p.end.x > b.position.x,
        tag + " stays above this speaker")
    return true

func _count_chef() -> void:
    _chef_calls += 1

func _accept_guest() -> void:
    _guest_calls += 1
    host._close()

func _arrived() -> void:
    _arrivals += 1

func _close_if_needed() -> void:
    if is_instance_valid(host.modal):host._close()
    await settle(.12)

# The recorder intentionally allows walking, but the street may not take
# clicks while either field tool owns the view. Check every visible marker,
# including the guest on the other side of the chess table.
func _street_cues() -> Array[Control]:
    var result: Array[Control] = []
    for cue in host._street_road.world.find_children("*", "TextureButton", true, false):
        if (cue.name == &"ChefCatBubble" or cue.has_node("SpeechMark")) and _painted(cue):
            result.append(cue)
    return result

func _tools(tag: String, expected: Control) -> void:
    var before := _street_cues()
    if not verify(not before.is_empty() and _painted(expected), tag + " street is active before tools"):return
    var center := _bounds(expected).get_center()
    for tool: String in ["recorder", "camera"]:
        var label := tag + "-" + tool
        if tool == "recorder":host._recorder()
        else:host._camera()
        await settle(.28)
        var surface := node("RecordingWalkSurface" if tool == "recorder" else "CameraPanSurface")
        if not verify(is_instance_valid(host.modal) and _painted(surface), label + " opened"):
            await _close_if_needed()
            continue
        verify(host.walker.manual_enabled == (tool == "recorder"), label + " preserves intentional walk mode")
        verify(_street_cues().is_empty() and not _painted(expected), label + " no street speech")
        verify((await _hover(center)) != expected, label + " no live street hit area")
        await _snap(label)
        await key(KEY_ESCAPE)
        await settle(.13)
        verify(not is_instance_valid(host.modal) and host.walker.manual_enabled, label + " returns to street")
        var after := _street_cues()
        verify(after.size() == before.size(), label + " restores cue count")
        for cue: Control in before:
            verify(after.has(cue), label + " restores original speech target")
        verify((await _hover(center)) == expected, label + " original hit area restored")
        await _close_if_needed()

# Move a real guest outside the frame without an intervening scene change.
# The second case emits the already-queued release before the next _process.
func _stale_guest() -> void:
    var actor := node("FoodTruckGuest")
    if not verify(is_instance_valid(actor), "guest available for stale-anchor cases"):return
    var initial := actor.position
    var before := _guest_calls
    _stand(actor.get_rect().get_center().x - 185)
    await _clock_at(1, 780)
    for release: bool in [false, true]:
        var tag := "guest-release" if release else "guest-offscreen"
        host.offer_dialogue_cue("尘缘", Vector2.ZERO, _accept_guest, "Chenyuan", "FoodTruckGuest")
        await settle(.1)
        var prompt := node("TalkPrompt") as TextureButton
        if verify(_painted(prompt), tag + " initially available"):
            if release:
                actor.hide()
                prompt.pressed.emit()
            else:
                actor.position.x -= 1900
            await settle(.12)
            verify(_guest_calls == before and not is_instance_valid(host.modal) and host.walker.manual_enabled,
                tag + " no stale callback or blocked walk")
            verify(node("TalkPrompt") == null and node("DismissTalkPrompt") == null, tag + " controls retired")
            await _snap(tag)
        actor.position = initial
        actor.show()
        await _close_if_needed()

# The queue at the truck and Siri have different hours. First accept a real
# prompt, then let a second one expire while its owner is still in the tree.
func _timed_guest(day: int) -> void:
    var raccoon := day in [2, 3, 5]
    var id := "Siri" if raccoon else "FoodTruckGuest"
    var name_zh := "Siri" if raccoon else "尘缘"
    var name_en := "Siri" if raccoon else "Chenyuan"
    var tag := "day-%d-%s" % [day, id]
    var actor: Control = host._street_road.world.get_node_or_null(id)
    if not verify(is_instance_valid(actor), tag + " street fixture"):return
    _stand(actor.get_rect().get_center().x + (185.0 if raccoon else -185.0))
    await _clock_at(day, 780)
    verify(not _painted(_chef.bubble), tag + " left the truck")
    if not verify(host.resident_portrait(name_zh, id) == actor and _painted(actor), tag + " present"):return
    var before := _guest_calls
    if day <= 2:
        host.offer_dialogue_cue(name_zh, Vector2.ZERO, _accept_guest, name_en, id)
        await settle(.15)
        await click("TalkPrompt")
        verify(_guest_calls == before + 1 and not is_instance_valid(host.modal), tag + " accepted once")
        await _close_if_needed()
        before = _guest_calls
    host.offer_dialogue_cue(name_zh, Vector2.ZERO, _accept_guest, name_en, id)
    await settle(.15)
    var cue := node("TalkPrompt")
    var close := node("DismissTalkPrompt")
    if not _anchored(cue, actor, tag) or not verify(_painted(close), tag + " dismiss visible"):
        await _snap(tag + "-missing")
        await _close_if_needed()
        return
    var old_center := _bounds(cue).get_center()
    verify((await _hover(old_center)) == cue, tag + " pointer targets visible cue")
    await _snap(tag + "-before")
    await _clock_at(day, 901 if raccoon else 871)
    await settle(.3)
    verify(not actor.is_visible_in_tree(), tag + " scheduled departure")
    verify(not is_instance_valid(host.modal) and host.walker.manual_enabled, tag + " no invisible input lock")
    verify(not _painted(node("TalkPrompt")) and not _painted(node("DismissTalkPrompt")), tag + " no orphan controls")
    await _snap(tag + "-after")
    await click_at(old_center)
    verify(_guest_calls == before, tag + " expired button cannot accept")
    host.walker.cancel()
    await _close_if_needed()

func _keeper(day: int) -> void:
    var tag := "day-%d-chef" % day
    _stand(_chef.foot.x - 165.0)
    await _clock_at(day, 780)
    if _anchored(_chef.bubble, _chef.portrait, tag):
        var center := _bounds(_chef.bubble).get_center()
        verify((await _hover(center)) == _chef.bubble, tag + " one hit owner")
        if day == 1:
            await _snap("truck")
            await _tools("truck", _chef.bubble)
            var before := _chef_calls
            await click_at(center)
            await settle(.28)
            verify(_chef_calls == before + 1 and is_instance_valid(host.modal), "chef opens one conversation")
            verify(not _painted(_chef.bubble), "chef invitation hidden behind conversation")
            await _close_if_needed()
        host._map()
        await settle(.32)
        verify(is_instance_valid(host.modal) and host.modal.name == &"MapInspection", tag + " map opened")
        verify(not _painted(_chef.bubble), tag + " map blocks street prompt")
        verify((await _hover(center)) != _chef.bubble, tag + " no map click-through")
        if day == 1:await _snap("truck-map")
        await key(KEY_ESCAPE)
        await settle(.22)
        verify(not is_instance_valid(host.modal), tag + " map closed")
        _anchored(_chef.bubble, _chef.portrait, tag + " after map")
        await _close_if_needed()
    await _clock_at(day, 1150)
    verify(not _painted(_chef.portrait) and not _painted(_chef.bubble), tag + " closed truck has no prompt")

func _visibility() -> void:
    _stand(_chef.foot.x - 165.0)
    await _clock_at(1, 780)
    if not _anchored(_chef.bubble, _chef.portrait, "before fade"):return
    var center := _bounds(_chef.bubble).get_center()
    for hidden: bool in [true, false]:
        var tag := "hidden" if hidden else "transparent"
        _chef.portrait.visible = not hidden
        _chef.portrait.self_modulate.a = 1.0 if hidden else 0.0
        await settle(.12)
        verify(not _painted(_chef.portrait) and not _painted(_chef.bubble), tag + " portrait leaves no bubble")
        verify((await _hover(center)) != _chef.bubble, tag + " bubble is not a hit area")
        verify((await _hover(_bounds(_chef.portrait).get_center())) != _chef.get_node("TalkToChef"), tag + " body cannot intercept")
        await _snap("truck-" + tag)
    _chef.portrait.self_modulate.a = 1.0
    await settle(.12)
    _anchored(_chef.bubble, _chef.portrait, "restored")
    _chef.enter_door(_chef.foot + Vector2(195, 8), _arrived)
    await settle(.18)
    verify(not _painted(_chef.bubble), "no speech on the way inside")
    var deadline := Time.get_ticks_msec() + 3500
    while _arrivals == 0 and Time.get_ticks_msec() < deadline:await process_frame
    verify(_arrivals == 1 and not _painted(_chef.portrait) and not _painted(_chef.bubble), "no speech inside")
    _chef.return_to_hatch()
    await settle(.12)
    _anchored(_chef.bubble, _chef.portrait, "returned to window")

# Place a second resident at a temporary stop. The real walking code and
# production layout decide which prompt is allowed to remain when crowded.
func _crowd() -> void:
    var peer: Control = host._street_road.world.get_node_or_null("Resident_community")
    if not verify(is_instance_valid(peer) and peer.is_visible_in_tree(), "cici available for crossing"):return
    var start: Vector2 = peer.foot
    var kind: String = peer.conversation_kind
    peer._place_feet(_chef.foot + Vector2(-225, 10), 0)
    peer.set_daily_stop(_chef.foot + Vector2(-48, 10), "news")
    var collisions := 0
    var samples := 0
    var deadline := Time.get_ticks_msec() + 2200
    while Time.get_ticks_msec() < deadline:
        await RenderingServer.frame_post_draw
        samples += 1
        var a := _painted(_chef.bubble)
        var b := _painted(peer.bubble)
        if a and b and _bounds(_chef.bubble).intersects(_bounds(peer.bubble)):collisions += 1
        if b and _bounds(peer.bubble).intersects(_bounds(_chef.portrait)):collisions += 1
        if a and _bounds(_chef.bubble).intersects(_bounds(peer.portrait)):collisions += 1
        if peer.foot == peer._daily_stop:break
    verify(samples > 0 and peer.foot == peer._daily_stop and _painted(peer.portrait), "cici walked to the chef")
    verify(collisions == 0, "no bubble or face collisions in %d frames (%d)" % [samples, collisions])
    verify(_painted(_chef.bubble) or _painted(peer.bubble), "a conversation is still available")
    await _snap("crowd")
    peer._place_feet(start, 0)
    peer.set_daily_stop(start, kind)
    await settle(.12)

# A first click requests conversation, then a different point on the road
# takes ownership of the walk. No new greeting should persist from the first.
func _change_of_mind() -> void:
    var road = host._street_road
    var ming: Control = road.world.get_node("Resident_grocer")
    var x: float = ming.foot.x
    _stand(x - 510.0)
    var old: String = ming.conversation_kind
    ming.set_daily_stop(ming.foot, "")
    await settle(.15)
    verify(_painted(ming.portrait) and not _painted(ming.bubble), "Mingming has no fresh news")
    await click_at(_bounds(ming.portrait).get_center())
    verify(host.walker.walking and host.walker.target.x > host.walker.foot.x and absf(ming.foot.x - host.walker.foot.x) > 290,
        "approaching Mingming but still out of range")
    var away := Vector2(x - 590, 868)
    await click_at(road.world.get_global_transform_with_canvas() * away)
    verify(absf(host.walker.target.x - away.x) < 3, "road press replaced the approach before arrival")
    var back := Vector2(x - 193, 868)
    await click_at(road.world.get_global_transform_with_canvas() * back)
    var deadline := Time.get_ticks_msec() + 5000
    while host.walker.walking and Time.get_ticks_msec() < deadline:await process_frame
    await settle(.1)
    verify(absf(host.walker.foot.x - back.x) < 5 and ming.ready_to_talk and ming.conversation_kind.is_empty(),
        "walking back reaches the same quiet neighbour")
    verify(not ming.conversation_requested and not _painted(ming.bubble) and not is_instance_valid(host.modal),
        "abandoned approach cannot open or queue speech later")
    await _snap("abandoned-approach")
    await click_at(_bounds(ming.portrait).get_center())
    verify(ming.conversation_requested and _painted(ming.bubble), "a fresh press can still request a conversation")
    ming.set_daily_stop(ming.foot, old)

func _select_event(id: String, step: int, fresh: Dictionary) -> void:
    var j = host.campaign.journey
    j.state = fresh.duplicate(true)
    j.state.selected = id
    j.state.day = j.event(id).day
    j.state.briefings = {str(j.state.day): true}
    for previous: String in j.event(id).get("after", []):
        j.state.events[previous].step = j.event(previous).steps.size()
        j.state.events[previous].done = true
    j.state.events[id].collected = true
    j.state.events[id].step = step
    j.state.minute = 780
    host.campaign.sync_time()
    verify(j.token() == "%s:%d" % [id, step], "fixture selected " + id)

func _campaign_chef(id: String, step: int, fresh: Dictionary) -> void:
    _select_event(id, step, fresh)
    host.campaign.mount()
    _stand(_chef.foot.x - 165.0)
    await settle(.25)
    var tag := "%s-%d" % [id, step]
    verify(host._truck_visit_due(), tag + " appointment")
    var cues: Array[Control] = []
    if _painted(_chef.bubble):cues.append(_chef.bubble)
    var target: Control = host._street_road.world.get_node_or_null("CampaignInteract")
    if is_instance_valid(target):
        for candidate in target.find_children("*", "TextureButton", true, false):
            if _painted(candidate) and candidate.has_node("SpeechMark"):cues.append(candidate)
    if verify(cues.size() == 1, tag + " only one chef cue, found %d" % cues.size()):
        var bubble: Control = cues[0]
        _anchored(bubble, _chef.portrait, tag)
        var owner := await _hover(_bounds(bubble).get_center())
        verify(owner == bubble or (is_instance_valid(target) and owner == target), tag + " one visible hit area")
    await _snap(tag)

# Use the real world for each chapter. On Wednesday the same visitor
# appears at the bus stop instead of at the truck.
func _delivery(id: String, actor_id: String, fresh: Dictionary) -> void:
    _select_event(id, 1, fresh)
    var j = host.campaign.journey
    var step: Dictionary = j.current_step()
    var place: String = step.place
    host.core.state.location = place
    host._world(place)
    await wait_ready()
    var hit := node("CampaignInteract") as Button
    if not verify(_painted(hit), id + " campaign action is visible"):
        await _snap(id + "-missing")
        return
    var marks: Array[Control] = []
    for child in hit.find_children("*", "TextureButton", true, false):
        if _painted(child) and child.has_node("SpeechMark"):marks.append(child)
    var actor: Control
    if actor_id.is_empty():
        verify(marks.is_empty() and hit.find_child("SpeechMark", true, false) == null,
            id + " no speech over an unoccupied doorstep")
        verify(hit.get_meta("place_action", false) and not hit.text.is_empty() and not hit.accessibility_name.is_empty()
            and FRAME.encloses(_bounds(hit)), id + " named location tab")
    else:
        actor = host._street_road.world.get_node_or_null(actor_id)
        verify(_painted(actor) and host.resident_portrait(step.speaker, actor_id) == actor,
            id + " correct resident is present at " + place)
        if verify(marks.size() == 1, id + " one dialogue cue"):
            _anchored(marks[0], actor, id)
            verify(_bounds(marks[0]).is_equal_approx(_bounds(hit)), id + " click area matches the bubble")
            verify(await _hover(_bounds(hit).position + Vector2(2,2)) != hit, id + " transparent corner lets the pointer through")
            var chess := node("ChessConversation")
            if _painted(chess):
                verify(not _bounds(chess).intersects(_bounds(hit)), id + " clears the guest across the board")
    var center := _bounds(hit).get_center()
    verify((await _hover(center)) == hit, id + " action owns pointer at visible center")
    await _snap(id + "-street")
    if id == "old_quarrel":await _tools(id, hit)
    await click_at(center)
    var deadline := Time.get_ticks_msec() + 4500
    while not is_instance_valid(host.modal) and Time.get_ticks_msec() < deadline:await process_frame
    await settle(.18)
    if not verify(is_instance_valid(host.modal) and host.modal.name == &"ShowCarriedLetter" and _painted(node("PresentEnvelope")),
        id + " one click opens the handoff for this letter"):
        await _snap(id + "-miss")
        await _close_if_needed()
        return
    verify(not _painted(hit) and j.token() == id + ":1", id + " handoff hides cue and does not mark delivery")
    await click("PresentEnvelope")
    var recipient := node("OfferToResident")
    verify(_painted(recipient), id + " lifting the letter reveals a recipient")
    if is_instance_valid(actor):
        verify(is_instance_valid(recipient) and _bounds(actor).has_point(_bounds(recipient).get_center()),
            id + " recipient target points to this person")
    await _snap(id + "-handoff")
    await _close_if_needed()
    verify(_painted(hit) and j.token() == id + ":1", id + " action returns after dismissal, letter still held")
    if id == "food_application" and is_instance_valid(actor):
        actor.self_modulate.a = 0
        await settle(.1)
        verify(not _painted(hit) and not host.campaign.interact_here(), "no keyboard invitation for a missing speaker")
        actor.self_modulate.a = 1
        await settle(.1)
        if not verify(_painted(hit), "same letter can be handed over when Siri returns"):return
        await click("CampaignInteract")
        await click("PresentEnvelope")
        await click("OfferToResident")
        await settle(.6)
        var panel: Control = host.modal
        if verify(is_instance_valid(panel) and panel.has_method("track_scene_actors"), "delivery opens the selected speaker"):
            verify(panel._scene_actors.has(actor), "closeup uses exactly this Siri")
            if is_instance_valid(panel._right_portrait) and panel._right_portrait.texture != null:
                verify(not _painted(actor), "no second Siri behind the portrait")
            await _snap(id + "-portrait")
        await _close_if_needed()

func _interrupted_visit(fresh:Dictionary, table:bool) -> void:
    var j = host.campaign.journey
    j.state = fresh.duplicate(true)
    j.state.day = 3 if table else 1
    j.state.minute = 785
    host.campaign.sync_time()
    var place := "community_center" if table else "residential"
    host.core.state.location = place
    host._world(place)
    await wait_ready()
    var button := node("TalkAtCardTable" if table else "XiaoliuAtWork")
    var tag := "table" if table else "artist"
    if not verify(is_instance_valid(button), tag + " guest installed"):return
    _stand(host.campaign._anchor(place) + 207)
    await settle(.2)
    var actor := button.get_parent() as Control
    if not verify(_painted(actor) and _painted(button), tag+" guest is present"):return
    var hit := button if table else node("XiaoliuConversation")
    if not table:_anchored(hit, actor, tag)
    await _snap(tag + "-seen")
    await click_at(_bounds(hit).get_center())
    var pending:Callable = host.walker._pending_action
    if not verify(host.walker.walking and pending.is_valid(), tag + " click starts an approach"):
        await _close_if_needed()
        return
    # Replay the arrival in the same frame as the change, even though the
    # camera also cancels the normal walk. Neither path may replace the camera.
    host._camera()
    var camera:Control = host.modal
    pending.call()
    await settle(.2)
    verify(is_instance_valid(camera) and host.modal == camera and not host.walker.walking, tag + " camera keeps control")
    await _close_if_needed()
    actor.hide()
    pending.call()
    await settle(.2)
    verify(not is_instance_valid(host.modal) and not _painted(hit), tag + " no stale talk after exit")
    actor.show()

func _door_pair(fresh: Dictionary) -> void:
    var first_door:=0.0
    for idx in [1,5]:
        _select_event("cat_letter",idx,fresh)
        host.core.state.location="residential"
        host._world("residential")
        await wait_ready()
        await settle(.2)
        var hit:=node("CampaignInteract") as Button
        if not verify(_painted(hit),"address displayed"):return
        var area:=_bounds(hit)
        var anchor:float=host.campaign._anchor("residential")
        if idx==1:first_door=hit.position.x
        else:verify(hit.position.x>=first_door+hit.size.x,"next-door family has a separate door")
        print("DOORPAIR ",idx," ",hit.text," rect=",area," anchor=",anchor," world=",hit.position)
        verify(hit.get_meta("place_action",false) and hit.find_child("SpeechMark",true,false)==null,"hear voice indoors")
        verify(hit.position.x+hit.size.x*.5>anchor+70 and hit.position.y+hit.size.y<570,"entry above the door clears Anne")
        verify(FRAME.encloses(area) and await _hover(area.get_center())==hit,"resident address is clickable")
        await _snap("address-"+str(idx))
        verify(await _hover(host._street_road.world.get_global_transform_with_canvas()*Vector2(anchor,432))!=hit,"old hotspot is gone")
        await click_at(area.get_center())
        await settle(.27)
        if not verify(is_instance_valid(host.modal) and not _painted(hit),"one click switches to the resident"):return
        if idx==1:
            await click("PresentEnvelope")
            var destination:=node("OfferToResident")
            if verify(_painted(destination),"hand letter at the door"):
                verify(_bounds(destination).has_point(area.get_center()),"drop target remains at the child's door")
                var caption:=node("ReceiveLabel")
                if verify(_painted(caption),"address label visible"):
                    verify(_bounds(caption).get_center().distance_to(area.get_center())<1.0,"the invitation stays in place and clears Anne")
        else:
            verify(_painted(node("SpokenLine")),"speech on second visit")
        await _snap("address-"+str(idx)+"-opened")
        await _close_if_needed()
        verify(host.campaign.journey.token()=="cat_letter:"+str(idx),"dismissal cannot finish the conversation")


func run() -> void:
    if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(evidence) != OK:
        push_error("Bubble QA requires a rendered window and writable --qa-out.")
        quit(2)
        return
    _locale = "en" if "--english" in OS.get_cmdline_user_args() or "--qa-language=en" in OS.get_cmdline_user_args() else "zh"
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600, 900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(960, 540) if _locale == "en" else Vector2i(1280, 720)
    var folder := "user://qa/bubble-%d/" % Time.get_ticks_usec()
    host = Host.new()
    host.allow_display_changes = false
    host.preferences_path = folder + "preferences.json"
    root.add_child(host)
    host.size = FRAME.size
    host.preferences.values.language = _locale
    host.core.save_path = folder + "world.json"
    host.core.new_game()
    var j = host.campaign.journey
    j.path = folder + "round.json"
    if verify(j.new_journey(), "isolated save"):
        j.state.intro_seen = true
        j.state.minute = 780
        host.core.state.location = "food_truck"
        host._world("food_truck")
        await wait_ready()
        var fresh: Dictionary = j.state.duplicate(true)
        _chef = node("Resident_chef")
        if verify(is_instance_valid(_chef), "chef on community street"):
            _chef.talk_requested.connect(_count_chef)
            for day in range(1, 6):
                await _keeper(day)
                await _timed_guest(day)
            await _stale_guest()
            await _visibility()
            await _crowd()
            await _change_of_mind()
            await _campaign_chef("mayor", 3, fresh)
            await _campaign_chef("recipe", 0, fresh)
            _select_event("returned_mayor", 2, fresh)
            host.campaign.mount()
            _stand(3120.0)
            await settle(.18)
            _anchored(node("CommunityConversation"),node("NanxingWorld"),"Star South chooses the reply")
            await _snap("reply-choice")
            _chef = null
            await _delivery("food_application", "Siri", fresh)
            await _delivery("cat_letter", "", fresh)
            await _door_pair(fresh)
            await _delivery("blank", "FoodTruckGuest", fresh)
            await _delivery("old_quarrel", "Naonao", fresh)
            await _interrupted_visit(fresh, true)
            await _interrupted_visit(fresh, false)
    print("BUBBLE_CHECK checks=%d failures=%d" % [checks, errors.size()])
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        host.sound.shutdown()
        quit(1)

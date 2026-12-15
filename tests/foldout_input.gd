extends "res://tests/five_day_playthrough.gd"
## Isolated signed-event fixtures in the production host, with viewport
## mouse/key dispatch. Does not stand in for a human or full playthrough.
const Receipt = preload("res://scripts/campaign/delivery_receipt.gd")
const Strips = preload("res://scripts/campaign/foldout_strips.gd")
const Journey = preload("res://scripts/campaign/five_day_state.gd")
var kept := 0
var notes: Array = []
var english := false
var round_directory := ""
var follow_deliveries := false
# First choices in the blind English still-image simulation. Exercise those
# guesses through the viewport, then resume the deterministic solver.
const OPENINGS := [[1,2], [4,2], [0,1], [6,2], [0,7]]

func click(id: String) -> bool:
    if follow_deliveries and id == "DeliveryContinue":
        var receipt := node("DeliveryReceipt")
        var key := str(receipt.get_meta("delivery_token")) if receipt != null else ""
        var has_picture: bool = key in host.campaign.ROUND_POSTMARKS
        verify((node("FoldoutPocket") != null) == has_picture, "only the five signed keepsakes "+key)
        if has_picture:
            var day: int = host.campaign.journey.state.day
            var next: String = host.campaign.journey.token()
            var pocket = node("FoldoutPocket")
            verify(pocket.preview.photos.size() == 4, "street ready on the first receipt frame "+key)
            await shot("signed-"+str(day))
            if not english:
                await _hit("FoldoutPocket")
                if not await _wait_print(key): return false
                var page = node("ScenicStrips")
                await _solve(page, day)
                if not errors.is_empty(): return false
                await settle(2.05)
                await shot("street-"+str(day))
                await _hit("FoldoutReturn")
                await settle(.25)
                verify(host.campaign.journey.token() == next, "the signed step cannot advance twice")
            print("FOLDOUT flow ", key, " day=",day, " skip=",english)
    return await super.click(id)

func shot(label: String) -> void:
    if not follow_deliveries or label.begins_with("signed-") or label.begins_with("street-"):
        await super.shot(label)

func _button(at: Vector2, down: bool) -> void:
    var e := InputEventMouseButton.new()
    e.button_index = MOUSE_BUTTON_LEFT
    e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
    e.position = at
    e.global_position = at
    e.pressed = down
    root.push_input(e, true)

func _move(at: Vector2, held: bool = false) -> void:
    var e := InputEventMouseMotion.new()
    e.position = at
    e.global_position = at
    e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
    root.push_input(e, true)

func _tap(at: Vector2) -> void:
    _move(at)
    _button(at, true)
    _button(at, false)
    await process_frame

func _press(code: Key) -> void:
    for down in [true, false]:
        var e := InputEventKey.new()
        e.keycode = code
        e.physical_keycode = code
        e.pressed = down
        root.push_input(e, true)
    await process_frame

func _hit(id: String) -> void:
    var button := node(id)
    if not verify(is_instance_valid(button) and button.is_visible_in_tree(), "reachable "+id): return
    var at := button.get_global_transform() * (button.size * .5)
    verify(Rect2(0,0,1600,900).has_point(at), id+" stays inside view")
    await _tap(at)

func _wait_print(token: String) -> bool:
    var deadline := Time.get_ticks_msec() + 12000
    while Time.get_ticks_msec() < deadline:
        var page = node("ScenicStrips")
        if page and page.is_visible_in_tree() and page.print_data and page.print_data.token == token:
            await settle(.28)
            return verify(page.pictures.size() == 4, "original street has four hours")
        await process_frame
    return verify(false, "missing foldout "+token)

func _receipt(token: String) -> void:
    var overlay: Control = host._overlay(false, 0.0)
    overlay.name = "DeliveryAcknowledgement"
    var receipt := Receipt.new()
    overlay.add_child(receipt)
    receipt.size = Vector2(1600,900)
    receipt.configure(host, host.campaign.journey.delivery_record(token))
    receipt.acknowledged.connect(func(): kept += 1)
    await settle(.41)

func _at(page: Control, slot: int) -> Vector2:
    return page.get_global_transform() * Vector2((slot+.5) * page.size.x / page.print_data.order.size(), 320)

func _solve(page, day: int) -> void:
    var data = page.print_data
    var moves := 0
    while not data.whole() and moves < 10:
        var runs: Array = data.groups()
        var a: int = runs[0].size() if runs[0][0] == 0 else 0
        var b: int = data.order.find(a)
        if english and moves == 0 and day != 2 and data.edition == 0:
            a = OPENINGS[day-1][0]
            b = OPENINGS[day-1][1]
        var source := _at(page, a)
        var dest := _at(page, b)
        if day == 2 or (english and moves == 0 and data.edition == 0):
            await _tap(source)
            await _tap(dest)
        elif day == 3:
            page.grab_focus()
            await _press(KEY_HOME)
            for i in data.group_at(a): await _press(KEY_RIGHT)
            await _press(KEY_SPACE)
            for i in data.group_at(b)-data.group_at(a): await _press(KEY_RIGHT)
            await _press(KEY_ENTER)
        else:
            _move(source)
            _button(source, true)
            _move(source.lerp(dest, .39), true)
            if day == 1 and moves == 0:
                await settle(.1)
                await shot("lift")
            _move(dest, true)
            _button(dest, false)
        await settle(.22)
        verify(data.groups().size() <= runs.size(), "no matched seam broken")
        moves += 1
    verify(data.whole() and node("FoldoutShuffle").visible, "assembled day "+str(day))
    print("FOLDOUT moves day ",day, " ",moves)

func _day(day: int) -> void:
    var j = host.campaign.journey
    var token: String = host.campaign.ROUND_POSTMARKS[day-1]
    var id := token.get_slice(":", 0)
    var index := token.get_slice(":", 1)
    if round_directory.is_empty():
        j.state.day = day
        var event: Dictionary = j.state.events[id]
        event.step = int(index) + 1
        event.done = event.step == j.event(id).steps.size()
        event.choices[index] = {}
    else:
        var saved := round_directory.path_join("signed-"+id+".json")
        var prior: Variant = j.state.get("scenic_foldouts")
        if not verify(FileAccess.file_exists(saved) and DirAccess.copy_absolute(saved, ProjectSettings.globalize_path(j.path)) == OK, "copy QA round "+id): return
        if not verify(j.load_journey() and int(j.state.day) == day,"read unmodified checkpoint"): return
        if prior is Dictionary: j.state.scenic_foldouts = prior
        if not verify(j.save() and host.campaign.resume(), "return to actual delivery street"): return
        await wait_ready()
        print("FOLDOUT checkpoint ", day," ",host.view," ",j.state.location)
    # Use the same clock reconciliation as Continue, also on a synthetic
    # fixture with fewer previous events than a real round.
    verify(j.save() and j.load_journey() and not j.delivery_record(token).is_empty(), "signed event "+token)
    var original: Dictionary = j.state.events.duplicate(true)
    var time: int = j.state.minute
    var old_kept := kept
    await _receipt(token)
    if day == 1:
        await _hit("DeliveryContinue")
        verify(kept == old_kept+1 and not j.state.has("scenic_foldouts"), "rushing past adds no click or progress")
        old_kept = kept
        await _receipt(token)
    if day in [1,5]: await shot("receipt-"+str(day))
    var pocket = node("FoldoutPocket")
    var caption := node("FoldoutPocketCaption")
    print("POCKET ",pocket.get_global_rect()," ",caption.get_global_rect()," local=",caption.position," ",caption.size)
    verify(Rect2(Vector2.ZERO,pocket.size).encloses(caption.get_rect()), "foldout title stays on its paper")
    if day == 1:
        var tab_center: Vector2 = pocket.get_global_transform() * (pocket.size * .5)
        var pull := tab_center - Vector2(128,8)
        _button(tab_center,true)
        _move(pull,true)
        await settle(.12)
        await shot("pull")
        verify(pocket.position.x < pocket.home.x-48, "the paper comes out under a finger")
        await _press(KEY_ESCAPE)
        _button(pull,false)
        await settle(.22)
        verify(not node("ReceiptFoldout") and not pocket.holding and kept == old_kept, "put back mid pull")
        _button(tab_center,true)
        _move(pull,true)
        pocket.notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
        _button(pull,false)
        await settle(.2)
        verify(not node("ReceiptFoldout") and not pocket.holding, "focus loss releases the paper")
        _button(tab_center,true)
        _move(pull,true)
        await settle(.1)
        _button(pull,false)
    elif day == 3:
        pocket.grab_focus()
        await _press(KEY_ENTER)
    else:
        await _hit("FoldoutPocket")
    if not await _wait_print(token): return
    var page = node("ScenicStrips")
    await shot("deal-"+str(day))
    verify(node("DeliveryContinue").is_visible_in_tree() == false, "no click through the new paper")
    var baseline: Array = page.print_data.order.duplicate()
    if day == 1:
        var source := _at(page, 1)
        var dest := _at(page, 2)
        _button(source, true)
        _move(dest, true)
        page.notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
        _button(dest, false)
        verify(page.print_data.order == baseline and page.down < 0, "focus loss drops no strip")
        _button(source,true)
        _move(Vector2(905,855), true)
        _button(Vector2(905,855),false)
        verify(page.print_data.order == baseline and page.down < 0, "outside drop is recoverable")
        await _tap(source)
        await _press(KEY_ESCAPE)
        verify(page.picked == -1 and page.visible and kept == old_kept, "escape puts just the held strip back")
    if day == 2:
        await _tap(_at(page, OPENINGS[1][0] if english else 0))
        await _tap(_at(page, OPENINGS[1][1] if english else 1))
        var partial: Array = page.print_data.order.duplicate()
        verify(host._prepare_quit(), "window close checkpoint for a partial puzzle")
        var fresh := Journey.new()
        fresh.path = j.path
        verify(fresh.load_journey() and fresh.state.has("scenic_foldouts") and Strips.new(token, fresh.state.scenic_foldouts[token]).order == partial, "system quit retains the last drop")
        await _hit("FoldoutReturn")
        await settle(.22)
        verify(j.load_journey(), "reload mid-puzzle")
        await _hit("FoldoutPocket")
        if not await _wait_print(token): return
        page = node("ScenicStrips")
        verify(partial != baseline and page.print_data.order == partial, "exact partial order survives")
    var heard := notes.size()
    await _solve(page, day)
    if not errors.is_empty(): return
    if day == 1:
        await settle(.83)
        await shot("evening")
    await settle(1.86)
    var expected: Array = Strips.PRINTS[token][5].map(func(value):return str(value))
    verify(page.print_data.light > 2.98 and notes.size()-heard >= expected.size() and notes.slice(-expected.size()) == expected, "lights and final phrase "+str(notes.slice(heard)))
    await shot("dark-"+str(day))
    await _press(KEY_LEFT)
    verify(page.print_data.light >= 1.99 and page.print_data.light < 3.0, "first arrow steps back from actual night")
    var left: Vector2 = page.get_global_transform() * Vector2(1,252)
    var right: Vector2 = page.get_global_transform() * Vector2(1151,252)
    _button(right, true)
    for i in range(1,11):
        _move(right.lerp(left, i*.1), true)
        await process_frame
    _button(left,false)
    verify(page.print_data.light < .02, "reverse all the way to dawn")
    if day == 1: await shot("dawn")
    await _tap(left.lerp(right,.61))
    var saved_light: float = page.print_data.light
    if day == 5:
        await _hit("FoldoutShuffle")
        verify(not page.print_data.whole() and page.print_data.order != baseline, "replay uses another order")
        var shuffled: Array = page.print_data.order.duplicate()
        await _hit("FoldoutShuffle")
        verify(page.print_data.whole() and is_equal_approx(saved_light, page.print_data.light), "restore the original light after accidental shuffle")
        await _hit("FoldoutShuffle")
        verify(shuffled != page.print_data.order, "restoring can deal a different cut")
        await _hit("FoldoutReturn")
        await settle(.22)
        await _hit("FoldoutPocket")
        if not await _wait_print(token): return
        page = node("ScenicStrips")
        verify(page.print_data.whole() and is_equal_approx(saved_light, page.print_data.light), "unfinished replay never replaces the completed picture")
        await _hit("FoldoutShuffle")
        await _solve(page, day)
        await _tap(left.lerp(right,.61))
        saved_light = page.print_data.light
    await _press(KEY_ESCAPE)
    await settle(.24)
    verify(not node("ReceiptFoldout") and node("DeliveryContinue").is_visible_in_tree() and kept == old_kept, "returns to same receipt without signing twice")
    verify(is_equal_approx(pocket.preview.item.light, saved_light), "receipt miniature retains the exact hour")
    if day == 1: await shot("kept")
    var cold := Journey.new()
    cold.path = j.path
    verify(cold.load_journey() and cold.state.has("scenic_foldouts"), "read back folded paper")
    if not errors.is_empty(): return
    var restored := Strips.new(token, cold.state.scenic_foldouts[token])
    verify(restored.whole() and is_equal_approx(restored.light, saved_light), "keeps the hour chosen by hand")
    verify(original == j.state.events, "mail, people untouched")
    verify(time == j.state.minute, "clock unchanged from "+str(time)+" to "+str(j.state.minute))
    await _hit("DeliveryContinue")
    verify(kept == old_kept+1, "one acknowledgement")
    host._close()
    await process_frame
    print("FOLDOUT day=",day," checks=",checks," failures=",errors.size())

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if not "--final-save=user://qa/probe.json" in args:
        quit(2)
        return
    if "--qa-foldout-flow" in args:
        follow_deliveries = true
        english = "--english" in args
        await super.run()
        return
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english = "--english" in args
    for arg in args:
        if arg.begins_with("--qa-round-dir="): round_directory = arg.trim_prefix("--qa-round-dir=")
    root.size = Vector2i(1280,720) if english else Vector2i(960,540)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.core.save_path = "user://qa/core.json"
    host.campaign.journey.path = "user://qa/journey.json"
    host.preferences.path = "user://qa/prefs.json"
    host.preferences.values.language = "en" if english else "zh"
    host.core.new_game()
    verify(host.campaign.journey.new_journey(),"isolated journey")
    host.sound.set_muted(false)
    host.sound.cue_played.connect(func(kind: String, note: String):
        if kind == "foldout": notes.append(note))
    host._post_office_room()
    await settle(.46)
    host.campaign.show_mail_records()
    await settle(.32)
    verify(not node("FoldoutPocket"), "no unsigned pictures")
    host._close()
    await process_frame
    for day in range(1,6):
        await _day(day)
        if not errors.is_empty(): break
    if errors.is_empty():
        host.campaign.show_mail_records()
        await settle(.48)
        await shot("records")
        await _hit("FoldoutPocket")
        if await _wait_print("music_home:2"):
            await _hit("FoldoutPrevious")
            if await _wait_print("radio:3"):
                await _hit("FoldoutPrevious")
                await _hit("FoldoutPrevious")
                await _hit("FoldoutPrevious")
                if not await _wait_print("mayor:4"):
                    print(errors)
                    quit(1)
                    return
                verify(node("ScenicStrips").print_data.whole(), "fast flip lands on first finished picture")
                await _hit("FoldoutPrevious")
                if await _wait_print("music_home:2"):
                    await shot("collection")
                    await _hit("FoldoutReturn")
                    await settle(.24)
                    verify(node("CampaignJournalText").is_visible_in_tree(), "notes remain reachable")
                    await _press(KEY_ESCAPE)
                    await settle(.4)
                    verify(not is_instance_valid(host.modal), "clean exit to the post office")
    print("FOLDOUT end ", checks," failures=",errors, " notes=", notes.size())
    if is_instance_valid(host._street_road): host._street_road.field_sound.shutdown()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

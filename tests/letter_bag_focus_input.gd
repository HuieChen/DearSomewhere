extends "res://tests/authorised_envelope_input.gd"
## Exercise every row in a deliberately crowded satchel, then reopen Grandma’s mail.

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1600,900) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path="user://qa/pocket/prefs.json"
    host.preferences.set_value("language","en" if en else "zh")
    host.core.save_path="user://qa/pocket/world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/pocket/journey.json"
    j.new_journey()
    j.state.day=5
    j.state.intro_seen=true
    j.state.evidence.notebook="kept"
    j.state.evidence.attic_key="kept"
    j.state.flags.last_letter_place="bag"
    j.state.events.last_letter.done=true
    j.state.briefings={"5":true}
    j.state.selected="cat_letter"
    for id in ["food_application","visible","solmere","war_letter","cat_letter","old_quarrel","offer","mayor","blank","rae"]:
        var event:Dictionary=j.event(id)
        j.state.events[id].done=false
        for dep in event.get("after",[]):j.state.events[dep].done=true
        j.state.events[id].collected=true
    host.campaign._build_loft()
    await wait_ready()
    await key(KEY_B)
    await settle(.35)
    var pocket:=node("BagItemScroll") as ScrollContainer
    var order:Array=range(host._bag_slots.size())
    order.reverse()
    order.append_array(range(host._bag_slots.size()))
    for idx:int in order:
        var target:Button=host._bag_slots[idx]
        target.grab_focus()
        await process_frame
        await process_frame
        await process_frame
        verify(pocket.get_global_rect().grow(1).encloses(target.get_global_rect()),"full focused row in the pocket "+str(idx))
        verify(host._bag_selected_index==idx,"current entry follows the actual row "+str(idx))
    var item:=node("BagKept_last_letter")
    if not verify(item!=null,"grandmother's last letter is present"):
        quit(1)
        return
    item.grab_focus()
    pocket.ensure_control_visible(item)
    await settle(.22)
    verify(pocket.get_global_rect().grow(1).encloses(item.get_global_rect()),"repeated focus request leaves the letter visible")
    await shot("last-letter-in-full-bag")
    await click("BagKept_last_letter")
    await shot("last-letter-in-hand")
    var pull=node("DrawOutLetter")
    verify(pull!=null and not pull.opened,"receive the actual sealed letter from a full bag")
    print("POCKET checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)


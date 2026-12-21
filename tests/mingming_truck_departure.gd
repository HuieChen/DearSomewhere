extends "res://tests/mingming_street_input.gd"

func _measure() -> void:
    var journey = host.campaign.journey
    var chef = road.world.get_node("Resident_chef")
    host.preferences.values.text_speed = "instant"
    _stand_at(12000.0)
    await settle(.2)
    var before := _pose()
    await shot("chef-cue")
    var cue:Control=chef.bubble
    var shared:Control=road.world.get_node_or_null("CampaignInteract") as Control
    if is_instance_valid(shared) and shared.is_visible_in_tree():
        verify(not cue.is_visible_in_tree(), "Xianyu has a single visible cue")
        cue=shared
    if not verify(cue.is_visible_in_tree(), "Xianyu at the truck"):return
    await click_at(cue.get_global_rect().get_center())
    await settle(.45)
    verify(is_instance_valid(node("AdvanceDialogue")), "clicked the chef's bubble")
    await shot("chef-conversation")
    for page in 18:
        if journey.token() != "recipe:0" or not is_instance_valid(host.modal): break
        await key(KEY_SPACE)
        await settle(.35)
    await wait_ready()
    verify(journey.token() == "recipe:3" and node("CampaignConversation") != null, "Xianyu continues without a second click at the hatch")
    verify(not journey.state.evidence.has("food_truck_photo"), "the photo is still with Xianyu")
    await shot("chef-photo-talk")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(not is_instance_valid(host.modal) and journey.token() == "recipe:3", "Anne can walk away before accepting the print")
    verify(before == _pose(), "no drifting out after the chef's last sentence")
    await shot("chef-after")
    print("TRUCK after conversation ", journey.token()," start=",before[0]," now=",ming.foot)
    if not errors.is_empty():return
    var snapshots := 0
    var transitions := 0
    var unexpected := 0
    var last: Vector2 = ming.foot
    host.walker.walk_to(Vector2(10350,872))
    for frame in 510:
        await process_frame
        snapshots += 1
        if ming.foot != last:
            transitions += 1
            if ming.foot != GROCERY: unexpected += 1
            if root.get_visible_rect().intersects(ming.portrait.get_global_rect()): unexpected += 1
            var old_rect:Rect2=ming.portrait.get_global_rect()
            old_rect.position+=last-ming.foot
            if root.get_visible_rect().intersects(old_rect): unexpected += 1
            last=ming.foot
        if host.walker.foot.x < 10400.0:break
    await settle(.3)
    print("MARKET continuous input frames=",snapshots, " Anne=",host.walker.foot, " changes=",transitions," unexpected=",unexpected)
    verify(transitions==1 and unexpected==0, "one off-camera move on the way to market")
    await shot("walk-away")
    _stand_at(MARKET_X)
    _recipe(0)
    await settle(.3)
    verify(ming.foot == TRUCK, "the earlier scene restores the grocer")

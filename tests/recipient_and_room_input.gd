extends "res://tests/round_guidance_input.gd"
## Two places where the visible person or bare wood, not a caption,
## should receive the pointer. Independent of the live five-day save.

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/recipient-and-room.json"
    host.core.save_path="user://qa/recipient-and-room-world.json"
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    setup_step("war_letter",2)
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    await settle(.6)
    var guest:=node("ChessResident")
    c.open_current()
    await settle(.6)
    var hand:=node("PresentEnvelope")
    var destination:=node("OfferToResident")
    if verify(guest!=null and hand!=null and destination!=null,"Arthur waits at the chess table"):
        var tip:Vector2=guest.get_global_transform_with_canvas()*(guest.size*Vector2(.50,.34))
        var at:Vector2=destination.get_global_transform_with_canvas().affine_inverse()*tip
        verify(destination.portrait_hit.has_point(at),"the visible face is inside the receiving target")
        await shot("arthur")
        var accepted:=[0]
        destination.received.connect(func(_letter):accepted[0]+=1)
        await slide_on_desk(hand.get_global_rect().get_center(),tip)
        await settle(.38)
        verify(accepted[0]==1 and not j.state.events.war_letter.done,"one physical handoff with the conversation still to hear")
    host._close()
    await settle(.45)
    j.state=fresh.duplicate(true)
    j.state.day=4
    host.core.state.day=4
    j.state.evidence.attic_key=true
    j.state.briefings={"4":true}
    for event:Dictionary in j.catalog.events:
        if int(event.day)<=4:
            j.state.events[event.id].done=true
            j.state.events[event.id].step=event.steps.size()
    j.state.attic["4"]=[0]
    c._build_loft()
    await settle(1.35)
    var gap:=node("AtticObject_1")
    if verify(gap!=null and gap.hint>.3,"the next glint is beside the photograph"):
        await shot("beside-rae")
        var light:Vector2=gap.get_global_transform_with_canvas()*gap.cue.position
        var motion:=InputEventMouseMotion.new()
        motion.position=root.get_final_transform()*(gap.get_global_transform_with_canvas()*(gap.size-Vector2(6,6)))
        motion.global_position=motion.position
        Input.parse_input_event(motion)
        await settle(.1)
        verify(root.gui_get_hovered_control()==gap,"the wood still has a margin for an imprecise click")
        await click_at(light)
        await settle(.45)
        verify(node("LoftObjectView")!=null and node("AtticReflection")!=null,"the glint opens the thought rather than a different letter")
        if node("LoftObjectView")!=null:
            await click("SheetAction_0")
            await settle(1.15)
            verify(j.next_evening_object()<0 and node("CampaignSleep").hint>.2,"putting the memory away leads back to bed")
    print("RECIPIENT_ROOM ",checks," failures ",errors.size()," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

extends "res://tests/five_day_playthrough.gd"

func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.title = "Dear Somewhere · Postal continuity QA"
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(1280,720) if english else Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    var contacts:Array[String] = []
    host.sound.cue_played.connect(func(kind:String,sample:String):
        if kind in ["letter_wood","snap"]:contacts.append(sample.get_file()))
    host.preferences.path = evidence.path_join("preferences.json")
    host.preferences.values.language = "en" if english else "zh"
    var journey = host.campaign.journey
    journey.path = evidence.path_join("campaign.json")
    verify(journey.new_journey(),"created test journey")
    journey.state.intro_seen = true
    journey.state.events.offer.collected = true
    host._post_office_room(1)
    await wait_ready()
    # A pre-existing diary may contain Anne's private letters. The postal register
    # filters those entries at display time, preserving the original journey.
    for id:String in host.campaign.State.PERSONAL_LETTERS:
        journey.state.journal.append({"id":id,"day":1,"title":"private-envelope","text":"private-page"})
    host.campaign.show_mail_records()
    var ledger:String=node("CampaignJournalText").text
    verify(not ledger.contains("private-") and not ledger.contains(journey.event("grandmother").title_en),"private letters stay out of delivery records")
    verify(journey.state.journal.size()==host.campaign.State.PERSONAL_LETTERS.size(),"reading the register preserves the saved diary")
    await key(KEY_ESCAPE)
    await key(KEY_T)
    if await click("FindMail_offer"):
        verify(host._bag_entries[host._bag_selected_index].id=="offer","task slip highlights the named envelope")
        verify(host._bag_slots[host._bag_selected_index].has_focus(),"keyboard follows the named envelope")
        await key(KEY_ENTER)
        verify(node("InspectedMailExterior")!=null,"a collected letter can be examined before its delivery unlocks")
        verify(journey.current_id()=="grandmother","looking at the outside keeps the current delivery")
        await shot("held-envelope")
        await key(KEY_ESCAPE)
        verify(host.modal.name=="CampaignSatchel" and host._bag_entries[host._bag_selected_index].id=="offer","returns to the same envelope")
    host._close()
    for job in ["portfolio","dog_gift"]:
        var story:Dictionary = journey.event(job)
        journey.state.day = story.day
        for dependency in story.get("after",[]):
            journey.state.events[dependency].done = true
            journey.state.events[dependency].step = journey.event(dependency).steps.size()
        journey.state.selected = job
        journey.state.events[job].collected = true
        journey.state.events[job].step = 1 if job=="portfolio" else 2
        host.campaign.open_current()
        await settle(.4)
        var paper = host.modal
        var first:Dictionary = journey.current_step().items[0]
        var piece := node("Pack_"+str(first.id))
        if not verify(piece!=null,"opened the "+job+" packing table"):break
        verify(paper.title_label.get_global_rect().end.y <= piece.get_global_rect().position.y,"title sits above the loose pieces")
        var grip := piece.size*Vector2(.26,.38)
        var start := piece.get_global_transform_with_canvas()*grip
        var col:=1 # Both boxes have a left liner.
        var cell:Vector2 = paper.area.get_global_transform_with_canvas()*(paper.grid_origin+grip+Vector2(4+col*paper.cell_size,3))
        if job=="dog_gift":await shot("dog_gift-before")
        await drag_object(start,cell)
        verify(paper.answer.positions.get(first.id)==[col,0,false],"mouse release fits the object in the box")
        await shot(job+"-fitted")
        piece=node("Pack_"+str(first.id))
        var loose:Vector2 = paper.area.get_global_transform_with_canvas()*Vector2(118,180)
        await drag_object(piece.get_global_transform_with_canvas()*grip,loose)
        verify(paper.answer.positions.get(first.id)==[-1,-1,false],"lift the packed object back out by its artwork")
        if job=="dog_gift":await shot("dog_gift-lifted")
        piece=node("Pack_"+str(first.id))
        piece.grab_focus()
        await key(KEY_ENTER)
        if col:await key(KEY_RIGHT)
        var guide = node("PackingFootprint")
        verify(guide.visible and guide.size==Vector2(first.w,first.h)*paper.cell_size,"preview covers the whole object")
        verify(guide.blocked.is_empty(),"clear cells accept the object")
        await key(KEY_ENTER)
        var placed:Dictionary = paper.answer.positions.duplicate(true)
        verify(placed.get(first.id)==[col,0,false],"accepted position saved")
        var contact_count := contacts.size()
        await key(KEY_ENTER)
        verify(contacts.size()==contact_count,"remaining on the same cells makes no new contact sound")
        var second:Dictionary = journey.current_step().items[1]
        node("Pack_"+str(second.id)).grab_focus()
        await key(KEY_ENTER)
        guide=node("PackingFootprint")
        verify(not guide.blocked.is_empty(),"occupied cells are marked")
        await shot(job+"-overlap")
        await key(KEY_ENTER)
        verify(paper.answer.positions==placed,"rejected overlap leaves previous placement intact")
        verify(not node("PackingFootprint").blocked.is_empty() and paper.notice.text.is_empty(),"the caught cells remain visible without interrupting packing")
        for i in int(journey.current_step().columns)-1:await key(KEY_RIGHT)
        guide=node("PackingFootprint")
        verify(guide.visible and not guide.blocked.is_empty(),"overhang is marked before committing")
        await shot(job+"-overhang")
        if job=="dog_gift":
            node("Pack_frame").grab_focus()
            await key(KEY_ENTER)
            await key(KEY_RIGHT)
            await key(KEY_DOWN)
            await key(KEY_ENTER)
            verify(contacts.back()=="wood_piece.wav","the fitted frame makes a wooden contact")
            placed=paper.answer.positions.duplicate(true)
        paper.request_close()
        await settle(.3)
        if verify(journey.load_journey(),"valid journey reloads from disk"):
            var saved:Dictionary = journey.work(job).answer.positions
            var pos:Array = saved.get(first.id,[])
            verify(saved.size()==placed.size() and pos.size()==3 and int(pos[0])==col and int(pos[1])==0 and pos[2]==false and not saved.has(second.id),"reloading restores only committed placements")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("POSTAL_CONTINUITY checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)

func drag_object(start:Vector2,finish:Vector2)->void:
    var previous:=start
    for i in 13:
        var at:=start.lerp(finish,float(i)/12)
        var point:=root.get_final_transform()*at
        var motion:=InputEventMouseMotion.new()
        motion.position=point
        motion.global_position=point
        motion.relative=root.get_final_transform().basis_xform(at-previous)
        motion.button_mask=MOUSE_BUTTON_MASK_LEFT if i>0 else 0
        Input.parse_input_event(motion)
        Input.flush_buffered_events()
        await process_frame
        if i==0 or i==12:
            var click:=InputEventMouseButton.new()
            click.position=point
            click.global_position=point
            click.button_index=MOUSE_BUTTON_LEFT
            click.pressed=i==0
            click.button_mask=MOUSE_BUTTON_MASK_LEFT if click.pressed else 0
            Input.parse_input_event(click)
            Input.flush_buffered_events()
            await process_frame
        previous=at
    await settle(.24)

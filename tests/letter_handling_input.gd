extends "res://tests/five_day_playthrough.gd"

func run() -> void:
    root.unfocusable=true
    var english := "--qa-language=en" in OS.get_cmdline_user_args()
    root.size = Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size = Vector2i(1600,900)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.preferences.values.language = "en" if english else "zh"
    var campaign = host.campaign
    var state = campaign.journey
    state.path = "user://desk/letter.json"
    state.new_journey()
    const Paper=preload("res://scripts/campaign/campaign_paper.gd")
    var seal:Dictionary=state.event("old_quarrel").steps[6]
    verify(Paper.sequence_actions("old_quarrel:6",seal,{"actions":["折回信纸"]}).is_empty(),"a retired fold cannot skip inserting the letter")
    verify(Paper.sequence_actions("old_quarrel:6",seal,{"actions":["折回信纸","放回原信封"]})==["放回原信封"],"an old insert now goes straight to the flap")
    verify(campaign._resident_after_work("bookseller").is_empty(),"Maya does not remember unsent mail")
    state.state.events.maya_private.done = true
    verify(campaign._resident_after_work("bookseller").size()==3,"Maya has a life after the private letter")
    state.state.day = 5
    state.state.minute = 1195
    state.state.events.last_letter.done = true
    verify(campaign.resident_present("bookseller"),"Maya can still be visited after the last personal letter")
    # Presence above uses a hypothetical fifth evening. Do not persist
    # those incomplete events in the separate fourth-day dispatch check.
    state.new_journey()
    state.state.intro_seen=true
    state.state.briefings={"4":true}
    host._post_office_room(1)
    state.state.day = 4
    state.state.selected = "maya_private"
    state.state.events.maya_private.collected = true
    state.state.events.maya_private.step = 1
    var paper: Control = _desk()
    verify(not paper.finish_button.visible,"no extra confirmation on the counter")
    await click("SequenceTarget")
    verify(paper.answer.get("actions",[]).is_empty(),"touching an empty target does nothing")
    await _drag_to(Vector2(100,810))
    verify(paper.answer.get("actions",[]).is_empty(),"letting go outside returns the paper")
    await _drag_to(node("SequenceTarget").get_global_rect().get_center())
    verify(paper.answer.get("actions",[]).size()==1,"folding the original crease advances once")
    await key(KEY_ESCAPE)
    paper = _desk()
    verify(paper.answer.get("actions",[]).size()==1,"the same fold survives closing the desk")
    var hand: Control = node("LetterHandling")
    verify(hand.find_children("*","RichTextLabel",true,false).is_empty(),"Maya's private words stay inside")
    var front:=hand.get_node("EnvelopeFront") as Control
    verify(hand.inserting and front!=null and front.clip_contents and is_equal_approx(front.position.y,hand.envelope_mouth.y) and front.get_index()>hand.from_piece.get_index(),"the open front clips the inserted paper at the mouth")
    verify(hand.find_children("*","Label",true,false).size()==1 and node("PrivateOutside")!=null and node("DrawOutLetter")==null,"the crane pocket shows only the outside of Maya's letter")
    verify(hand.from_piece.get_theme_stylebox("focus") is StyleBoxEmpty,"the paper leaves no focus line on the desk")
    var printed_paper: Rect2 = hand._insert_paper_bounds(true)
    var proportion: float = printed_paper.size.x / hand.to_piece.size.x
    verify(proportion >= .80 and proportion <= .96,"the folded paper nearly spans the envelope and fits inside")
    await shot("maya_folded")
    node("SequenceAction").grab_focus()
    await key(KEY_ENTER)
    verify(root.gui_get_focus_owner()==node("SequenceTarget"),"keyboard pickup brings the second handhold into focus")
    await key(KEY_ENTER)
    await _wait_for_step(2)
    if not verify(paper.answer.get("actions",[]).size()==2 and node("LetterHandling").crease,"keyboard inserts the folded sheet"):
        quit(1)
        return
    await click("SequenceAction")
    verify(node("LetterHandling").held,"pick up only the flap once the insert has been saved")
    await click("SequenceTarget")
    await _wait_for_step(3)
    if not verify(paper.answer.get("actions",[]).size()==3 and node("LetterHandling").postage,"the flap closes before the stamp is picked up"):
        await shot("maya-flap-stuck")
        quit(1)
        return
    await shot("maya_postage")
    await _drag_to(node("SequenceTarget").get_global_rect().get_center())
    await _wait_for_step(4)
    var ready:=node("LetterHandling")
    if not verify(ready!=null and ready.dispatching and not state.state.events.maya_private.done and state.token()=="maya_private:1","adding the stamp leaves the letter ready to post"):
        quit(1)
        return
    await shot("maya_ready")
    await _drag_to(node("SequenceTarget").get_global_rect().get_center(),ready)
    var deadline:=Time.get_ticks_msec()+2200
    while not state.state.events.maya_private.done and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(state.state.events.maya_private.done and state.state.events.maya_private.choices.get("1",{}).get("dispatched",false),"placing the stamped letter in the outbox sends it")
    var reader=state.get_script().new()
    reader.path=state.path
    verify(reader.load_journey() and reader.state.events.maya_private.choices.get("1",{}).get("dispatched",false),"the outgoing letter stays dispatched on disk")
    await wait_ready()
    host._close()
    var younger: Dictionary = state.event("future_self")
    state.state.day = younger.day
    state.state.selected = "future_self"
    for dependency: String in younger.get("after", []):
        state.state.events[dependency].done = true
    campaign._build_loft()
    var work_step := -1
    for index: int in younger.steps.size():
        if younger.steps[index].get("kind") == "sequence":
            work_step = index
            break
    verify(work_step >= 0,"the set of letters to a younger self contains an insert step")
    state.state.events.future_self.collected = true
    state.state.events.future_self.step = work_step
    paper = _desk()
    for i in 2:
        hand=node("LetterHandling")
        if not verify(hand!=null and hand.inserting and hand.packing_step==i,"each envelope step takes a separate letter"):
            quit(1)
            return
        verify(node("LetterPeriod")!=null and node("LetterPeriod").get_parent()==hand.moving_art,"the date travels with the letter")
        await click("SequenceAction")
        await click("SequenceTarget")
        await _wait_for_step(i+1)
    hand = node("LetterHandling")
    if not verify(is_instance_valid(hand) and hand.inserting and is_instance_valid(hand.reusable_envelope) and hand.reusable_envelope.face.get_meta("authored_role") == "ordinary_closed","the final insert uses the supplied ordinary envelope"):
        quit(1)
        return
    await shot("younger_self_insert")
    await click("SequenceAction")
    verify(hand.reusable_envelope.fold_position > .9,"picking up the paper lifts the original triangular flap")
    await shot("younger_self_held")
    var room:float=hand.envelope_bounds.end.y-hand.envelope_mouth.y
    verify(hand.insert_bounds.size.y+6<room,"a seated letter cannot protrude through the bottom seam")
    await click("SequenceTarget")
    await wait_ready()
    verify(state.token() != "future_self:%d" % work_step or state.state.events.future_self.done,"placing the paper into the opening advances the story")
    host._close()
    host._post_office_room(1)
    state.state.selected="radio"
    state.state.day=4
    state.state.events.radio.collected=true
    state.state.events.radio.step=2
    paper=_desk()
    await settle(.45)
    await click("Choice_wa17")
    verify(state.token()=="radio:2","lifting a parcel does not claim it")
    await click("PickupBag")
    verify(state.token()=="radio:2" and node("Choice_wa17")!=null and not node("Choice_wa17").disabled,"a wrong shelf address leaves the parcel retrievable")
    await shot("radio_shelf")
    await click("Choice_wb17")
    await click("PickupBag")
    verify(state.token()=="radio:3","the correct parcel is ready to return to Arthur")
    host._close()
    state.state.day=1
    state.state.selected="portfolio"
    state.state.events.portfolio.collected=true
    state.state.events.portfolio.step=1
    paper=_desk()
    node("Pack_cv").grab_focus()
    await key(KEY_ENTER)
    verify(root.gui_get_focus_owner()==node("PackingBox"),"keyboard pickup moves focus to the box floor")
    await key(KEY_RIGHT)
    await key(KEY_ENTER)
    verify(paper.answer.positions.get("cv",[])==[1,0,false],"a keyboard-only player can place the first item")
    await check_personal_sheet(state)
    print("LETTER_HANDLING ",checks," checks / ",errors.size()," failures")
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

func check_personal_sheet(state) -> void:
    host._close()
    state.state.day=5
    state.state.selected="somewhere"
    var progress:Dictionary=state.state.events.somewhere
    progress.collected=true
    progress.step=1
    progress.choices["0"]={"text":"Dear Somewhere","recipient":"外婆"}
    var paper:=_desk()
    await settle()
    verify(node("Authored_thanks_sheet")!=null,"Anne starts with the one paper she wrote on")
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.3)
    var folding:=node("LetterHandling")
    if not verify(folding!=null and folding.inserting,"folded personal paper moves to the envelope"):return
    verify(folding.find_children("Authored_thanks_sheet","Control",true,false).size()==1,"only the carried sheet is drawn during insertion")
    verify(folding.find_child("Authored_collage_open",true,false)==null,"the pocket uses the empty art without the extra paper")
    await shot("anne-single-sheet-before-insert")
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.55)
    folding=node("LetterHandling")
    if not verify(folding!=null and folding.crease and paper.answer.actions.size()==2,"seal stage follows the single insert"):return
    verify(folding.find_child("Authored_collage_open",true,false)==null and folding.find_child("Authored_collage_empty",true,false)!=null,"no extra facsimile pages appear before sealing")
    var flap_y:float=folding.fold_line
    await click("SequenceAction")
    verify(folding.fold_clip!=null and is_equal_approx(folding.fold_clip.pivot_offset.y,flap_y),"the envelope bends at its actual mouth")
    await shot("anne-envelope-hinge")
    await click("SequenceTarget")
    await settle(.30)
    verify(paper.answer.actions.size()==3,"the same paper remains sealed")

func _desk() -> Control:
    var journey=host.campaign.journey
    for prerequisite in journey.event(journey.state.selected).get("after",[]):
        journey.state.events[prerequisite].step=journey.event(prerequisite).steps.size()
        journey.state.events[prerequisite].done=true
    var page := preload("res://scripts/campaign/campaign_paper.gd").new()
    host.modal = page
    host.add_child(page)
    page.size = Vector2(1600,900)
    page.configure(host.campaign,host.campaign.journey.current_step())
    return page

func _wait_for_step(expected:int)->void:
    # answer.actions is updated before the async write. The old hand is still
    # on screen and locked until the verified checkpoint installs its successor.
    var until:=Time.get_ticks_msec()+3500
    while Time.get_ticks_msec()<until:
        var current:=node("LetterHandling")
        if is_instance_valid(current) and current.packing_step==expected and not current.committing:
            return
        await process_frame
    verify(false,"new handle ready for step "+str(expected))

func _drag_to(destination: Vector2, posting:Control=null) -> void:
    var source: Vector2 = root.get_final_transform()*node("SequenceAction").get_global_rect().get_center()
    var end := root.get_final_transform()*destination
    var press := InputEventMouseButton.new()
    press.position = source
    press.global_position = source
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    Input.parse_input_event(press)
    await process_frame
    var motion := InputEventMouseMotion.new()
    motion.position = end
    motion.global_position = end
    motion.button_mask = MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(motion)
    await process_frame
    var release := InputEventMouseButton.new()
    release.position = end
    release.global_position = end
    release.button_index = MOUSE_BUTTON_LEFT
    Input.parse_input_event(release)
    if posting!=null:
        var until:=Time.get_ticks_msec()+650
        while is_instance_valid(posting) and not posting.from_piece.clip_contents and Time.get_ticks_msec()<until:
            await process_frame
        if verify(is_instance_valid(posting) and posting.from_piece.clip_contents,"the wooden lip hides the insert"):
            var art:Control=posting.moving_art
            verify(is_equal_approx(posting.from_piece.get_rect().end.y,posting.mail_slot.get_center().y),"clipping starts inside slit")
            verify(art.scale==Vector2.ONE and art.size.x<posting.mail_slot.size.x,"stamp and envelope enter without stretching")
            await settle(.09)
            await shot("maya_slot")
    await settle(.50)

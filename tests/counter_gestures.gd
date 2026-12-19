extends "res://tests/five_day_playthrough.gd"
## Extra regression probes. These synthetic input frames are separate from
## the full-speed Windows playthrough and use a different save directory.
const Solutions=preload("res://tests/five_day_state_smoke.gd")

func quick_stroke(begin:Vector2,end:Vector2,cancelled:=false)->void:
    # Touch down and let go with no mouse-motion sample in between.
    for down in [true,false]:
        var event:=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.position=root.get_final_transform()*(begin if down else end)
        event.global_position=event.position
        event.pressed=down
        event.canceled=cancelled and not down
        Input.parse_input_event(event)
        await process_frame
    await settle(.45)

func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var office=host.campaign
    var j=office.journey
    var save:="user://qa/receipt-%d/"%Time.get_ticks_usec()
    j.path=save+"journey.json"
    host.core.save_path=save+"world.json"
    host.preferences.path=save+"prefs.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    verify(j.new_journey(),"isolated journey")
    j.state.intro_seen=true
    for i in 60:
        if j.token()=="mayor:5":break
        var step:Dictionary=j.current_step()
        if step.get("handoff_item","")=="bone":j.give_bone(j.token(),step.place)
        if not verify(j.submit(j.token(),Solutions.solve(step),step.place).is_empty(),"prepare receipt %d"%i):
            quit(1)
            return
    verify(j.token()=="mayor:5","signed, awaiting filing")
    host._post_office_room(0)
    await wait_ready()
    # Miss and then repeat a compressed one-frame delivery over the actual
    # paper label. Use a witness, so this check cannot file or award a letter.
    office._present_letter({"speaker":"cici"},"cici")
    await settle(.35)
    var src:=node("PresentEnvelope")
    var dest:=node("OfferToResident")
    if not verify(src!=null and dest!=null,"source and destination both mounted"):
        quit(1)
        return
    var grip:Vector2=src.get_global_rect().get_center()
    var cheek:Vector2=dest.get_global_rect().get_center()
    var handovers:=[0]
    dest.received.connect(func(_paper):handovers[0]+=1)
    await quick_stroke(grip,cheek,true)
    verify(handovers[0]==0 and not dest.visible,"a cancelled sweep makes no delivery")
    await quick_stroke(grip,Vector2(120,825))
    verify(handovers[0]==0 and not dest.visible,"missing the resident never starts a conversation")
    # Stop during the flight before a witness can answer.
    for down in [true,false]:
        var pointer:=InputEventMouseButton.new()
        pointer.button_index=MOUSE_BUTTON_LEFT
        pointer.position=root.get_final_transform()*(grip if down else cheek)
        pointer.global_position=pointer.position
        pointer.pressed=down
        Input.parse_input_event(pointer)
        await process_frame
    await process_frame
    verify(handovers[0]==1 and host.modal.get_meta("offering",false),"a coalesced gesture delivers once")
    await key(KEY_ESCAPE)
    host._close()
    await settle(.2)
    var lead:String=office._task_summary()
    verify(lead.contains("counter" if english else "柜台"),"the task locates the physical receipt")
    office.show_tasks()
    await settle(.35)
    await shot("receipt-task")
    if not await click("TasksToInspect"):
        quit(1)
        return
    await settle(.22)
    var hand:=node("LetterHandling")
    if not verify(hand!=null and hand.unfolding,"the task opens the existing receipt without filing it"):
        quit(1)
        return
    var a:=node("SequenceAction").get_global_rect()
    var b:=node("SequenceTarget").get_global_rect()
    await shot("receipt-folded")
    var start:=a.get_center()
    var finish:=Vector2(start.x,b.position.y-90)
    verify(hand.fold_clip.scale.y<0.0 and hand.fold_clip.scale.y> -1.0,"the edge exposes the sheet underneath")
    await slide_on_desk(start,start+Vector2(0,40))
    verify(hand==node("LetterHandling") and not hand.held,"pulling the free edge down returns it")
    verify(is_instance_valid(hand.lifted_ink) and not hand.lifted_ink.is_visible_in_tree(),"no mirror-image print on the back of the receipt")
    await quick_stroke(start,finish,true)
    verify(hand==node("LetterHandling") and not hand.committing,"cancellation does not file the receipt")
    await slide_on_desk(start,Vector2(65,finish.y))
    verify(hand==node("LetterHandling") and not hand.held,"dropping beside the paper cancels")
    if english:await quick_stroke(start,finish)
    else:await slide_on_desk(start,finish)
    await settle(.45)
    await shot("receipt-lens")
    if not verify(j.token()=="mayor:5" and host.modal.answer.get("actions",[]).size()==1 and node("ReceiptLens")!=null,"an upward release beyond the paper opens it once"):
        quit(1)
        return
    var print_node:=node("DogImpression")
    var print_target:=node("SequenceTarget").get_global_rect().get_center()
    verify(print_node!=null and print_target.distance_to(print_node.get_global_transform()*(print_node.size*.5))<1.0,"the lens and the paw share the same center")
    await key(KEY_ESCAPE)
    await settle(.2)
    var table:=node("ApproachSortingTable")
    await click_at(table.get_global_transform()*Vector2(14,139))
    await settle(.5)
    verify(node("ReceiptLens")!=null,"resume at the print, without re-unfolding")
    for i in 2:
        await click("SequenceAction")
        await click("SequenceTarget")
        await settle(.85)
    verify(j.state.events.mayor.done,"lens then file still required")
    host._close()
    for i in 60:
        if j.day_complete():break
        var step:Dictionary=j.current_step()
        if not verify(j.submit(j.token(),Solutions.solve(step),step.place).is_empty(),"prepare attic %d"%i):
            quit(1)
            return
    office._build_loft()
    await settle(.5)
    await click("PersonalStationery")
    var edit:=node("PrivateWords") as TextEdit
    verify(edit!=null and edit.text.is_empty() and not edit.placeholder_text.is_empty(),"a hint is visible but never entered into the letter")
    await click("CancelPrivateSheet")
    await settle(.2)
    await click("AtticObject_1")
    await settle(.5)
    await shot("attic-paper")
    # Hit the arrow in the supplied art, rather than using a button center.
    await click_at(Vector2(801,841))
    await settle(.25)
    verify(node("LoftObjectView")==null and 1 in j.state.attic.get("1",[]),"the downward arrow puts the paper away and records the inspection")
    verify(not j.can_sleep(),"the arrow cannot bypass the other object")
    print("COUNTER_FEEL ",checks," failures ",errors.size()," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

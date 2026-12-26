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
    j.state.briefings={"1":true}
    for i in 60:
        if j.token()=="offer:0":break
        var step:Dictionary=j.current_step()
        if step.get("handoff_item","")=="bone":j.give_bone(j.token(),step.place)
        if not verify(j.submit(j.token(),Solutions.solve(step),step.place).is_empty(),"prepare receipt %d"%i):
            quit(1)
            return
    verify(j.token()=="offer:0" and j.state.events.mayor.done and j.state.evidence.has("receipt"),"signed and filed in one gesture")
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
    verify(office._task_summary().contains("red flyer" if english else "红纸"),"the task moves on to the next piece of mail")
    var table:=node("ApproachSortingTable") as Button
    if not verify(table!=null and table.size==Vector2(498,160),"the wood keeps its whole hit area"):
        quit(1)
        return
    table.grab_focus()
    await settle(.2)
    verify(table.has_focus() and table.get_theme_stylebox("focus") is StyleBoxEmpty,"focus does not paint over the counter")
    await shot("counter-focused")
    await key(KEY_ENTER)
    await settle(.4)
    verify(node("DailyMailDesk")!=null and node("LetterHandling")==null and node("ReceiptLens")==null,"the counter offers fresh mail instead of a filing step")
    await shot("next-mail")
    host._close()
    for i in 60:
        if j.day_complete():break
        var step:Dictionary=j.current_step()
        if not verify(j.submit(j.token(),Solutions.solve(step),step.place).is_empty(),"prepare attic %d"%i):
            quit(1)
            return
    office.mount()
    await settle(.4)
    var empty_table:=node("ApproachSortingTable") as Button
    empty_table.release_focus()
    await settle(.25)
    await shot("counter-rest")
    empty_table.grab_focus()
    await settle(.25)
    await shot("counter-clear")
    verify(empty_table.has_focus() and node("CounterMagnifier")!=null,"the empty desk keeps focus and its magnifier")
    verify(j.state.evidence.has("young_photo"),"Mossner has given Anne the photograph")
    preload("res://scripts/ui/kept_photo_view.gd").show_photo(host,"young_photo")
    await settle(.4)
    await shot("young-front")
    await click("PhotoTurn")
    await settle(.5)
    var words:=node("PhotoProvenance") as RichTextLabel
    verify(words!=null and words.get_parsed_text().begins_with("I used to" if english else "我年轻") and words.get_content_height()<=words.size.y,"Grandma speaks in her own voice within the reverse of the print")
    await shot("young-back")
    await key(KEY_ESCAPE)
    await settle(.3)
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

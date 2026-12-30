extends "res://tests/postal_route_choice.gd"

func choose_other_letter()->void:
    await fresh_day(3)
    var j=host.campaign.journey
    var en:bool=host.preferences.values.language=="en"
    if not await take_at_counter("cici_forward"):return
    if not verify(node("SealedAddressWork")!=null,"start at the pierced paper"):return
    var work=node("SealedAddressWork")
    var frame:Transform2D=work.get_global_transform()
    var legacy=work.get_script().new()
    host.modal.add_child(legacy)
    legacy.size=work.size
    legacy.configure("cici_forward:0",{"mask":[-990,7000]},en)
    verify(legacy.mask_at==work.MASK_HOME,"recover an unreachable mask from an older save")
    legacy.free()
    var transform:Transform2D=root.get_final_transform()*frame
    var start:Vector2=work.mask_at+Vector2(86,48)
    var dest:Vector2=work.ORIGIN+Vector2(86,48)
    var press:=InputEventMouseButton.new()
    press.button_index=MOUSE_BUTTON_LEFT
    press.position=transform*start
    press.global_position=press.position
    press.pressed=true
    Input.parse_input_event(press)
    await process_frame
    var motion:=InputEventMouseMotion.new()
    motion.button_mask=MOUSE_BUTTON_MASK_LEFT
    motion.position=transform*dest
    motion.global_position=motion.position
    Input.parse_input_event(motion)
    await process_frame
    verify(work.grabbed and work.mask_at.is_equal_approx(work.ORIGIN) and not work.finished,"preview before committing")
    var cancel:=InputEventMouseButton.new()
    cancel.button_index=MOUSE_BUTTON_RIGHT
    cancel.position=motion.position
    cancel.global_position=motion.position
    cancel.pressed=true
    Input.parse_input_event(cancel)
    await process_frame
    for b in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_LEFT]:
        var up:=InputEventMouseButton.new()
        up.button_index=b
        up.position=motion.position
        up.global_position=motion.position
        Input.parse_input_event(up)
        await process_frame
    if not verify(is_instance_valid(work) and not work.finished and not work.grabbed and work.mask_at==work.MASK_HOME,"cancel on the right button before drop"):return
    await slide_on_desk(frame*(work.mask_at+Vector2(35,31)),Vector2(16,16))
    verify(Rect2(Vector2.ZERO,work.size).encloses(Rect2(work.mask_at,work.PLATE)) and not work.finished,"release off the desk keeps the entire mask")
    await shot("drag-edge")
    var rest:Vector2=work.mask_at
    await click("CampaignClose")
    await wait_ready()
    if not verify(j.load_journey(),"edge save reload"):return
    await key(KEY_T)
    if not await click("TasksToInspect"):return
    work=node("SealedAddressWork")
    if not verify(work!=null and rest.is_equal_approx(work.mask_at),"mask remains within reach after reload"):return
    frame=work.get_global_transform()
    await slide_on_desk(frame*(work.mask_at+Vector2(85,64)),frame*(work.ORIGIN+Vector2(85,64)+Vector2(19,2)))
    if not verify(work.docked and not work.finished,"near the dots only the label settles"):return
    await connect_waves(work)
    if not verify(work.finished,"the aligned cancellation reveals the name"):return
    await shot("dots-matched")
    await click("CampaignClose")
    await wait_ready()
    print("forward pause: ",host.campaign.task_hud_text," ",j.work("cici_forward"))
    verify(("lens" in host.campaign.task_hud_text if en else "放大镜" in host.campaign.task_hud_text),"completed paper is followed by the glass")
    if not await take_at_counter("war_letter"):return
    verify(j.token()=="war_letter:1" and node("SenderInstruction")!=null and node("ObjectTabW")==null,"the old envelope opens on the note instead of another inspection")
    await click("CampaignClose")
    await wait_ready()
    verify(j.load_journey() and j.current_id()=="war_letter","reload the second letter")
    verify(j.work("cici_forward").get("answer",{}).get("exterior_restored",false),"the paper stays in place on the original")
    verify(not j.work("war_letter").get("answer",{}).has("exterior_restored"),"no proof is transferred")
    host.campaign.satchel()
    await wait_ready()
    await shot("two-carried")
    var slot=null
    for i in host._bag_entries.size():
        if host._bag_entries[i].id=="cici_forward":slot=host._bag_slots[i]
    if not verify(is_instance_valid(slot),"the first envelope remains in the bag"):return
    await click_at(slot.get_global_rect().get_center())
    await wait_ready()
    if not verify(j.current_id()=="cici_forward" and node("EvidenceDesk")!=null and node("SealedAddressWork")==null,"return to the original from the bag"):return
    await shot("returned-to-glass")
    await click("CampaignClose")
    await wait_ready()
    await key(KEY_T)
    if not await click("TasksToInspect"):return
    if not verify(node("EvidenceDesk")!=null and node("SealedAddressWork")==null,"task paper opens the correct selected letter"):return
    await inspect_detail()
    await settle(.5)
    await click("CampaignClose")
    await wait_ready()
    print("forward inspected: ",host.campaign.task_hud_text," ",j.work("cici_forward"))
    verify(j.load_journey() and j.current_id()=="cici_forward" and j.work("cici_forward").get("answer",{}).get("seen",[]).size()==1,"store the new observation")
    verify(j.work("war_letter").get("answer",{}).get("seen",[]).is_empty(),"other letter stays untouched")
    verify(("away" in host.campaign.task_hud_text if en else "收好" in host.campaign.task_hud_text),"after observing, put the envelope away")
    await shot("inspection-finished")

func choose_application_then_maya()->void:
    await fresh_day(4)
    var j=host.campaign.journey
    if not await take_at_counter("visible"):return
    var pull=node("DrawOutLetter")
    if not verify(pull!=null,"pick up the sealed application"):return
    var motion:=InputEventMouseMotion.new()
    motion.position=root.get_final_transform()*pull.get_global_transform()*pull.grip()
    motion.global_position=motion.position
    Input.parse_input_event(motion)
    await settle(.4)
    var ink:=node("SenderInstruction")
    verify(ink!=null and ink.is_visible_in_tree() and not host.modal.title_label.is_visible_in_tree(),"hover keeps the label on the envelope only")
    if ink!=null:
        verify(pull.bounds.encloses(ink.get_rect()) and ink.get_line_count()==1,"sender ink stays inside the pocket")
        verify(ink.get_theme_font("font").get_string_size(ink.text,HORIZONTAL_ALIGNMENT_LEFT,-1,ink.get_theme_font_size("font_size")).x+14<=ink.size.x,"label clears each side")
    await shot("application-hover")
    await key(KEY_ESCAPE)
    if not await travel("bookstore"):return
    if host.view=="world" and not await enter_story_shop("bookstore"):return
    if not await click("ShopConversation"):return
    if not verify(j.current_id()=="maya_truth" and node("ReadDialogue")!=null,"resume Maya without losing the application"):return
    verify(node("LeaveShop")!=null and not node("LeaveShop").is_visible_in_tree(),"no doorway button behind Anne")
    for control:String in ["ShopConversation","TalkToMaya"]:
        verify(node(control)!=null and not node(control).is_visible_in_tree(),"no duplicate shop interaction during the conversation "+control)
    await settle(.45)
    verify(node("ShopResident")!=null and node("ShopResident").self_modulate.a<.02,"the portrait replaces the seated Maya")
    await shot("maya-talk")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(node("LeaveShop")!=null and node("LeaveShop").is_visible_in_tree(),"door is restored after dismissal")
    verify(node("ShopResident")!=null and node("ShopResident").self_modulate.a>.98 and node("TalkToMaya").is_visible_in_tree(),"Maya and her interaction return after dismissal")
    await shot("maya-dismissed")
    verify(j.load_journey() and j.state.events.visible.collected,"keep the sealed application in the mailbag")

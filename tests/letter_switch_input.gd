extends "res://tests/postal_route_choice.gd"

func choose_other_letter()->void:
    await fresh_day(3)
    var j=host.campaign.journey
    var en:bool=host.preferences.values.language=="en"
    if not await take_at_counter("cici_forward"):return
    var stamp:=node("OldAddress")
    if not verify(stamp!=null and node("SealedAddressWork")==null,"the envelope is ready to examine when the book is put away"):return
    var desk:=node("EvidenceDesk")
    if not verify(desk!=null and not node("ForwardingMark").is_visible_in_tree(),"no answer on an unexamined letter"):return
    await click("LoupeDock")
    var seal:=stamp.get_global_rect().get_center()+Vector2(117,-78)
    await click_at(seal)
    verify(not desk.found and host.modal.answer.seen.is_empty(),"pointing at the seal cannot read the address")
    if desk.lens.visible:await key(KEY_ESCAPE)
    await shot("old-label")
    await click("CampaignClose")
    await wait_ready()
    if not verify(j.load_journey(),"put the letter away and reload"):return
    await key(KEY_T)
    if not await click("TasksToInspect"):return
    if not verify(node("EvidenceDesk")!=null and node("EvidenceFolio")==null and node("OldAddress")!=null,"return to the address without reopening the ledger"):return
    await click("CampaignClose")
    await wait_ready()
    print("forward pause: ",host.campaign.task_hud_text," ",j.work("cici_forward"))
    verify(("lens" in host.campaign.task_hud_text if en else "放大镜" in host.campaign.task_hud_text),"the exposed label is read with the glass")
    if not await take_at_counter("war_letter"):return
    verify(j.token()=="war_letter:1" and node("SenderInstruction")!=null and node("ObjectTabW")==null,"the old envelope opens on the note instead of another inspection")
    await click("CampaignClose")
    await wait_ready()
    verify(j.load_journey() and j.current_id()=="war_letter","reload the second letter")
    verify(j.work("cici_forward").get("answer",{}).get("label_out",false) and not j.work("cici_forward").answer.get("case_verified",false),"the unverified label remains available")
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

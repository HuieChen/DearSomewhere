extends "res://tests/five_day_playthrough.gd"
## Exercise routing and checkpoint isolation through the existing letters and chat cues.

func fresh_day(day:int)->void:
    host.core.new_game()
    var journey=host.campaign.journey
    journey.new_journey()
    journey.state.day=day
    journey.state.intro_seen=true
    journey.state.briefings={str(day):true}
    journey.save()
    host.core.state.location="post_office"
    host.core.state.minute=585
    host._post_office_room(0)
    await wait_ready()

func take_at_counter(id:String)->bool:
    var mail:=node("DeskLetter_"+id)
    if not verify(mail!=null,"letter on the counter "+id):return false
    await click_at(mail.get_global_transform()*(mail.size*.5))
    await wait_ready()
    if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","the letter brings Anne to the actual desk"):return false
    mail=host.modal.get_node_or_null("DeskLetter_"+id)
    if not verify(mail!=null,"letter on the close desk "+id):return false
    await click_at(mail.get_global_transform()*(mail.size*.5))
    await wait_ready()
    if id=="cici_forward":
        if not verify(node("ObjectH1")!=null,"the forwarding insert opens with the letter"):return false
        if not await click("CloseFolio"):return false
    return verify(host.campaign.journey.current_id()==id and is_instance_valid(host.modal),"chosen mail opens "+id)

func choose_other_letter()->void:
    await fresh_day(3)
    var journey=host.campaign.journey
    verify(journey.available("war_letter") and journey.available("cici_forward"),"both third-day routes are available")
    if not await take_at_counter("cici_forward"):return
    await shot("day-three-forward-first")
    verify(journey.remember("cici_forward","hypothesis","community_center"),"separate forwarding checkpoint")
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await take_at_counter("war_letter"):return
    await shot("day-three-war-second")
    verify(journey.load_journey() and journey.current_id()=="war_letter" and journey.work("cici_forward").get("hypothesis")=="community_center","switch and disk reload retain each letter's checkpoint")
    journey.state.events.cici_forward.done=true
    verify(not journey.available("future_self"),"the loft chapter waits for Arthur as well as forwarding")
    journey.state.events.cici_forward.done=false
    journey.state.events.war_letter.done=true
    verify(not journey.available("future_self"),"the loft chapter also waits for forwarding")
    journey.state.events.cici_forward.done=true
    verify(journey.available("future_self"),"the two routes converge at the loft")

func choose_application_then_maya()->void:
    await fresh_day(4)
    var journey=host.campaign.journey
    verify(journey.available("maya_truth") and journey.available("visible"),"both fourth-day routes are available")
    if not await take_at_counter("visible"):return
    await shot("day-four-application-first")
    await key(KEY_ESCAPE)
    if not await travel("bookstore"):return
    if host.view=="world" and not await enter_story_shop("bookstore"):return
    if not await click("ShopConversation"):return
    if not verify(journey.current_id()=="maya_truth" and node("ReadDialogue")!=null,"Maya's real talk cue resumes the interview"):return
    await settle(.45)
    verify(node("ShopResident").self_modulate.a<.02,"the close-up replaces the seated bookseller")
    await shot("day-four-interview-second")
    verify(journey.load_journey() and journey.current_id()=="maya_truth" and journey.state.events.visible.collected,"the application stays carried after speaking to Maya")
    journey.state.events.visible.done=true
    verify(not journey.available("solmere"),"public circulation waits for Maya's outgoing mail")
    journey.state.events.visible.done=false
    journey.state.events.maya_private.done=true
    verify(not journey.available("solmere"),"public circulation also waits for Visible")
    journey.state.events.visible.done=true
    verify(journey.available("solmere"),"the two routes converge at the public letter")

func choose_in_bag(id:String)->bool:
    await key(KEY_B)
    await settle(.4)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel","open the mailbag to find "+id):return false
    var slot:Button
    var matches:=0
    for i in host._bag_entries.size():
        if host._bag_entries[i].get("id","")==id:
            matches+=1
            slot=host._bag_slots[i]
    if not verify(matches==1 and slot!=null and slot.is_visible_in_tree(),"one carried envelope for "+id):return false
    slot.grab_focus()
    await settle(.45)
    await shot("bag-choose-"+id)
    await click_at(slot.get_global_rect().get_center())
    await wait_ready()
    return verify(host.campaign.journey.current_id()==id and is_instance_valid(host.modal) and host.modal.name!="CampaignSatchel","switch to "+id+" through its actual bag slot")

func carry_entrusted_letter()->void:
    await fresh_day(4)
    var journey=host.campaign.journey
    # Set up the two earlier bookshop dependencies through their normal commits.
    # From the music application pickup onward all handoffs use real controls.
    for i in 20:
        if journey.token()=="maya_private:0":break
        var step:Dictionary=journey.current_step()
        var answer:=preload("res://tests/five_day_state_smoke.gd").solve(step)
        if journey.token()=="old_quarrel:2":answer.choice="intact"
        var token:String=journey.token()
        var error:String=journey.submit(token,answer,step.place)
        if not verify(error.is_empty(),"prepare "+token+" "+error):return
    if not verify(journey.token()=="maya_private:0","Maya can now entrust the letter"):return
    if not await take_at_counter("visible"):return
    await key(KEY_ESCAPE)
    if not await travel("bookstore"):return
    if host.view=="world" and not await enter_story_shop("bookstore"):return
    if not verify(int(host.core.state.minute)==750 and host.stage.get_meta("keeper_location","")=="inside","Maya keeps the 12:30 appointment while the application is selected"):return
    if not await click("ShopConversation"):return
    if not verify(journey.token()=="maya_private:0" and node("ReadDialogue")!=null,"Maya offers her outgoing letter while Visible is in hand"):return
    await settle(.45)
    verify(node("ShopResident").self_modulate.a<.02,"the second conversation also has just one Maya")
    verify(not node("LeaveShop").is_visible_in_tree(),"Anne never covers a visible doorway button")
    await shot("day-four-request")
    for line in 12:
        if journey.token()!="maya_private:0":break
        await key(KEY_SPACE)
        await settle(.3)
    if not verify(journey.token()=="maya_private:1" and journey.state.events.maya_private.get("collected",false),"accept the envelope in conversation"):return
    verify(is_instance_valid(node("ShopResident")) and node("ShopResident").self_modulate.a>.98,"the seated bookseller returns after the conversation")
    verify(node("LeaveShop").is_visible_in_tree(),"the doorway returns once Anne can leave")
    await shot("maya-after-handoff")
    if not await travel("post_office"):return
    verify(host.campaign.keeper_location("bookstore")=="doorstep","Maya resumes airing books after Anne leaves")
    if not await choose_in_bag("visible"):return
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(journey.load_journey() and journey.current_id()=="visible","restore application after switching away from Maya"):return
    if not await choose_in_bag("maya_private"):return
    verify(journey.token()=="maya_private:1" and node("SequenceAction")!=null,"return to the original fold after reloading")
    verify(node("DrawOutLetter")==null and node("CampaignDocument")==null and not journey.may_extract(journey.token()),"private mail exposes the outer fold only")
    await shot("day-four-fold")
    for action in journey.current_step().actions:
        var hand:=node("LetterHandling")
        if not await click("SequenceAction"):return
        if not await click("SequenceTarget"):return
        for frame in 160:
            if not is_instance_valid(hand) or not hand.is_inside_tree():break
            await process_frame
        if not verify(not is_instance_valid(hand) or not hand.is_inside_tree(),"completed "+str(action)):return
    verify(journey.token()=="maya_private:1" and not journey.state.events.maya_private.done,"the sealed letter is still waiting at the counter")
    if not await click("SequenceAction") or not await click("SequenceTarget"):return
    await settle(.55)
    await wait_ready()
    verify(journey.load_journey() and journey.state.events.maya_private.done and journey.current_id()=="visible","posting restores the unfinished application")
    verify(not journey.available("solmere"),"posting Maya's envelope alone does not start circulation")
    var remaining:Array=host._collect_bag_entries().map(func(entry:Dictionary):return entry.id)
    verify("maya_private" not in remaining and remaining.count("visible")==1,"only the pending application stays in the bag")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1024,576) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/two-routes/"
    host.core.save_path=folder+"world.json"
    host.campaign.journey.path=folder+"journey.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    if "--handoff-only" in OS.get_cmdline_user_args():
        await carry_entrusted_letter()
    else:
        await choose_other_letter()
        host._close()
        await choose_application_then_maya()
        if "--with-handoff" in OS.get_cmdline_user_args():
            host._close()
            await carry_entrusted_letter()
    print("POSTAL_ROUTES checks=",checks," failures=",errors.size())
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

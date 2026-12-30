extends "res://tests/five_day_playthrough.gd"
## Join the loose tears on the desk before returning them to Rae's envelope.
const Work=preload("res://scripts/campaign/sealed_address_work.gd")

func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").to_lower().contains("/isolated/appdata/"):
        push_error("Use the isolated QA profile.")
        quit(2)
        return
    var english:bool="--english" in OS.get_cmdline_user_args()
    var lang:="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language=lang
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path="user://qa/rae-scraps-"+lang+".json"
    j.new_journey()
    j.state.intro_seen=true
    var story:Dictionary=j.event("rae")
    j.state.day=int(story.day)
    j.state.briefings={str(int(story.day)):true}
    for dep in story.get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
        j.state.events[dep].done=true
    j.state.events.rae.collected=true
    j.state.events.rae.step=0
    j.state.selected="rae"
    host._post_office_room(1)
    host.campaign._open_paper(story.steps[0])
    await settle(.45)
    var w:=node("SealedAddressWork") as Work
    if not verify(w!=null and w.mode=="pieces","real Rae inspection mounted"):
        quit(1)
        return
    var frame:=w.get_global_transform()
    var t:=w.torn_mail
    print("RAE WORK ",host.view," ",j.token()," ",j.state.briefings," ",host.campaign.counter_work_label())
    verify(host.campaign.counter_work_label()==("Mend envelope" if english else "拼信封"),"start with the torn envelope")
    await shot("rae-torn-"+lang)
    # The outer scraps meet only at one point. Even an exact translation
    # between their printed designs must not join them through thin air.
    var corner:=w.pieces[2]+w.piece_target(0)-w.piece_target(2)
    await slide_on_desk(frame*w.pieces[0],frame*corner)
    verify(not t.together(0,2) and w.progress.done.is_empty(),"a shared corner alone cannot join")
    verify(w.pieces[0].is_equal_approx(t.RESTING[0]),"wrong shape on the envelope returns")
    var near:=w.pieces[1]+w.piece_target(2)-w.piece_target(1)+Vector2(-47,0)
    var angle:=absf(t.scraps[1].rotation)
    w.take(w.pieces[2])
    w.move_to(near)
    verify(w.pieces[2].distance_to(near)<1 and not t.together(1,2),"approach does not drag a piece away from the hand")
    verify(absf(t.scraps[1].rotation)<angle and absf(t.scraps[1].rotation)>.01,"only the matching edge turns towards the loose scrap")
    w.return_fragment()
    await settle(.3)
    verify(is_equal_approx(absf(t.scraps[1].rotation),angle),"the neighbouring edge rests again on cancel")
    # A free placement defines the anchor for the next two joins.
    var shift:=Vector2(285,75)
    await slide_on_desk(frame*w.pieces[1],frame*(w.piece_target(1)+shift))
    verify(w.pieces[1].distance_to(w.piece_target(1)+shift)<2,"choose a place on the desk")
    await slide_on_desk(frame*w.pieces[2],frame*(w.piece_target(2)+shift+Vector2(9,4)))
    verify(t.together(1,2) and not t.together(0,2),"the two strokes of Jo find each other")
    var left:=t.scraps[1].find_child("RaeSignature",true,false) as Label
    var right:=t.scraps[2].find_child("RaeSignature",true,false) as Label
    verify(left.get_global_transform().is_equal_approx(right.get_global_transform()),"the original clipped handwriting lines up")
    verify(w.progress.done.is_empty() and node("RaeRepairDialogue")==null,"no story unlock while loose")
    await shot("rae-joined-"+lang)
    host._close()
    await process_frame
    verify(j.load_journey(),"load the saved arrangement")
    host.campaign._open_paper(story.steps[0])
    await settle(.4)
    w=node("SealedAddressWork") as Work
    if not verify(w!=null and w.torn_mail.together(1,2),"join survives a real save and reopen"):
        quit(1)
        return
    t=w.torn_mail
    frame=w.get_global_transform()
    var anchors:=w.pieces.duplicate()
    w.take(w.pieces[2])
    w.move_to(w.piece_target(2)+Vector2(5,0))
    verify(w.pieces[1].distance_to(w.piece_target(1))<1 and w.progress.done.is_empty(),"lifting at the small end carries the pair without committing")
    w.return_fragment()
    await settle(.3)
    for i in [1,2]:
        verify(w.pieces[i].distance_to(anchors[i])<1,"cancel restores each grip on the desk")
    shift=Vector2(235,95)
    await slide_on_desk(frame*w.pieces[1],frame*(w.piece_target(1)+shift))
    verify(w.pieces[2].distance_to(w.piece_target(2)+shift)<2,"lift the other end and set the pair aside")
    await slide_on_desk(frame*w.pieces[0],frame*(w.piece_target(0)+shift))
    verify(t.together(0,1) and t.together(1,2),"second tear joins the entire group")
    verify(w.progress.done.is_empty() and not w.finished and node("RaeRepairDialogue")==null,"all three pieces off the envelope are still loose")
    await shot("rae-group-"+lang)
    await slide_on_desk(frame*w.pieces[2],frame*w.piece_target(2))
    verify(w.finished and w.progress.done.size()==3 and not w.progress.has("loose_scraps"),"returning the whole group commits all three exactly once")
    for i in 3:verify(w.pieces[i].is_equal_approx(w.piece_target(i)),"true seat "+str(i))
    await shot("rae-seated-"+lang)
    await settle(.85)
    verify(host.modal.answer.get("exterior_restored",false) and node("RaeRepairDialogue")!=null,"Anne recognises Jo only after returning the joined scraps")
    verify(host.campaign.counter_work_label()==("Read signature" if english else "看署名"),"the signature can be read")
    for press in 8:
        if node("RaeRepairDialogue")==null:break
        await key(KEY_SPACE)
        await settle(.2)
    var enclosure:=node("ReturnRaeEnclosure")
    if verify(is_instance_valid(enclosure),"put the folded sheet back"):
        verify(host.campaign.counter_work_label()==("Put letter back" if english else "放回信纸"),"do not ask for the register yet")
        await slide_on_desk(enclosure.from_piece.get_global_rect().get_center(),enclosure.to_piece.get_global_rect().get_center())
        await settle(1.6)
        verify(node("EvidenceDesk")!=null and host.campaign.counter_work_label()==("Check register" if english else "核对登记"),"then read the public entry")
    await retire_fixture()
    await old_save_and_keys(english)
    print("RAE JOIN ",lang," ",checks," checks ",errors)
    quit(0 if errors.is_empty() else 1)

func old_save_and_keys(english:bool)->void:
    var w:=Work.new()
    root.add_child(w)
    w.size=Vector2(1036,490)
    w.configure("rae:0",{"done":[2.0]},english)
    await process_frame
    verify(w.progress.done==[2] and w.selected==0,"restore numeric indices from an older save")
    # Join in reverse order. A keyboard nudge must carry the entire group.
    var goal:=w.pieces[0]+w.piece_target(1)-w.piece_target(0)
    w.take(w.pieces[1])
    w.move_to(goal)
    w.drop()
    verify(w.torn_mail.together(0,1) and w.progress.done==[2],"join the top to the middle with the bottom already fixed")
    w.pointer=w.pieces[0]
    var before:=w.pieces[1]
    await key(KEY_SPACE)
    await key(KEY_RIGHT)
    verify(w.grabbed and w.pieces[1].distance_to(before+Vector2(16,0))<1,"keyboard moves the group by the same amount")
    await key(KEY_ESCAPE)
    verify(not w.grabbed and w.pieces[1].distance_to(before)<1 and w.progress.done==[2],"escape keeps the previous join and the old seated piece")
    w.queue_free()
    await process_frame

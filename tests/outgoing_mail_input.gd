extends "res://tests/five_day_playthrough.gd"

const CASES := [["portfolio",2],["returned_mayor",3],["maya_private",1],["dog_gift",3],["cover_letter",3]]
var journey: RefCounted
var fresh: Dictionary

func run()->void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder := "user://qa/outgoing-%s/" % Time.get_ticks_usec()
    host.core.save_path=folder+"town.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    journey=host.campaign.journey
    journey.path=folder+"journey.json"
    verify(journey.new_journey(),"isolated campaign")
    fresh=journey.state.duplicate(true)
    select_case("theo",1)
    var lead: String = host.campaign.map_letter_note()
    verify(("post office log" if english else "签收单") in lead,"Theo refers to the unclaimed register")
    for id: String in ["future_self","old_quarrel"]:
        for step: Dictionary in journey.event(id).steps:
            if step.kind=="sequence":
                verify(journey.validate(step,{"actions":step.actions}).is_empty(),"restoring a personal letter does not dispatch it")
    for item: Array in CASES:
        await replay(str(item[0]),int(item[1]))
    print("OUTGOING_MAIL checks=%d failures=%d"%[checks,errors.size()])
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(int(not errors.is_empty()))

func select_case(id:String,index:int)->void:
    journey.state=fresh.duplicate(true)
    var chapter:Dictionary=journey.event(id)
    journey.state.intro_seen=true
    journey.state.day=chapter.day
    journey.state.minute=chapter.minute
    journey.state.selected=id
    for earlier: String in chapter.get("after",[]):
        journey.state.events[earlier].step=journey.event(earlier).steps.size()
        journey.state.events[earlier].done=true
    journey.state.events[id].step=index
    journey.state.events[id].collected=true
    if id=="portfolio":
        journey.state.events[id].choices["1"]={"positions":{"cv":[1,0,false],"portfolio":[3,0,false],
            "attachments":[2,3,true],"process_template":[4,3,false],"contact_slip":[0,0,false]}}
    elif id=="dog_gift":
        journey.state.events[id].choices["2"]={"positions":{"bone":[0,3,false],"toy":[2,1,false],"frame":[4,0,true]}}
        journey.state.flags.dog_photo="garden"
    elif id=="returned_mayor":
        journey.state.flags.mayor_reply=chapter.steps[2].options[0].id
    host.core.state.minute=chapter.minute
    host.core.state.location="post_office"
    host._post_office_room(1)

func replay(id:String,index:int)->void:
    select_case(id,index)
    var token := "%s:%d"%[id,index]
    var step:Dictionary=journey.current_step()
    if not verify(journey.token()==token and step.has("outbox_item"),"assigned outgoing work "+token):return
    verify(not journey.validate(step,{"actions":step.actions}).is_empty(),"preparation cannot skip the slot "+token)
    host.campaign._open_paper(step)
    await settle(.45)
    if id=="dog_gift":
        verify(node("Packed_frame")!=null and node("Packed_toy")!=null and node("Packed_bone")!=null,"prior gift keeps its original contents")
        verify(node("Packed_knot")==null and node("Packed_treat")==null,"no new items inserted after old packing")
        await shot("gift-legacy-three")
    if id=="maya_private":
        verify(not journey.may_extract(token) and node("DrawOutLetter")==null,"a private letter never offers a reading action")
    for action: String in step.actions:
        if not await click("SequenceAction"):return
        if not await click("SequenceTarget"):return
        await settle(.57)
    if not verify(journey.token()==token and node("SequenceAction")!=null,"prepared mail stays on desk "+token):return
    var frame:=node("DispatchFrame").get_global_rect()
    verify(frame.end.x+14<=node("LoupeDock").get_global_rect().position.x,"the outgoing rim leaves room for the magnifier "+token)
    verify(frame.encloses(node("SequenceTarget").get_global_rect()),"the drop target stays on the receiver "+token)
    verify(node("CampaignClose").get_global_rect().size.x>=72,"return tab is easy to reach "+token)
    var inscription:=node("DispatchInk") as Label
    var plaque:=node("DispatchPlaque").get_global_rect()
    verify(inscription!=null and inscription.get_line_count()==1 and plaque.grow(1).encloses(inscription.get_global_rect()),"engraving fits one line on the plaque "+token)
    await shot(id+"-ready")
    await click("SequenceTarget")
    verify(journey.token()==token,"empty tray does not send "+token)
    var source := node("SequenceAction").get_global_rect()
    await slide_on_desk(source.get_center(),source.get_center()+Vector2(0,90))
    verify(journey.token()==token and node("SequenceAction").get_global_rect().is_equal_approx(source),
        "a release beside the receiver returns the same item "+token)
    await click("CampaignClose")
    await settle(.42)
    verify(journey.load_journey() and journey.token()==token,"a prepared item survives closing and reload "+token)
    host.campaign._open_paper(journey.current_step())
    await settle(.48)
    var path: String = journey.path
    journey.path=path.path_join("blocked.json")
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.52)
    verify(journey.token()==token and node("SequenceAction")!=null and not host.modal.answer.has("dispatched"),"failed save returns the same prepared item "+token)
    journey.path=path
    if node("SequenceAction")==null or node("SequenceTarget")==null:return
    await slide_on_desk(node("SequenceAction").get_global_rect().get_center(),node("SequenceTarget").get_global_rect().get_center())
    await settle(.65)
    var committed:Dictionary=journey.state.events[id].choices.get(str(index),{})
    verify(journey.token()!=token and committed.get("dispatched",false)==true,"real placement advances once "+token)
    verify(journey.load_journey() and journey.state.events[id].choices.get(str(index),{}).get("dispatched",false)==true,"dispatch survives reopen "+token)
    if is_instance_valid(host.modal):host._close()

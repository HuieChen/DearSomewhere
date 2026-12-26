extends "res://tests/five_day_playthrough.gd"
const Words=preload("res://scripts/campaign/heirloom_words.gd")

func street(place:String)->void:
    host._close()
    host.core.state.location=place
    host._world(place)
    await settle(.6)

func wait_for_word(word:String,seconds:float)->bool:
    var remaining:=seconds
    while remaining>0 and word not in Words.read(host.campaign.journey).words:
        await settle(.2)
        remaining-=.2
    return verify(word in Words.read(host.campaign.journey).words,"physical action credited "+word)

func run()->void:
    root.size=Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var path:="user://qa/days/"+str(Time.get_ticks_usec())+"/"
    var j=host.campaign.journey
    j.path=path+"journey.json"
    host.core.save_path=path+"legacy.json"
    host.preferences.path=path+"preferences.json"
    host.preferences.values.text_speed="instant"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    j.new_journey()
    j.state.events.grandmother.step=j.event("grandmother").steps.size()
    j.state.events.grandmother.done=true
    j.state.minute=780
    host.core.state.minute=780
    await street("food_truck")
    verify("Wander" not in Words.read(j).words,"travel alone gives no word")
    host.walker.walk_to(host.walker.foot+Vector2(238,0))
    await wait_for_word("Wander",4)
    var board:=node("BuySandwich") as Button
    verify(board!=null and board.text.is_empty(),"the painted menu board carries the interaction without an extra street sign")
    await click("BuySandwich")
    await settle(1.5)
    await click("RedeemLunchTicket")
    for turn in 12:
        if node("TakeLunchWord")!=null or node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(node("SaveFailureNotice")==null,"a successful lunch order does not report a failed save")
    if not verify(node("TakeLunchWord")!=null,"the word can be picked up from the ticket after the cook finishes talking"):
        print("OUTINGS checks=",checks," failures=",errors.size()," ",errors)
        quit(1);return
    verify("Eat" not in Words.read(j).words,"the strip waits on the ticket until picked up")
    await settle(.5)
    await shot("lunch-word")
    await RenderingServer.frame_post_draw
    var ticket:Control=node("TakeLunchWord")
    var screen:=root.get_texture().get_image()
    var transform:Transform2D=root.get_final_transform()*ticket.get_global_transform_with_canvas()
    var ink_pixels:=0
    for y in range(20,68,2):
        for x in range(170,296,2):
            var point:=Vector2i(transform*Vector2(x,y))
            if Rect2i(Vector2i.ZERO,screen.get_size()).has_point(point) and screen.get_pixelv(point).v<.48:ink_pixels+=1
    verify(ink_pixels>10,"the resident's handwriting lies on the ticket itself")
    await key(KEY_ESCAPE)
    await settle(.5)
    verify(j.load_journey() and Words.read(j).get("lunch_waiting",false),"leaving a paid ticket on the counter survives reloading")
    await street("food_truck")
    await click("BuySandwich")
    await settle(1.5)
    verify(node("RedeemLunchTicket")==null,"returning to an ordered sandwich does not ask for a second ticket")
    var good_path:String=j.path
    j.path=good_path+"/blocked.json"
    await click("TakeLunchWord")
    verify(node("TakeLunchWord")!=null and node("SaveFailureNotice")!=null and "Eat" not in Words.read(j).words,"failed pickup leaves the strip in reach")
    j.path=good_path
    await click("TakeLunchWord")
    await settle(.5)
    verify(not is_instance_valid(host.modal) and node("SaveFailureNotice")==null,"pocketing the strip returns to the street")
    verify(j.load_journey() and Words.read(j).words.count("Eat")==1 and not Words.read(j).get("lunch_waiting",false),"the kept strip and consumed ticket are saved together")
    j.state.day=2
    host.core.state.minute=780
    host._shop_room("record_store")
    await settle(.4)
    await click("PlayOldRecording")
    var record:=node("PutRecordOnPlatter")
    var platter:=node("RecordPlatter")
    if not verify(record!=null and platter!=null,"the sleeve and turntable are both present"):quit(1);return
    await settle(.5)
    await shot("record-before")
    await slide_on_desk(record.get_global_rect().get_center(),Vector2(85,470))
    verify(node("ListenToggle")==null and not record.disabled,"a record released off the turntable stays in the sleeve")
    await slide_on_desk(record.get_global_rect().get_center(),platter.get_global_rect().get_center())
    await settle(.35)
    await shot("record-after")
    verify("Hear" not in Words.read(j).words,"placing a record does not credit listening")
    await click("ListenToggle")
    await wait_for_word("Hear",8)
    await key(KEY_ESCAPE)
    j.state.day=4
    await street("lookout")
    verify(node("LookoutSeat")==null,"no phantom bench errand")
    j.state.events.mayor.done=true
    j.state.events.mayor.step=5
    j.state.events.mayor.choices["4"]={"choice":"paw"}
    Words.reconcile(j)
    verify("Sign" in Words.read(j).words,"signed receipt supplies S")
    j.state.day=5
    await street("statue")
    await click("ShoreBreath")
    for tick in 30:
        if node("BreatheWithTide")!=null:break
        await settle(.2)
    var breath:=node("BreatheWithTide")
    if verify(breath!=null,"beach interaction opened"):
        await click_at(breath.get_global_rect().get_center())
        verify("Exhale" not in Words.read(j).words,"short tap can retry")
        breath.grab_focus()
        var down:=InputEventAction.new()
        down.action="ui_accept"
        down.pressed=true
        Input.parse_input_event(down)
        await settle(2.6)
        var up:=InputEventAction.new()
        up.action="ui_accept"
        up.pressed=false
        Input.parse_input_event(up)
        await wait_for_word("Exhale",1)
    var expected:Dictionary={"Wander":["walk",1],"Eat":["ticket",1],"Hear":["old_disc",2],"Sign":["paw_print",1],"Exhale":["tide",5]}
    for word:String in expected:
        var note:Dictionary=Words.read(j).get("origins",{}).get(word,{})
        verify(note.get("source")==expected[word][0] and note.get("day")==expected[word][1],"first completed action and actual day recorded for "+word)
    print("OUTINGS checks=",checks," failures=",errors.size()," ",errors)
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

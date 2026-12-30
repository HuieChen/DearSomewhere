extends "res://tests/mail_round_input.gd"
## A clue stays in the bag. Only the cloth handoff advances to a conversation.
const Story=preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
        quit(2)
        return
    root.unfocusable=true
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/witness-%d/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"world.json"
    host.preferences.path=prefix+"settings.json"
    host.preferences.values.language="en" if "--qa-language=en" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    for id:String in ["offer","blank"]:
        await _handoff_case(prefix+id+".json",id)
        if not errors.is_empty():break
        host._close()
        await process_frame
    await retire_fixture()
    print("WITNESS_DELIVERY checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)

func _handoff_case(slot:String,id:String)->void:
    var j=host.campaign.journey
    var cloth:=id=="blank"
    var place:="bus_stop" if cloth else "food_truck"
    var person:="尘缘" if cloth else "咸鱼"
    var start_token:=id+":1"
    j.path=slot
    if not verify(j.new_journey(),id+" new isolated chapter"):return
    j.state.day=int(j.event(id).day)
    j.state.intro_seen=true
    j.state.briefings={str(j.state.day):true}
    j.state.selected=id
    for prior:String in j.event(id).after:
        j.state.events[prior].step=j.event(prior).steps.size()
        j.state.events[prior].done=true
    var entry:Dictionary=j.state.events[id]
    entry.collected=true
    entry.step=1
    entry.choices["0"]={"seen":[0]}
    if not cloth:entry.work["1"]={"asked":"Maya"}
    host.core.new_game()
    host.core.state.location=place
    await host._world(place)
    await wait_ready()
    if not verify(j.token()==start_token and host.campaign.at(place),id+" street checkpoint"):return
    host.campaign._present_letter(j.current_step(),"" if cloth else person)
    await settle(.35)
    if not verify(j.save(),id+" save initial checkpoint"):return
    var before:=FileAccess.get_file_as_bytes(slot)
    var old_backup:=FileAccess.get_file_as_bytes(slot+".bak")
    var previous:Dictionary=entry.duplicate(true)
    if not await click("PresentEnvelope"):return
    var hand:=node("OfferToResident")
    if not verify(hand!=null and hand.is_visible_in_tree(),id+" offer target"):return
    var target:=hand.get_global_rect().get_center()
    await interrupt_flight(target,null,true)
    verify(not hand.visible and j.token()==start_token and j.state.events[id]==previous,id+" interrupted in flight")
    verify(FileAccess.get_file_as_bytes(slot)==before and FileAccess.get_file_as_bytes(slot+".bak")==old_backup,id+" cancellation wrote nothing")

    # A real file in place of the parent directory rejects the write.
    j.path=slot.path_join("blocked.json")
    if not await click("PresentEnvelope") or not await click("OfferToResident"):return
    j.path=slot
    verify(node("SaveFailureNotice")!=null and node("CampaignConversation")==null,id+" failure blocks speech")
    verify(not host.busy and j._letter_write==null and j.token()==start_token and j.state.events[id]==previous,id+" failed write restored the paper")
    verify(FileAccess.get_file_as_bytes(slot)==before and FileAccess.get_file_as_bytes(slot+".bak")==old_backup,id+" failed attempt preserved slot and backup")
    if not await click("PresentEnvelope"):return
    if not verify(hand.visible,id+" retry without leaving"):return
    for i in 4:
        var event:=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.position=root.get_final_transform()*target
        event.global_position=event.position
        event.pressed=i%2==0
        Input.parse_input_event(event)
        await process_frame
    var until:=Time.get_ticks_msec()+3000
    while node("CampaignConversation")==null and Time.get_ticks_msec()<until:await process_frame
    verify(node("CampaignConversation")!=null and node("SaveFailureNotice")==null,id+" one reply replaces the retry notice")
    verify(FileAccess.get_file_as_bytes(slot+".bak")==before,id+" double click wrote just once")
    var fresh:=Story.new()
    fresh.path=slot
    if not verify(fresh.load_journey() and not fresh.recovered_backup,id+" current file readable"):return
    var saved:Dictionary=fresh.state.events[id]
    verify(saved.work.get("1",{}).get("asked","")==person,id+" correct witness on disk")
    verify(fresh.token()==j.token() and j.token()==("blank:2" if cloth else "offer:1"),id+" correct step on disk")
    verify(fresh.delivery_record("blank:2" if cloth else "offer:1").is_empty(),id+" no premature signature")
    if cloth:
        verify(saved.choices.get("1",{}).get("choice","")=="chen","choice and witness persisted together")
    else:
        verify(not saved.choices.has("1") and saved.work["1"].get("heard_referrals",[]).is_empty(),"unheard reply gives no credit")
    var final_bytes:=FileAccess.get_file_as_bytes(slot)
    verify(not await j.remember_witness(self,id+":0","Maya"),id+" stale completion rejected")
    verify(FileAccess.get_file_as_bytes(slot)==final_bytes and FileAccess.get_file_as_bytes(slot+".bak")==before,id+" stale callback wrote nothing")

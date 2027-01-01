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
    var hand:=node("OfferToResident")
    var item:=node("PresentEnvelope")
    if not verify(hand!=null and item!=null,id+" handoff is mounted"):return
    var accepted:=[0]
    hand.received.connect(func(_letter):accepted[0]+=1)
    var signals:Array[String]=[]
    var listen:=func(kind:String,_take:String):signals.append(kind)
    host.sound.cue_played.connect(listen)
    for action in ["right","escape","right_move","retract","cancel","focus","target"]:
        await _withdraw(item,hand,action)
        var restored:bool=is_instance_valid(item) and is_instance_valid(hand) and not hand.visible \
            and not root.gui_is_dragging() and is_instance_valid(host.modal) and not host.modal.get_meta("offering",false)
        verify(restored and accepted[0]==0 and node("CampaignConversation")==null,id+" "+action+" does not hand over the letter")
        verify(j.token()==start_token and j.state.events[id]==previous and FileAccess.get_file_as_bytes(slot)==before and FileAccess.get_file_as_bytes(slot+".bak")==old_backup,id+" "+action+" preserves the previous witness and both save files")
        if not restored:
            host.sound.cue_played.disconnect(listen)
            return
        var face:=item.get_node("Face") as Control
        verify(root.gui_get_focus_owner()==item and node("LetterAction").is_visible_in_tree() and is_equal_approx(face.modulate.a,1.0) and face.scale==Vector2.ONE,id+" "+action+" restores the original ready to lift again")
    # The following events are deliberately in one frame. A quick second
    # grip must neither reuse the old point nor accept a cancelled drop.
    var middle:=item.get_global_rect().get_center()
    var edge:=middle+item.size*Vector2(.22,-.15)
    var label:=hand.get_global_rect().get_center()
    await click_at(middle)
    _stroke_now(edge,label)
    verify(accepted[0]==1 and item.get_node("Face").position.distance_to(label-edge)<1.0,id+" the second grip follows its own release point")
    _stroke_now(label,label,MOUSE_BUTTON_RIGHT)
    verify(not hand.visible,id+" the quick stroke was withdrawn")
    _stroke_now(middle,middle)
    await settle(.45)
    host.sound.cue_played.disconnect(listen)
    verify(not signals.has("letter_slide"),id+" no handoff sound for withdrawn mail")
    if not verify(is_instance_valid(hand) and hand.visible and node("CampaignConversation")==null,id+" lifting again cannot revive the old offer"):return
    verify(j.state.events[id]==previous and FileAccess.get_file_as_bytes(slot)==before and FileAccess.get_file_as_bytes(slot+".bak")==old_backup,id+" reopening the grip writes nothing")
    await click_at(middle)
    verify(not hand.visible,id+" a normal tap puts the re-gripped paper down")
    if "--qa-handoff-images" in OS.get_cmdline_user_args():await shot(id+"-returned")
    if not await click("PresentEnvelope"):return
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

# Send native viewport input, including the physical left release after
# cancelling with the other button. A cancelled drag can end on the label.
func _mouse_at(point:Vector2,button:MouseButton,down:bool,cancelled:=false)->void:
    var event:=InputEventMouseButton.new()
    event.position=root.get_final_transform()*point
    event.global_position=event.position
    event.button_index=button
    event.pressed=down
    event.canceled=cancelled
    if button==MOUSE_BUTTON_RIGHT:
        event.button_mask=MOUSE_BUTTON_MASK_LEFT | (MOUSE_BUTTON_MASK_RIGHT if down else 0)
    elif down:event.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(event)
    await process_frame

func _withdraw(item:Control,hand:Control,action:String)->void:
    var start:=item.get_global_rect().get_center()
    var finish:=hand.get_global_rect().get_center()
    var hover:=InputEventMouseMotion.new()
    hover.position=root.get_final_transform()*start
    hover.global_position=hover.position
    Input.parse_input_event(hover)
    await process_frame
    if action=="target":
        await click_at(start)
        var point:=InputEventMouseMotion.new()
        point.position=root.get_final_transform()*finish
        point.global_position=point.position
        Input.parse_input_event(point)
        await process_frame
        verify(hand.visible and root.gui_get_hovered_control()==hand,"the second click reaches the recipient")
        await _mouse_at(finish,MOUSE_BUTTON_LEFT,true)
        await _mouse_at(finish,MOUSE_BUTTON_LEFT,false,true)
        await settle(.45)
        return
    await _mouse_at(start,MOUSE_BUTTON_LEFT,true)
    if action.begins_with("right"):
        await _mouse_at(start,MOUSE_BUTTON_RIGHT,true)
        await _mouse_at(start,MOUSE_BUTTON_RIGHT,false)
    elif action=="escape":await key(KEY_ESCAPE)
    if action in ["right","escape"]:
        await _mouse_at(start,MOUSE_BUTTON_LEFT,false)
    else:
        for i in range(1,5):
            var motion:=InputEventMouseMotion.new()
            motion.position=root.get_final_transform()*start.lerp(finish,i*.25)
            motion.global_position=motion.position
            motion.relative=root.get_final_transform().basis_xform((finish-start)*.25)
            motion.button_mask=MOUSE_BUTTON_MASK_LEFT
            Input.parse_input_event(motion)
            await process_frame
        if action=="right_move":
            verify(not root.gui_is_dragging(),"moving a cancelled grip does not lift it again")
        else:
            verify(root.gui_is_dragging() and root.gui_get_drag_data()==item and root.gui_get_hovered_control()==hand,"drag is over the receiving hand before "+action)
        if action=="focus":host.modal.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        # Last motion over the resident, then a single up event back at the letter.
        await _mouse_at(start if action=="retract" else finish,MOUSE_BUTTON_LEFT,false,action=="cancel")
    await settle(.45)

func _stroke_now(start:Vector2,finish:Vector2,button:MouseButton=MOUSE_BUTTON_LEFT)->void:
    var motion:=InputEventMouseMotion.new()
    motion.position=start
    motion.global_position=start
    root.push_input(motion,true)
    for down:bool in [true,false]:
        var pointer:=InputEventMouseButton.new()
        pointer.button_index=button
        pointer.position=start if down else finish
        pointer.global_position=pointer.position
        pointer.pressed=down
        if down:pointer.button_mask=MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
        root.push_input(pointer,true)

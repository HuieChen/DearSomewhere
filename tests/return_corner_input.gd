extends "res://tests/claim_handling_input.gd"

# Direct scenario setup followed by viewport mouse / keyboard gestures.
func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if not english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    j=host.campaign.journey
    j.path="user://qa/return-corner.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    verify(j.new_journey(),"isolated journey")
    initial=j.state.duplicate(true)
    await _check_fold()
    print("RETURN_CORNER checks=%d failures=%d"%[checks,errors.size()])
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(int(not errors.is_empty()))

func _check_fold()->void:
    await _at_counter("returned_mayor",0)
    host.campaign.open_current()
    await settle(.42)
    var work=node("SealedAddressWork")
    if not verify(work!=null and work.mode=="flap","returned original on desk"):return
    var trans:=work.get_global_transform()
    var a:Vector2=trans*work.home()
    var b:Vector2=trans*(work.FOLD+work.OUT*85)
    verify(node("ReturnedEnvelopeInk")!=null,"address and paw visible on arrival")
    verify(work.corner.texture==node("Authored_cici_closed").get_child(0).texture,"real paper on both sides of the seam")
    await shot("bent")
    await click_at(a)
    verify(work.grabbed and not work.finished,"tap to hold the actual corner")
    await _motion(a.lerp(b,.35))
    verify(work.fold>.2 and work.fold<.5,"paper follows a pointer without a held button")
    await shot("tap-lift")
    if work.grabbed:
        await key(KEY_ESCAPE)
        if not verify(is_instance_valid(work) and not work.grabbed and work.fold==0,"Escape puts back the corner without closing the letter"):return
    await _hold(a,a.lerp(b,.38))
    verify(work.grabbed and work.fold>.3 and work.fold<.45,"paper follows the grip")
    for i in 2:
        var point:Vector2=work.corner_shape[i]
        verify(point.distance_to(work.corner.transform*point)<.1,"crease stays still")
    await shot("held")
    await _mouse(a,true,MOUSE_BUTTON_RIGHT)
    await _mouse(a,false,MOUSE_BUTTON_RIGHT)
    await _mouse(a,false)
    verify(not work.grabbed and work.fold==0,"right click cancels")
    await slide_on_desk(a,a.lerp(b,.32))
    var stored:float=work.fold
    verify(stored>.15 and stored<.5 and not work.finished,"short gesture does not complete")
    await click("CampaignClose")
    await settle(.32)
    host.campaign.open_current()
    await settle(.4)
    work=node("SealedAddressWork")
    if not verify(work!=null and is_equal_approx(work.fold,stored),"restore partial fold"):return
    trans=work.get_global_transform()
    a=trans*work.home()
    await _motion(a)
    await _mouse(a,true)
    await _mouse(b,false)
    await settle(.12)
    verify(work.finished and work.fold==1.0 and work.corner.transform.is_equal_approx(Transform2D.IDENTITY),"fast release unfolds the whole piece")
    var mark:=node("ReturnedEnvelopeInk")
    var point:Vector2=mark.get_global_transform()*mark.centre
    await shot("flat")
    await settle(.92)
    verify(node("SealedAddressWork")==null and node("EvidenceDesk")!=null and host.modal.answer.exterior_restored,"return to comparison without recording a finding")
    var check:=node("EnvelopeTrace")
    var next_point:Vector2=check.get_global_transform()*check.centre
    verify(next_point.distance_to(point)<1.0,"postmark stays in place under the loupe")
    await shot("check")
    await inspect_detail()
    verify(0 in host.modal.answer.seen,"inspect the same paw and number after the fold")
    await _at_counter("returned_mayor",0)
    host.campaign.open_current()
    await settle(.4)
    work=node("SealedAddressWork")
    if not verify(work!=null,"recreate an untouched return for keyboard input"):return
    trans=work.get_global_transform()
    a=trans*work.home()
    b=trans*(work.FOLD+work.OUT*85)
    await click_at(a)
    await _motion(b)
    verify(not work.finished,"moving alone cannot save a repair")
    await click_at(b)
    if not verify(work.finished and work.fold==1.0,"a second tap sets down the corner"):return
    await settle(.85)
    verify(node("EvidenceDesk")!=null and host.modal.answer.exterior_restored,"two taps return to the same loupe")
    await _at_counter("returned_mayor",0)
    host.campaign.open_current()
    await settle(.4)
    work=node("SealedAddressWork")
    work.grab_focus()
    await key(KEY_SPACE)
    for i in 6:
        await key(KEY_LEFT)
        await key(KEY_DOWN)
    await key(KEY_ENTER)
    verify(work.finished,"keyboard follows the diagonal crease")
    await settle(.82)
    verify(node("EvidenceDesk")!=null and host.modal.answer.exterior_restored,"keyboard goes to the same envelope")

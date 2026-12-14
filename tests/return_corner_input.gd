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
    var stock=work.folds
    var a:Vector2=trans*work.home()
    var b:Vector2=trans*stock.landing(0)
    verify(node("ReturnedEnvelopeInk")!=null,"address and paw visible on arrival")
    verify(stock.paper==node("Authored_cici_closed").get_child(0).texture,"real paper on both sides of the seam")
    verify(stock.turns==[0.0,0.0,0.0] and stock.wrinkles.max()>0,"unopened, crumpled return")
    for i in 3:
        verify(stock.hit(stock.grip(i))==i,"each corner can be first")
    await shot("bent")
    await click_at(a)
    verify(work.grabbed and not work.finished,"tap to hold the actual corner")
    await _motion(a.lerp(b,.30))
    verify(stock.turns[0]>.2 and stock.turns[0]<.5,"paper follows a pointer without a held button")
    await shot("tap-lift")
    await key(KEY_ESCAPE)
    if not verify(is_instance_valid(work) and not work.grabbed and stock.turns[0]==0,"Escape puts back the corner without closing the letter"):return
    var before:PackedVector2Array=stock.triangle(0)
    await _hold(a,a.lerp(b,.33))
    verify(work.grabbed and stock.turns[0]>.26 and stock.turns[0]<.5,"paper follows the grip")
    for i in 2:verify(before[i].distance_to(stock.triangle(0)[i])<.1,"crease stays still")
    await shot("held")
    await _mouse(a,true,MOUSE_BUTTON_RIGHT)
    await _mouse(a,false,MOUSE_BUTTON_RIGHT)
    await _mouse(a,false)
    verify(not work.grabbed and stock.turns[0]==0,"right click cancels")
    await slide_on_desk(a,a.lerp(b,.29))
    var stored:float=stock.turns[0]
    verify(stored>.15 and stored<.5 and not work.finished,"short gesture does not complete")
    await slide_on_desk(trans*stock.grip(2),trans*stock.landing(2))
    verify(stock.turns[2]==1 and stock.turns[1]==0 and not work.finished,"choose another fold without resetting the first")
    await click("CampaignClose")
    await settle(.32)
    host.campaign.open_current()
    await settle(.4)
    work=node("SealedAddressWork")
    if not verify(work!=null and is_equal_approx(work.folds.turns[0],stored) and work.folds.turns[2]==1,"restore each partial fold"):return
    stock=work.folds
    trans=work.get_global_transform()
    a=trans*work.home()
    await _motion(a)
    await _mouse(a,true)
    await _mouse(b,false)
    await settle(.12)
    verify(stock.turns[0]==1 and not stock.open_paper(),"fast release only unfolds the held corner")
    await shot("two-open")
    a=trans*stock.grip(1)
    b=trans*stock.landing(1)
    await click_at(a)
    await _motion(b)
    verify(not work.finished,"moving alone cannot save a repair")
    await click_at(b)
    if not verify(stock.open_paper() and not work.finished,"a second tap sets down the last corner and leaves wrinkles"):return
    await shot("wrinkled")
    var empty:Vector2=stock.sheet.position+Vector2(stock.sheet.size.x*.11,2)
    await slide_on_desk(trans*empty,trans*(empty+Vector2(stock.sheet.size.x*.78,0)))
    verify(stock.wrinkles.min()==1 and not work.finished,"a stroke on exposed wood cannot flatten the paper")
    var top:Vector2=stock.sheet.position+stock.sheet.size*Vector2(.09,.13)
    await _hold(trans*top,trans*(top+Vector2(150,0)))
    verify(stock.wrinkles[0]<.5 and stock.wrinkles[3]==1,"rubbing the top edge leaves the lower folds in place")
    await key(KEY_ESCAPE)
    await _mouse(trans*top,false)
    a=trans*stock.sweep_start()
    b=trans*stock.sweep_end()
    await _hold(a,a.lerp(b,.43))
    verify(stock.wrinkles[0]<.24 and stock.wrinkles[2]>.8 and not work.finished,"only the area under the hand settles")
    await key(KEY_ESCAPE)
    await _mouse(a,false)
    verify(stock.wrinkles.min()==1 and not work.grabbed,"cancel restores the last committed surface")
    await slide_on_desk(a,a.lerp(b,.46))
    var kept:Array=stock.wrinkles.duplicate()
    verify(kept[0]<.15 and kept[2]>.8 and not work.finished,"short pass holds only its own work")
    await shot("half-smooth")
    await click("CampaignClose")
    await settle(.32)
    host.campaign.open_current()
    await settle(.4)
    work=node("SealedAddressWork")
    if not verify(work!=null and work.folds.open_paper() and is_equal_approx(work.folds.wrinkles[1],kept[1]),"resume the uneven surface"):return
    stock=work.folds
    await slide_on_desk(a,a.lerp(b,.69))
    if not verify(not work.finished and stock.wrinkles[1]==0.0 and stock.wrinkles[2]>0.0,"only right-hand folds remain"):return
    await shot("last-pass")
    await slide_on_desk(trans*stock.sweep_end(),trans*stock.sweep_start())
    if not verify(work.finished and stock.flat(),"reverse stroke finishes without opening seal"):return
    var mark:=node("ReturnedEnvelopeInk")
    var point:Vector2=mark.get_global_transform()*mark.centre
    await shot("flat")
    await settle(.92)
    if not verify(node("SealedAddressWork")==null and node("EvidenceDesk")!=null and host.modal.answer.exterior_restored,"return to comparison without recording a finding"):return
    verify(host.modal.answer.exterior.wrinkles.max()==0.0,"last swipe saved")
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
    if not verify(work!=null,"recreate an untouched return for point input"):return
    stock=work.folds
    trans=work.get_global_transform()
    for i in [1,0,2]:
        await click_at(trans*stock.grip(i))
        await click_at(trans*stock.landing(i))
        verify(stock.turns[i]==1,"tap any corner and tap to lay it down")
    await click_at(trans*stock.sweep_start())
    await _motion(trans*stock.sweep_end())
    verify(not work.finished and stock.engaged,"preview a smoothing pass")
    await shot("held-flat")
    await click_at(trans*stock.sweep_end())
    await settle(.85)
    verify(node("EvidenceDesk")!=null and host.modal.answer.exterior_restored,"taps return to the same loupe")
    await _at_counter("returned_mayor",0)
    host.campaign.open_current()
    await settle(.4)
    work=node("SealedAddressWork")
    work.grab_focus()
    for keys in [[KEY_LEFT,KEY_DOWN],[KEY_RIGHT,KEY_UP],[KEY_LEFT,KEY_UP]]:
        await key(KEY_SPACE)
        for i in 9:
            for code in keys:await key(code)
        await key(KEY_ENTER)
    if not verify(work.folds.open_paper() and not work.finished,"keyboard follows all diagonal creases"):return
    await key(KEY_SPACE)
    for i in 30:await key(KEY_RIGHT)
    await key(KEY_ENTER)
    verify(work.finished,"keyboard can smooth the paper")
    await settle(.82)
    verify(node("EvidenceDesk")!=null and host.modal.answer.exterior_restored,"keyboard goes to the same envelope")
    var legacy:=preload("res://scripts/campaign/sealed_address_work.gd").new()
    host.add_child(legacy)
    legacy.configure("returned_mayor:0",{"fold":.28},english)
    verify(is_equal_approx(legacy.folds.turns[0],.28) and legacy.folds.turns[1]==1 and legacy.folds.turns[2]==1,"partial single-fold saves resume without two new blockers")
    legacy.queue_free()

extends "res://tests/five_day_playthrough.gd"

func run()->void:
    root.unfocusable=true
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new();host.allow_display_changes=false
    root.add_child(host);host.size=Vector2(1600,900)
    var state=host.campaign.journey
    var unique:="user://qa/claim/%d/"%Time.get_ticks_usec()
    host.core.save_path=unique+"world.json"
    host.preferences.path=unique+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    state.path=unique+"mail.json"
    verify(state.new_journey(),"isolated journey")
    for id:String in ["theo","radio"]:
        state.state.selected=id
        state.state.day=2 if id=="theo" else 4
        state.state.events[id].step=2
        state.state.events[id].collected=true
        host._post_office_room(1)
        await settle(.25)
        host._close()
        if not verify(state.save(),"write isolated pickup checkpoint"):break
        var paper:=preload("res://scripts/campaign/campaign_paper.gd").new()
        host.add_child(paper);host.modal=paper;paper.size=Vector2(1600,900)
        paper.configure(host.campaign,state.current_step())
        await settle(.5)
        var token:String=state.token()
        var wrong:="Choice_b" if id=="theo" else "Choice_wa17"
        var right:="Choice_a" if id=="theo" else "Choice_wb17"
        var bag:=node("PickupBag")
        if not verify(bag!=null and node(right)!=null,"actual mail and bag are present"):break
        var before:=FileAccess.get_file_as_bytes(state.path)
        if id=="theo":
            await click("LoupeDock")
            verify(node("InspectionLoupe").visible and state.token()==token,"the resting loupe can be lifted while comparing the actual mail")
            await key(KEY_ESCAPE)
            verify(node("LoupeDock").is_visible_in_tree() and host.modal==paper,"putting the loupe down keeps the same claim on the desk")
        await click(wrong)
        verify(state.token()==token and FileAccess.get_file_as_bytes(state.path)==before,"looking at the label alone does not collect it")
        await click("PickupBag")
        verify(not node("ClaimFeedback").text.is_empty() and state.token()==token,"the wrong item stays on the shelf")
        verify(FileAccess.get_file_as_bytes(state.path)==before,"a mismatch preserves the original save")
        await shot(id+"-compared")
        var from:=node(right).get_global_rect().get_center()
        await slide_on_desk(from,Vector2(720,820))
        verify(state.token()==token and not is_instance_valid(node("ClaimPickup").chosen),"an incomplete drag returns the item")
        var real_path:String=state.path
        state.path=real_path+"/unwritable.json"
        await click(right);await click("PickupBag")
        verify(state.token()==token and not paper.locked and not state.last_error.is_empty() and not paper.notice.text.is_empty(),"save failure leaves the pickup available")
        state.path=real_path
        if english:
            node(right).grab_focus();await key(KEY_ENTER)
            verify(root.gui_get_focus_owner()==bag,"keyboard pickup focuses the satchel")
            await key(KEY_ENTER)
        else:
            await slide_on_desk(from,bag.get_global_rect().get_center())
        await settle(.4)
        verify(state.token()==id+":3","depositing the identified item advances the same journey")
        var resumed:=preload("res://scripts/campaign/five_day_state.gd").new()
        resumed.path=real_path
        verify(resumed.load_journey() and resumed.token()==id+":3","the collected item survives a restart")
        host._close()
    print("CLAIM_PICKUP checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free();await process_frame
    quit(0 if errors.is_empty() else 1)

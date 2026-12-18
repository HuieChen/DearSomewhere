extends "res://tests/five_day_playthrough.gd"
## Focus, press cancellation and state changes across the shared field tools.
func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        quit(2)
        return
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/field-hud.json"
    j.new_journey()
    j.state.intro_seen=true
    j.state.day=5
    j.state.briefings={"5":true}
    j.state.evidence.notebook="earned"
    j.state.evidence.attic_key="key"
    var words=load("res://scripts/campaign/heirloom_words.gd")
    verify(words.write(j,{"collected":true,"words":["Wander","Hear","Rest"],"order":["Wander","Hear","Rest"]}),"set isolated words")
    host._post_office_room(1)
    await wait_ready()
    await settle(.45)
    var bar=node("AuthoredQuickbar")
    if not verify(is_instance_valid(bar),"office toolbar"):quit(1);return
    var stairs=node("AtticEntry")
    if not verify(is_instance_valid(stairs) and stairs.is_visible_in_tree(),"stairs available"):quit(1);return
    verify(stairs.get_global_rect().position.y>=node("SeaMail").get_global_rect().end.y+10,"stairs clear of the toolbar")
    await shot("office-tools")
    await cancel_press(node("OpenBag"))
    await cancel_press(node("SeaMail"))
    await click("ToggleWords")
    await settle(.22)
    verify(node("WordRows").is_visible_in_tree(),"words expanded")
    node("CloseWords").grab_focus()
    await key(KEY_ESCAPE)
    verify(not node("WordRows").is_visible_in_tree() and node("ToggleWords").has_focus(),"collapse words back onto the count")
    var original=node("EarnedWordWander")
    await settle(.24)
    verify(node("EarnedWordWander")==original,"stable word paper when nothing changes")
    j.state.heirloom.words.append("Eat")
    await settle(.15)
    verify(bar.shown_words.size()==4,"same-array changes refresh ledger")
    await click("ToggleWords")
    await shot("words")
    await click("CloseWords")
    await key(KEY_B)
    await settle(.32)
    verify(is_instance_valid(host.modal),"bag by key")
    await key(KEY_M)
    await settle(.36)
    verify(is_instance_valid(host.modal) and host.modal.name=="MapInspection","bag to map")
    await key(KEY_ESCAPE)
    await settle(.34)
    verify(is_instance_valid(host.modal) and host.modal.name in ["CampaignSatchel","MailBag"],"map to bag")
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(not is_instance_valid(host.modal) and node("OpenBag").has_focus(),"bag returns focus")
    for id in ["OpenTasks","OpenBook","OpenCamera","OpenRecorder","OpenSettings","SeaMail"]:
        if not verify(is_instance_valid(node(id)) and node(id).is_visible_in_tree(),"active "+id):break
        await click(id)
        await settle(.4)
        if not verify(is_instance_valid(host.modal),"mounted "+id):break
        if id in ["OpenCamera","OpenRecorder"]:
            verify(not stairs.is_visible_in_tree() and not node("ToCounter").is_visible_in_tree(),"no navigation in "+id)
        await shot(id)
        if id=="OpenCamera":
            await click("CameraShutter")
            var timeout:=Time.get_ticks_msec()+5500
            while host.modal.last_photo_path.is_empty() and Time.get_ticks_msec()<timeout:await process_frame
            var photo:String=host.modal.last_photo_path
            verify(not photo.is_empty() and FileAccess.file_exists(photo),"camera writes a clean shot")
            print("EXPOSURE ",photo)
        await key(KEY_ESCAPE)
        await settle(.48)
        var now:=root.gui_get_focus_owner()
        print("BACK ",id," ",now.name if now!=null else "-", " modal=",host.modal.name if is_instance_valid(host.modal) else "-")
        if not verify(not is_instance_valid(host.modal),"returns "+id):break
        verify(node(id).has_focus(),"focus on "+id)
        verify(stairs.is_visible_in_tree() and node("ToCounter").is_visible_in_tree(),"office navigation restored after "+id)
    if not is_instance_valid(host.modal):
        host._world("post_office")
        await wait_ready()
        await settle(.48)
        await shot("street-tools")
        j.state.heirloom.words=words.WORDS.duplicate()
        await settle(.16)
        await click("ToggleWords")
        var rows:Rect2=node("WordRows").get_global_rect()
        verify(rows.end.y<700 and not rows.intersects(node("OpenTasks").get_global_rect()),"all nine words clear the actions and the task slip")
        await shot("all-words")
        await click("CloseWords")
        await click("SeaMail")
        await click("SeaNext")
        await click("Drift8")
        await settle(.44)
        await key(KEY_ESCAPE)
        verify(node("Drift8")!=null and node("Drift8").has_focus(),"keep the selected bottle on page two")
        await key(KEY_ESCAPE)
        await settle(.32)
        verify(node("SeaMail").has_focus() and not is_instance_valid(host.modal),"back to the street")
    print("DONE ",checks," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func cancel_press(button:Button)->void:
    var hit:=root.get_final_transform()*button.get_global_rect().get_center()
    var away:=hit+Vector2(0,root.size.y*.22)
    for step in 4:
        var event:InputEventMouse
        if step==1 or step==3:
            event=InputEventMouseButton.new()
            event.button_index=MOUSE_BUTTON_LEFT
            event.pressed=step==1
        else:event=InputEventMouseMotion.new()
        event.position=hit if step<2 else away
        event.global_position=event.position
        event.button_mask=MOUSE_BUTTON_MASK_LEFT if step in [1,2] else 0
        Input.parse_input_event(event)
        await settle(.16)
        if step==1:verify(button.lift>1.0 and button.shade<1.0,"contact "+button.name)
        if step==2:verify(absf(button.lift)<.1 and button.shade>.99,"cancel before release "+button.name)
    verify(not button._held and not is_instance_valid(host.modal),"no false click "+button.name)

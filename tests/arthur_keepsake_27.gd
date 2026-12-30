extends "res://tests/loft_bedtime_input.gd"
## Isolated production street. Use a fresh letter-office-qa profile, --qa-out=...
## and --final-save=user://qa/isolated/legacy.json. Add --english for 960x540.

func run()->void:
    var args:=Array(OS.get_cmdline_user_args())
    if not OS.get_user_data_dir().contains("letter-office-qa") or not args.has("--final-save=user://qa/isolated/legacy.json") or not args.any(func(a:String):return a.begins_with("--qa-out=")):
        printerr("Arthur requires an isolated letter-office-qa profile, QA save and screenshot directory.")
        quit(2)
        return
    english=args.has("--english")
    DirAccess.make_dir_recursive_absolute(evidence)
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    await _visit_table()
    if not errors.is_empty():await shot("failure")
    print("ARTHUR_KEEPSAKE checks=",checks," failures=",errors.size()," errors=",errors)
    if errors.is_empty():host._close_window_after_save()
    else:
        host.sound.shutdown()
        host.queue_free()
        await process_frame
        await process_frame
        quit(1)

func _voices()->Array:
    return host._street_road.field_sound.sources.filter(func(s:Dictionary):return s.id=="arthur_radio")

func _visit_table()->void:
    var j=host.campaign.journey
    j.path="user://qa/isolated/arthur.json"
    if not verify(j.new_journey(),"new isolated journey"):return
    fresh=j.state.duplicate(true)
    _day_state(4,true)
    j.state.events.radio.step=3
    j.state.events.radio.done=false
    j.state.events.radio.collected=true
    j.state.selected="radio"
    j.state.attic.erase("4")
    j.state.minute=j.progress_minute()
    host.core.state.day=4
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    if not verify(j.token()=="radio:3" and node("ArthurKeepsake")==null and _voices().is_empty(),"no set or broadcast before delivery"):return
    await shot("01-before")
    if not await open_current():return
    if not verify(node("ArthurRadioTuner")==null and node("CampaignConversation")!=null,"first press goes straight to Arthur"):return
    await shot("01-handoff")
    for i in 45:
        if j.token()!="radio:3":break
        await key(KEY_SPACE)
    await settle(.5)
    if not verify(not j.delivery_record("radio:3").is_empty() and node("DeliveryContinue")!=null,"a real receipt was saved"):return
    if not await click("DeliveryContinue"):return
    await wait_ready()
    var radio:=node("ArthurKeepsake") as TextureRect
    if not verify(radio!=null and radio.is_visible_in_tree() and radio.texture!=null,"radio appears on the same street after the receipt"):return
    verify(radio.texture==preload("res://scripts/campaign/desk_props.gd").radio(),"same painted radio as the receipt")
    verify(radio.mouse_filter==Control.MOUSE_FILTER_IGNORE and radio.focus_mode==Control.FOCUS_NONE,"no new hotspot or focus stop")
    verify(absf(radio.get_rect().end.y-728)<.1 and radio.position.x>880 and radio.get_rect().end.x<1011,"base rests on the free tabletop")
    var visitor:=node("ChessVisitor")
    if not verify(visitor.guest=="resident" and _voices().size()==1,"Arthur and one original positional source"):return
    verify(not radio.get_rect().intersects(visitor.figure.get_rect()),"Arthur stays clear of the dial")
    var voice:Node=_voices()[0].player
    var lit:int=radio.light
    verify(lit>0,"approaching the broadcast lights the dial")
    await shot("02-signed-dusk")
    host.campaign.mount()
    host.campaign.mount()
    await settle()
    verify(node("ArthurKeepsake")==radio and _voices().size()==1 and _voices()[0].player==voice,"refresh keeps one set and one playback")
    var original_progress:=JSON.stringify(j.state)
    if not await click("ListenToArthurRadio"):return
    var set_view:=node("ArthurRadioTuner")
    if not verify(set_view!=null and node("ConfirmRadioStation")==null and node("ReplayArthurTune")==null,"only a free listening dial"):return
    await settle(.65)
    await shot("02-radio")
    for i in set_view.STATIONS.size():
        var dial:Rect2=set_view.get_global_transform()*set_view.SCALE
        await click_at(dial.position+dial.size*Vector2(set_view.STATIONS[i],.5))
        var ringing:=false
        var stop:=Time.get_ticks_msec()+850
        while Time.get_ticks_msec()<stop:
            await process_frame
            if set_view._station==i and set_view._receiving and set_view._audio[i].playing and set_view._audio[i].volume_db> -35:
                ringing=true
                break
        verify(ringing and set_view._station==i and set_view._receiving and set_view._audio[i].playing and set_view._audio[i].volume_db> -35,"station is audible "+str(i))
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(not is_instance_valid(host.modal) and JSON.stringify(j.state)==original_progress and _voices().size()==1,"listening changes no progress or receipt")
    if not await click("ChessConversation"):return
    await settle(.55)
    if not verify(node("ChessInvitation")!=null and ("cards" if english else "牌") in host.modal._authored_text,"Arthur still offers a game after listening"):return
    await shot("03-invitation")
    for turn in 12:
        if node("Choice_no")!=null:break
        if node("ChoicePageNext")!=null:
            if not await click("ChoicePageNext"):return
        elif node("AdvanceDialogue")!=null:
            if not await click("AdvanceDialogue"):return
        else:await key(KEY_SPACE)
        await settle(.16)
    if not await click("Choice_no"):return
    await wait_ready()
    if not verify(j.day_complete() and not is_instance_valid(host.modal),"declining leaves the route alone"):return
    host.walker.walk_to(Vector2(1440,872))
    var until:=Time.get_ticks_msec()+6500
    while host.walker.walking and Time.get_ticks_msec()<until:await process_frame
    await settle(.7)
    verify(radio.light<lit and radio.is_visible_in_tree(),"dial settles as Anne walks out of earshot")
    await shot("04-walk-away")
    for i in j.catalog.nights[3].objects.size():
        if not verify(j.inspect_attic(i),"fourth evening object"):return
    if not verify(j.sleep() and j.load_journey() and j.state.day==5,"sleep and reload day five"):return
    var before:String=j.token()
    host.core.state.day=5
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    await settle(.65)
    radio=node("ArthurKeepsake") as TextureRect
    if not verify(radio!=null and radio.texture!=null and radio.is_visible_in_tree() and _voices().size()==1,"the new morning keeps the repaired set"):return
    # Once the set is returned Arthur keeps the stall for cards and cups.
    # The old five-day rotation applies before that handoff.
    verify(node("ChessVisitor").guest=="resident" and node("ChessVisitor").guest_name()=="Arthur","Arthur keeps his seat after the repair")
    verify(j.token()==before and not j.delivery_record("radio:3").is_empty(),"morning radio does not advance or reopen any task")
    verify(node("ArthurRadioTuner")==null and not is_instance_valid(host.modal),"no invitation or tuning on arrival")
    verify(radio.modulate==host.walker.modulate,"cabinet takes the street's morning light")
    await shot("05-next-morning")
    if not verify(j.new_journey(),"switch to a fresh journey"):return
    host.core.state.day=1
    host._world("chess_stall")
    await wait_ready()
    verify(node("ArthurKeepsake")==null and _voices().is_empty(),"no radio leaks into a new game")

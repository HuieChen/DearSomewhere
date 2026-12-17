extends "res://tests/postal_route_choice.gd"
## M/J should consult the highlighted, actionable delivery without changing routes on hover.

func focus_letter(id:String,by_mouse:bool)->bool:
    for slot:Button in host._bag_slots:
        var index:=int(slot.get_meta("bag_index",-1))
        if index<0 or host._bag_entries[index].id!=id:continue
        if by_mouse:
            var hover:=InputEventMouseMotion.new()
            hover.position=root.get_final_transform()*slot.get_global_rect().get_center()
            hover.global_position=hover.position
            Input.parse_input_event(hover)
        else:slot.grab_focus()
        await settle(.3)
        return verify(host._bag_selected_index==index,"preview "+id)
    return verify(false,"missing bag letter "+id)

func highlighted()->String:
    return str(host._bag_entries[host._bag_selected_index].id)

func check_waiting_letter()->void:
    await fresh_day(1)
    var j=host.campaign.journey
    j.state.events.grandmother.done=true
    j.state.events.grandmother.step=j.event("grandmother").steps.size()
    j.state.evidence.notebook="外婆的本子"
    for id in ["mayor","offer"]:
        j.state.events[id].collected=true
        j.state.events[id].step=1
        j.state.events[id].choices["0"]={"seen":[0]}
    verify(j.select("mayor") and not j.available("offer"),"the flyer still waits for the official delivery")
    host.campaign.mount()
    await wait_ready()
    await key(KEY_B)
    await settle(.4)
    if not await focus_letter("offer",true):return
    await key(KEY_M)
    await settle(.4)
    verify(node("MapInspection")!=null and j.token()=="mayor:1" and not j.state.events.mayor.done,"no early route from a preview")
    await key(KEY_ESCAPE)
    await settle(.4)
    await key(KEY_J)
    await settle(.4)
    var reader:=node("GrandmaNotebookReader")
    verify(reader!=null and reader._letter_token=="mayor:1" and j.load_journey() and j.current_id()=="mayor","a waiting letter cannot take the bookmark")
    host._close()

func compare(day:int,first:String,other:String)->void:
    await fresh_day(day)
    var j=host.campaign.journey
    j.state.evidence.notebook="外婆的本子"
    if day==4:
        j.state.events.maya_truth.done=true
        j.state.events.maya_truth.step=j.event("maya_truth").steps.size()
    for id in [first,other]:
        var event:Dictionary=j.state.events[id]
        event.collected=true
        event.step=1 if id in ["visible","old_quarrel"] else 2
        if id!="visible":event.choices["0"]={"seen":[0]}
        if id=="cici_forward":event.choices["1"]={"entry":2,"boundary":3,"door":2,"peeled":true}
    for id:String in [other,first]:
        if not verify(j.select(id) and host.campaign.has_mail_to_present(),"ready route "+id):return
        verify(j.record_guess("community_center" if id==other else "chess_stall"),"own pencil mark "+id)
        var names:Array=host.campaign.LETTER_REFERRALS[j.token()].keys()
        verify(j.remember(id,"heard_referrals",[names.front()]),"known source "+id)
        verify(host.campaign.toggle_excerpt(j.token(),1 if id==other else 0,0),"different bookmark "+id)
    var old_first:Dictionary=j.work(first).duplicate(true)
    var old_other:Dictionary=j.work(other).duplicate(true)
    host.campaign.mount()
    await wait_ready()
    await key(KEY_B)
    await settle(.4)
    if not await focus_letter(other,true):return
    verify(j.current_id()==first,"hover does not switch "+first)
    await key(KEY_M)
    await settle(.5)
    if not verify(j.current_id()==other and node("MapInspection")!=null,"M follows "+other):return
    verify(node("Map_community_center").accessibility_description=="" and node("Map_chess_stall").accessibility_description=="","no legacy marks follow the letter "+other)
    verify(node("MapLetterLead").text.contains("02"),"correct notebook leaf for "+other)
    var sources:Array=host.campaign._presentation_sources()
    var witness:String=host.campaign.map_letter_note()
    var heard_name:String="Xanni" if day==4 else ("Xianyu" if host.preferences.values.language=="en" else "咸鱼")
    verify(heard_name in witness and not host.campaign.current_hunch().is_empty(),"the selected resident belongs to this route")
    verify(not witness.is_empty() and witness in sources and host.campaign.excerpt_line(host.campaign.current_excerpt()) in sources,"map and handoff agree "+other)
    await shot("day-"+str(day)+"-map")
    await key(KEY_ESCAPE)
    await settle(.4)
    if not verify(node("CampaignSatchel")!=null and highlighted()==other,"return to "+other):return
    if not await focus_letter(first,false):return
    verify(j.current_id()==other,"keyboard preview does not switch "+other)
    await key(KEY_J)
    await settle(.5)
    var reader:=node("GrandmaNotebookReader")
    if not verify(reader!=null and j.current_id()==first and reader._letter_token==j.token() and reader._excerpt.page==0,"J uses the focused letter "+first):return
    await key(KEY_ESCAPE)
    await settle(.4)
    verify(node("CampaignSatchel")!=null and highlighted()==first,"J returns focus to "+first)
    # A route change writes the selected letter. Rechecking that same
    # envelope must keep the *previous* route as the recovery copy.
    var backup:=FileAccess.get_file_as_bytes(j.path+".bak")
    var prior:Dictionary=JSON.parse_string(backup.get_string_from_utf8())
    verify(prior.selected==other,"the switch keeps the previous route in reserve")
    var pile:=node("CounterMailPile")
    for shortcut in [KEY_M, KEY_J, KEY_ENTER]:
        if not await focus_letter(first,false):return
        await key(shortcut)
        await settle(.40)
        if not verify(node("GrandmaNotebookReader" if shortcut==KEY_J else "MapInspection")!=null,"same-letter reference opens "+str(shortcut)):return
        verify(FileAccess.get_file_as_bytes(j.path+".bak")==backup,"same-letter consultation keeps the backup "+str(shortcut))
        verify(is_instance_valid(pile) and node("CounterMailPile")==pile,"no rebuild behind the paper "+str(shortcut))
        await key(KEY_ESCAPE)
        await settle(.4)
        if not verify(node("CampaignSatchel")!=null and highlighted()==first,"back to the same envelope "+str(shortcut)):return
    if not verify(j.load_journey() and j.current_id()==first,"restore the selected letter "+first):return
    # JSON restores page indices as floats. Check the complete serialized data and
    # the values the notebook and the map actually resolve after loading.
    for id:String in [first,other]:
        var before:Dictionary=old_first if id==first else old_other
        var serialized:Dictionary=JSON.parse_string(JSON.stringify(before))
        verify(j.work(id)==serialized,"all saved fields for "+id)
        verify(host.campaign.current_hunch(id)==before.hypothesis,"restored mark for "+id)
        var bookmark:Dictionary=host.campaign.current_excerpt(id)
        var leaf:Dictionary=host.campaign.FieldBook.entry_at(before.journal_excerpt.page)
        var expected:String=leaf[host.preferences.values.language][before.journal_excerpt.paragraph]
        verify(bookmark.get("page")==before.journal_excerpt.page and bookmark.get("paragraph")==before.journal_excerpt.paragraph and bookmark.get("text")==expected,"verbatim passage for "+id)
        verify(j.work(id).heard_referrals==before.heard_referrals,"restored testimony for "+id)
    host._close()

func run()->void:
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/bag-keys-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.campaign.journey.path=folder+"journey.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    await check_waiting_letter()
    host._close()
    await compare(3,"war_letter","cici_forward")
    host._close()
    await compare(4,"old_quarrel","visible")
    print("BAG_ROUTES checks=",checks," failures=",errors.size())
    if errors.is_empty():
        # Use the game's save and audio shutdown instead of freeing the host mid-mix.
        # Mixer retirement uses elapsed time. A fixed-FPS replay can run well
        # over five simulated seconds during one second of real playback.
        var deadline:=Time.get_ticks_msec()+5000
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
        while Time.get_ticks_msec()<deadline:
            await process_frame
        push_error("Closing the post office did not finish")
    quit(1)

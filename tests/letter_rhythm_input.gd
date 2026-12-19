extends "res://tests/mail_page_gestures.gd"
## Real controls, isolated journey. Only the starting event is staged.

func quick_page(code:Key)->void:
    for down in [true,false]:
        var input:=InputEventKey.new()
        input.keycode=code
        input.physical_keycode=code
        input.pressed=down
        Input.parse_input_event(input)
        await process_frame

func check_pages(id:String)->void:
    var sheet:=await stage_mail(id,true)
    var scan:=english and id=="war_letter"
    if not verify(sheet.turn_scan.is_valid() or is_instance_valid(sheet.reading_stack),id+" has loose pages"):return
    var stack:Control=node("OriginalLetterScans") if scan else sheet.reading_stack
    # Only page input and motion. Do not fold PNG readback into a frame sample.
    var times:Array[int]=[Time.get_ticks_usec()]
    var changes:Array[int]=[]
    var tick:=func():times.append(Time.get_ticks_usec())
    var on_page:=func(index:int):changes.append(index)
    process_frame.connect(tick)
    stack.changed.connect(on_page)
    await quick_page(KEY_PAGEDOWN)
    await quick_page(KEY_PAGEDOWN)
    verify(sheet.page==1,id+" impatient forward does not skip a sheet")
    await quick_page(KEY_PAGEUP)
    await quick_page(KEY_PAGEUP)
    await settle(.7)
    process_frame.disconnect(tick)
    stack.changed.disconnect(on_page)
    var longest:=0
    for i in range(1,times.size()):longest=maxi(longest,times[i]-times[i-1])
    print("PAGE_WINDOW ",id," changes=",changes," samples=",times.size()-1," max_us=",longest)
    verify(changes==[1,0],id+" emits just one turn each way")
    verify(sheet.page==0,id+" retains exactly one request to look back")
    if scan:
        verify(sheet.facsimile_page==0,"original page comes back too")
    else:
        verify(not sheet.reading_stack.lifted,"a settled page takes input again")
    await frame(id+"-back")

func card()->Control:
    var id:="music_found"
    var j=host.campaign.journey
    var item:Dictionary=j.event(id)
    for prior in item.get("after",[]):
        j.state.events[prior].done=true
        j.state.events[prior].step=j.event(prior).steps.size()
    j.state.selected=id
    j.state.day=item.day
    j.state.get_or_add("briefings",{})[str(item.day)]=true
    var entry:Dictionary=j.state.events[id]
    entry.done=false
    entry.collected=true
    entry.step=1
    entry.work[str(entry.step)]={"answer":{"exterior_restored":true}}
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,item.steps[entry.step])
    await settle(.41)
    return paper

func check_card()->void:
    var paper:=await card()
    var desk:Control=node("EvidenceDesk")
    if not verify(is_instance_valid(desk),"a musical card on the counter"):return
    var center:Vector2=desk.inspect_rect.get_center()
    var table:Transform2D=desk.get_global_transform_with_canvas()
    verify(desk.mark.has_point(center),"the shortcut would land on the mechanism")
    await key(KEY_L)
    await settle(.52)
    verify(desk.carrying and not desk.found and paper.answer.seen.is_empty(),"taking the glass alone cannot discover the sound")
    await key(KEY_L)
    var grip:Vector2=desk.tray_rect.position+desk.tray_rect.size*desk.Loupe.CENTER
    await grab(table*grip)
    await mouse(table*center,"move")
    verify(desk.pointer_down,"actually dragging the lens")
    await mouse(table*center,"cancel")
    await settle(.52)
    verify(not desk.lens.visible and not desk.found and paper.answer.seen.is_empty(),"canceled inspection leaves no discovery")
    if desk.lens.visible:await key(KEY_L)
    for point in [Vector2(140,110),Vector2(142,110),Vector2(570,265)]:
        if desk.lens.visible:await key(KEY_L)
        await click("MagnifierRestTag")
        await click_at(table*point)
        verify(not desk.found and paper.answer.seen.is_empty(),"blank paper does not earn a mark")
        if point.x<200:verify(paper.notice.text.is_empty(),"no coaching on the first spot or a retry")
    verify(("声音" if not english else "sound") in paper.notice.text,"two separate misses bring back a question about the card")
    await frame("card-question")
    if desk.lens.visible:await key(KEY_L)
    await key(KEY_L)
    await key(KEY_LEFT)
    await settle(.55)
    verify(desk.found and 0 in paper.answer.seen and paper.notice.text==desk.finding,"deliberate steady reading replaces the question with the finding")
    await frame("card-found")

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if not str(args).contains("--final-save=user://qa/") or not str(args).contains("--qa-out="):
        quit(2)
        return
    english="--english" in args
    compare="--compare-original" in args
    root.unfocusable=true
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var journey=host.campaign.journey
    journey.path="user://qa/hand/journey.json"
    verify(journey.new_journey(),"isolated save")
    journey.state.intro_seen=true
    host._post_office_room(0)
    await settle(.4)
    host.sound.cue_played.connect(func(kind:String,_sample:String):actions.append(kind))
    for id in ["grandmother","war_letter","music_found"]:
        if id=="music_found":await check_card()
        else:await check_pages(id)
        host._close()
        await settle(.3)
    host.sound.shutdown()
    await settle(.4)
    print("LETTER_RHYTHM ",checks," failures=",errors)
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

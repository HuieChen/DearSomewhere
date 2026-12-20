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
        var original:=node("WarFacsimileScroll") as ScrollContainer
        var counter:=node("WarSheetNumber") as Label
        if not verify(is_instance_valid(counter),"the original has a sheet number"):return
        var ink:=counter.get_theme_color("font_color")
        const Stock=preload("res://scripts/ui/paper_ui.gd")
        # The theme stores sRGB. Contrast uses linear relative luminance.
        var contrast:float=(Stock.STOCK_TINT.srgb_to_linear().get_luminance()+.05)/(ink.srgb_to_linear().get_luminance()+.05)
        print("SCAN_COUNTER ",counter.text," ",ink.to_html()," contrast=",contrast)
        verify(counter.text=="1 / 7","sheet number restored after turning back")
        verify(ink==Stock.INK and contrast>=4.5,"visible count in the same ink as the other paper tabs")
        for tab:String in ["PagePrevious","PageNext"]:
            verify(not counter.get_global_rect().grow(4).intersects(node(tab).get_global_rect()),"space beside "+tab)
        var art:=node("WarFacsimile") as TextureRect
        verify(original.get_global_rect().encloses(art.get_global_rect()) and not original.get_v_scroll_bar().visible,"whole original shown by default")
        verify(not original.get_global_rect().intersects(counter.get_global_rect()),"navigation below all the handwriting")
        await frame("whole-sheet")
        await key(KEY_L)
        await settle(.2)
        await frame("glass-ink")
        await key(KEY_L)
        await click("ScanSize")
        await settle(.18)
        await key(KEY_END)
        verify(original.scroll_vertical>0 and sheet.page==0,"opt in to enlargement without a page turn")
        await click("ScanSize")
        await settle(.2)
        verify(original.scroll_vertical==0 and not original.get_v_scroll_bar().visible,"the whole original fits again")
    else:
        verify(not sheet.reading_stack.lifted,"a settled page takes input again")
    await frame(id+"-back")

func card(id:="music_found",index:=1)->Control:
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
    entry.step=index
    entry.work[str(entry.step)]={"answer":{"exterior_restored":true}}
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,item.steps[entry.step])
    await settle(.41)
    return paper

func check_page_strip()->void:
    var paper:=await card("tarot_damage",0)
    var number:=node("SourcePage") as Label
    if not verify(is_instance_valid(number),"a label between the two sources"):return
    var desk:Control=node("EvidenceDesk")
    await click("MagnifierRestTag")
    await click_at(desk.get_global_transform_with_canvas()*desk.mark.get_center())
    await settle(.28)
    verify(0 in paper.answer.seen and number.text.contains("Seen" if english else "已查"),"the count records only the first finding")
    verify(number.size.y<=51 and number.get_line_count()==1,"the paper is only one line tall")
    var face:Font=number.get_theme_font("font")
    verify(face.get_string_size(number.text,HORIZONTAL_ALIGNMENT_LEFT,-1,number.get_theme_font_size("font_size")).x<=number.size.x-12,"the count and seen mark fit")
    await frame("source-strip")
    host._close()
    await settle(.3)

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
    host._close()
    await settle(.3)
    paper=await card()
    desk=node("EvidenceDesk")
    table=desk.get_global_transform_with_canvas()
    await settle(.42)
    await grab(table*grip)
    await mouse(table*Vector2(260,-32),"move")
    await mouse(table*Vector2(260,-32),"up")
    verify(not desk.found,"the wood beside the pop-up is not evidence")
    if desk.lens.visible:await key(KEY_L)
    var figure:=Vector2(341,-32)
    await grab(table*grip)
    await mouse(table*figure,"move")
    await mouse(table*figure,"up")
    await settle(.16)
    verify(desk.found and desk.lens.visible and 0 in paper.answer.seen,"a drag onto the raised figure reaches the same fold")
    var print_layer:=node("OriginalUnderGlass")
    verify(is_instance_valid(print_layer) and print_layer.is_visible_in_tree(),"the glass redraws the original lifted print")
    await frame("raised-print")

func check_attic_footer()->void:
    var done:Array=[]
    var viewer:=preload("res://scripts/campaign/kept_letter_viewer.gd")
    viewer.show_manuscript(host,"future_self",["self_first","self_third"],func(read:Array):done.assign(read))
    var reader=node("AtticLetterObject")
    await settle(.4)
    await extract_sheet()
    for sheet in 2:
        var folded:=node("FirstLetterSheet")
        if not verify(folded!=null,"the next folded letter is in hand"):return
        await click_at(folded.get_global_transform()*folded.FOLDED.get_center())
        await settle(.42)
        var total:int=reader.pages.size()
        for i in range(1,total):
            if not await click("KeptLetterNext"):return
            await wait_for_sheet(reader.stack)
        var tab:=node("AtticFinishSheet") as Button
        if not verify(is_instance_valid(tab) and tab.is_visible_in_tree(),"the last page offers an action"):return
        var width:float=tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size")).x
        verify(width+tab.get_theme_stylebox("normal").get_minimum_size().x<=tab.size.x,"the entire action fits")
        var window_before:=root.size
        root.size=Vector2i(1600,900)
        await settle(.2)
        verify(reader.page==total-1 and tab.visible,"resizing without a gesture keeps the last page")
        root.size=window_before
        await settle(.22)
        var doc:=node("KeptLetterDocument") as RichTextLabel
        print("FOOTER ",sheet," ",total," ",doc.get_content_height(),"/",doc.size.y)
        verify(doc.get_content_height()<=doc.size.y,"final lines stay inside the print area")
        if sheet==1 and english:
            verify("If you’re reading this" in doc.text and doc.text.ends_with("waiting."),"the last thought and its introduction stay together")
        await frame("attic-footer-"+str(sheet))
        if total>1:
            await key(KEY_PAGEUP)
            await wait_for_sheet(reader.stack)
            verify(not tab.visible,"returning a page puts the final action away")
            await key(KEY_PAGEDOWN)
            await wait_for_sheet(reader.stack)
            verify(tab.visible and reader.page==total-1,"the last action returns with its page")
        await click("AtticFinishSheet")
        await settle(.26)
    verify(done==["self_first","self_third"],"the two actions gather each letter once")
    host._close()
    await settle(.25)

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
    await check_page_strip()
    for id in ["grandmother","war_letter","music_found"]:
        if id=="music_found":await check_card()
        else:await check_pages(id)
        host._close()
        await settle(.3)
    await check_attic_footer()
    host.sound.shutdown()
    # Accelerated frames still share the mixer's wall clock.
    var deadline:=Time.get_ticks_msec()+1000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"reader playback retired before teardown")
    print("LETTER_RHYTHM ",checks," failures=",errors)
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

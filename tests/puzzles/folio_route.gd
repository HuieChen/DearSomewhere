extends "res://tests/five_day_playthrough.gd"
## Production host and real campaign steps. Isolated fixtures for each arrival,
## then viewport input, a save/reload boundary, and the original inspection.
const Folio=preload("res://scripts/puzzles/folio.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
var _leaf:Control
var _prefix:=""
var _lang:=""
var _steps:int

var pace_checks:bool="--qa-pace" in OS.get_cmdline_user_args()
var continuous:=false
var inspected:Dictionary={}

func inspect_insert(token:String)->bool:
    if not continuous:return await super.inspect_insert(token)
    if token not in Folio.CASES or inspected.has(token):return true
    _prefix=_lang+"-"+Folio.CASES[token][0]
    if not verify(node("Object"+Folio.CASES[token][0])!=null,"physical object opens directly "+token):return false
    if token=="maya_fracture:0" and host.view=="bookstore":
        if not verify(host._interior_texture!=null and node("ObjectR1").room_image==host._interior_texture,
                "the programme uses the current bookshop without reloading the room"):return false
    await shot(_prefix+"-entry")
    if not await solve_insert(token):return false
    inspected[token]=true
    _route_log(str("FILED_INSERT ",token," ",_prefix," ",host.campaign.journey.path))
    return true

func check_inserts()->void:
    if continuous:
        for token:String in Folio.CASES:
            verify(inspected.has(token),"filed during continuous journey "+token)

func run_campaign()->void:
    var args:=OS.get_cmdline_user_args()
    continuous="--qa-v5" in args
    _lang="en" if "--qa-language=en" in args else "zh"
    await super.run()

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if "--qa-v5" in args:
        await run_campaign()
        return
    root.mode=Window.MODE_WINDOWED
    root.unfocusable="--native" not in args
    root.content_scale_size=Vector2i(1600,900)
    _lang="en" if "--english" in args else "zh"
    root.size=Vector2i(960,540) if _lang=="en" else Vector2i(1280,720)
    for arg:String in args:
        if arg.begins_with("--width="):
            var w:=arg.trim_prefix("--width=").to_int()
            root.size=Vector2i(w,roundi(w*9/16.0))
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/leaf/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=folder+"legacy.json"
    host.preferences.path=folder+"prefs.json"
    host.preferences.values.language=_lang
    var j=host.campaign.journey
    j.path=folder+"journey.json"
    host.core.new_game()
    j.new_journey()
    host._post_office_room(0)
    await wait_ready()
    var bus:=AudioServer.get_bus_index("SolmereFoley")
    var capture:=AudioEffectRecord.new()
    var quiet:bool="--guided" in args
    if quiet:
        host.sound.set_muted(true)
        verify(bus>=0 and AudioServer.is_bus_mute(bus),"silent route")
    elif bus>=0:
        AudioServer.add_bus_effect(bus,capture)
        capture.set_recording_active(true)
    var unique:={}
    for item:Dictionary in j.catalog.events:
        var role:=Mail.sealed_for(item.id)
        if role=="ordinary_closed":continue
        if unique.has(role):
            verify([unique[role],item.id] in [["mayor","returned_mayor"],["music_found","music_home"]],"no shared special envelope "+role)
        unique[role]=item.id
    verify(Mail.sealed_for("mayor")=="cici_closed" and Mail.sealed_for("cici_forward")=="ordinary_closed","Cici does not borrow the mayor’s pink mail")
    for token:String in Folio.CASES:
        if "--only=" in " ".join(args) and ("--only="+str(Folio.CASES[token][0])) not in args:continue
        if not await route(token):continue
    if "--original-papers" in args:await check_original_papers()
    if not quiet and bus>=0:
        capture.set_recording_active(false)
        var clip:=capture.get_recording()
        if clip!=null:
            var file:=evidence+"foley.wav"
            print("FOLEY ",clip.get_length()," s ",host.sound._last_played.keys())
            clip.save_to_wav(file)
        AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
    print("FOLIO_VIEWPORT ",root.size," / memory ",OS.get_static_memory_usage()," / resources ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
    print("FOLIO_ROUTE ",_lang," ",checks," checks ",errors.size()," failures ",errors)
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

# Open both primary inspections with a saved optional result from an older build.
func check_original_papers()->void:
    var j=host.campaign.journey
    const Photos=preload("res://scripts/campaign/grandma_photos.gd")
    for id:String in ["food_application","maya_truth"]:
        var visiting:=id=="maya_truth"
        var step:=int(visiting)
        var token:=id+":"+str(step)
        var event:Dictionary=j.event(id)
        prepare_event(j,event,id,step)
        if visiting:
            j.state.flags.maya_letter_permission=true
            j.state.flags.maya_letter_read=true
            j.state.events.maya_fracture.done=true
            j.state.events.maya_fracture.step=2
            Photos.restore_earned(j.state)
            verify("maya_photo" in Photos.owned(j.state),"Maya's original print is still in the bag")
            host._shop_room("bookstore")
            await wait_ready()
        else:
            host._post_office_room(0)
            await wait_ready()
        verify(host.campaign.at(event.steps[step].place),"correct location "+token)
        var prior:={"case_verified":true,"leaf":{"page":1},"seen":[]}
        if not visiting:
            prior.extracted=true
            prior.flap_open=true
        j.remember(id,"answer",prior)
        verify(j.load_journey() and j.token()==token,"resume original paper "+token)
        host.campaign._open_paper(j.current_step())
        await settle(.45)
        if not verify(is_instance_valid(host.modal),"paper present "+id):return
        verify(not is_instance_valid(host.modal.case_tab) and not is_instance_valid(host.modal.case_page),"no added task on "+id)
        for lang in [false,true]:
            verify(Folio.finding(token,prior,lang).is_empty(),"no old observation "+token)
        await shot(id+"-before")
        if visiting:
            for index in 2:
                var line:=node("ComparisonText"+str(index)) as RichTextLabel
                if not verify(is_instance_valid(line),"interview copy "+str(index)):return
                await click("LoupeDock")
                await click_at(line.get_global_rect().get_center())
        else:
            if not verify(node("InspectMark")!=null,"original menu is exposed"):return
            await inspect_detail()
        await settle(.32)
        verify(not is_instance_valid(host.modal.case_tab) and not host.modal.finish_button.disabled,"the original evidence is enough "+token)
        # Put the lens back so the passage and all its ink are readable.
        var loupe=node("InspectionLoupe")
        if is_instance_valid(loupe) and loupe.visible:
            await key(KEY_ESCAPE)
            await settle(.25)
        verify(not is_instance_valid(loupe) or not loupe.visible,"return the loupe "+id)
        await shot(id+"-after")
        await click("CampaignFinish")
        await settle(.4)
        if j.token()==token:
            print("ORIGINAL_BLOCKED ",token," -> ",j.token()," location ",host.core.state.location," view ",host.view," save error ",j.last_error)
            if is_instance_valid(host.modal):print("PAPER ",host.modal.answer," / ",host.modal.notice.text)
            await shot(id+"-blocked")
        verify(j.token()!=token,"can leave inspection "+token)
        if is_instance_valid(host.modal):host._close()
        await wait_ready()


func prepare_event(j,event:Dictionary,id:String,index:int)->void:
    j.new_journey()
    for dep:String in event.get("after",[]):
        j.state.events[dep].done=true
        j.state.events[dep].step=j.event(dep).steps.size()
    j.state.day=event.day
    j.state.selected=id
    j.state.intro_seen=true
    j.state.briefings={str(event.day):true}
    j.state.events[id].step=index
    j.state.events[id].collected=true

func route(token:String)->bool:
    var j=host.campaign.journey
    var id:=token.get_slice(":",0)
    var index:=int(token.get_slice(":",1))
    var event:Dictionary=j.event(id)
    var code:String=Folio.CASES[token][0]
    _prefix=_lang+"-"+code
    print("CASE ",token," ",code)
    if is_instance_valid(host.modal):
        host._close()
        await wait_ready()
    prepare_event(j,event,id,index)
    if event.steps[index].place=="bookstore" and host.view!="bookstore":
        host._shop_room("bookstore")
        await wait_ready()
    if not verify(j.token()==token,"valid token "+token):return false
    host.campaign._open_paper(j.current_step())
    await settle(.42)
    await shot(_prefix+"-entry")
    if "--native" in OS.get_cmdline_user_args():
        return await native_forwarding()
    if code=="H1" and "--repeat-forwarding" in OS.get_cmdline_user_args():
        verify(node("ForwardingMark")==null,"no reading before alignment")
        await solve_address()
        await check_forwarding("CICI")
        await key(KEY_ESCAPE)
        await wait_ready()
        prepare_event(j,event,id,index)
        host.campaign._open_paper(j.current_step())
        await settle(.42)
    return await solve_insert(token)

func check_forwarding(reading:String)->void:
    var j=host.campaign.journey
    for visit in 2:
        if visit==1:
            # Escape first returns the loupe. Do not mount another desk
            # over an open one or a root lookup will return the old paper.
            var lens:=node("InspectionLoupe")
            if is_instance_valid(lens) and lens.is_visible_in_tree():
                await key(KEY_ESCAPE)
                if not verify(is_instance_valid(host.modal) and not lens.is_visible_in_tree(),"return lens before closing"):return
            await key(KEY_ESCAPE)
            await wait_ready()
            if not verify(not is_instance_valid(host.modal) and node("ForwardingMark")==null,"desk closed before reload"):return
            if not verify(j.load_journey() and j.token()=="cici_forward:0","return to the saved inspection"):return
            host.campaign._open_paper(j.current_step())
        await settle(1.0)
        var mark:=host.modal.find_child("ForwardingMark",true,false) as Label
        var key_name:=reading.left(4)+"-"+str(visit)
        var stored:Dictionary=j.work("cici_forward").get("answer",{})
        print("STUB ",key_name," value=",JSON.stringify(mark.text if mark else "")," visible=",mark!=null and mark.is_visible_in_tree()," path=",str(mark.get_path()) if mark else "missing"," modal=",host.modal.name if is_instance_valid(host.modal) else "none"," state=",JSON.stringify(stored))
        await shot(_prefix+"-probe-"+key_name)
        verify(stored.get("exterior_restored",false) and stored.get("case_verified",false)==reading.begins_with("PIER"),"stored path "+key_name)
        if not verify(mark!=null,"present reading "+key_name):continue
        verify(root.find_children("ForwardingMark","Label",true,false).size()==1,"one mounted reading "+key_name)
        verify(mark.is_visible_in_tree(),"visible reading "+key_name)
        verify(mark.text==reading,"exact reading "+key_name)
        var words:=host.modal.find_child("DocumentInk",true,false) as RichTextLabel
        if not verify(words!=null,"ink for "+key_name):continue
        verify(words.is_visible_in_tree()==(visit==1),"movement note waits for the lens")
        if visit==0 and node("LoupeDock")!=null:await inspect_detail()
        await settle(.32)
        if not verify(is_instance_valid(words),"same sheet "+key_name):continue
        verify(words.is_visible_in_tree() and words.get_content_height()<=words.size.y,"legible note fits on the paper "+key_name)
        await shot(_prefix+"-"+reading.left(4)+"-"+str(visit))

func solve_insert(token:String)->bool:
    var j=host.campaign.journey
    var id:=token.get_slice(":",0)
    var code:String=Folio.CASES[token][0]
    if not verify(node("ObjectTab"+code)!=null,"available inside the host letter "+code):return false
    if node("EvidenceFolio")==null and not await click("ObjectTab"+code):return false
    _leaf=node("Object"+code)
    if not verify(is_instance_valid(_leaf),"open "+code):return false
    await shot(_prefix+"-start")
    var folio:Control=host.modal.case_page
    verify(folio.detail.get_line_count()<=3,"guide fits "+code)
    verify(folio.heading.get_minimum_size().x<=folio.heading.size.x,"title fits "+code)
    var first_lang:bool=_leaf.english
    host.preferences.values.language="zh" if first_lang else "en"
    host.modal.refresh_language()
    await settle(.1)
    verify(_leaf.english!=first_lang and _leaf.d.is_empty(),"switch languages "+code)
    host.preferences.values.language=_lang
    host.modal.refresh_language()
    if "--guided" in OS.get_cmdline_user_args():
        var origin:=root.size
        root.size=Vector2i(960,540)
        await settle(.21)
        for i in 38:
            if not _leaf._result.is_empty():break
            await click("Hint")
            if i==1:verify(not host.modal.answer.get("case_verified",false),"no answer after two hints "+code)
            if i==3:await shot(_prefix+"-assisted")
        await settle(.32)
        await shot(_prefix+"-guided-end")
        verify(host.modal.answer.get("case_verified",false) and host.modal.answer.get("case_assisted",false),"assisted route "+code)
        root.size=origin
        await key(KEY_ESCAPE)
        if continuous:return verify(node("EvidenceFolio")==null and node("CampaignPaper")!=null,"assistance returns to the original letter "+code)
        await key(KEY_ESCAPE)
        await wait_ready()
        return true
    verify(_leaf.is_visible_in_tree(),"sheet visible "+code)
    _steps=0
    await click("ExaminePrint")
    verify(_leaf.scale.x>1.0,"magnify the entire board")
    await click("ExaminePrint")
    verify(_leaf.scale==Vector2.ONE and _leaf.position.is_zero_approx(),"reset print without displacement")
    await click("Hint")
    if pace_checks:
        verify(_leaf.prompt()!=_leaf.message(),"first hint adds evidence "+code)
        host.preferences.values.language="zh" if _lang=="en" else "en"
        host.modal.refresh_language()
        verify(_leaf._stage==1 and folio.detail.text==_leaf.hints()[0],"language preserves the current clue "+code)
        host.preferences.values.language=_lang
        host.modal.refresh_language()
        verify(folio.detail.text==_leaf.hints()[0],"the clue survives switching back "+code)
    verify(_leaf._stage==1 and _leaf.d.is_empty(),"a hint never solves "+code)
    if code=="A2":
        if pace_checks:
            await move_keys(["tape"])
            await click("Hint")
            await click("Hint")
            verify(_leaf._stage==3 and not _leaf.d.is_empty(),"last hint before resetting")
            await click("ReplaceObjects")
            verify(_leaf._stage==0 and _leaf.d.is_empty(),"reset clears assistance")
            verify(folio.detail.text==_leaf.prompt() and not folio.detail.text.is_empty(),"reset restores the goal")
            await click("Hint")
            verify(_leaf._stage==1 and _leaf.d.is_empty(),"reset plus first hint never takes over")
        await move_keys(["tape","gap","tongs","scrap"])
        verify(_leaf.d.get("clean",false) and not _leaf.d.get("fixed",false),"remove a flake after premature tape")
        await click("UndoMove")
        verify(not _leaf.d.get("clean",false),"undo returns flake")
        await move_keys(["scrap"])
        if pace_checks:
            var frame:Transform2D=_leaf.get_global_transform_with_canvas()
            var blot:Vector2=frame*_leaf._hits[_leaf._index("blot")].rect.get_center()
            var mark:Vector2=frame*_leaf._stain_at()
            await slide_on_desk(blot,mark)
            verify(not _leaf.d.get("dry",false) and _leaf.d.get("tool","")=="blot","quick release selects the blotter without drying the ink")
            verify(("gold stripe" if _lang=="en" else "金线") in _leaf.message(),"a quick lift points back to the stain on the stripe")
            await shot(_prefix+"-quick-release")
            await click_at(mark)
            verify(_leaf.d.get("dry",false),"one tap on the same stain finishes blotting")
            await shot(_prefix+"-dry")
        else:
            await move_keys(["blot","corner"])
        await move_keys(["turn"])
        await shot(_prefix+"-flipped")
        await move_keys(["corner","gap"])
        verify(not _leaf.d.get("joined",false),"upside down stays loose")
        await move_keys(["turn"])
        await move_keys(["margin","peak_gap"])
        verify(_leaf._mask()==0,"the white margin does not fit the top")
        await move_keys(["margin_gap"])
        verify(_leaf._mask()==4 and not _leaf.d.joined,"bottom first, other two pieces still loose")
        verify(("白边" if _lang=="zh" else "white edges") in _leaf.message(),"a fitted piece points back to the printed tear")
        await shot(_prefix+"-margin")
        await move_keys(["tape","gap"])
        verify(not _leaf.d.get("fixed",false),"one piece cannot unlock the evidence")
    elif code=="H1":
        if pace_checks:
            await move_keys(["card","mark4","copy"])
            verify("MI··" in _leaf.message() and not _leaf.d.has("word") and not "PIER" in _leaf.message(),"partial letters, no guessed destination")
            await shot(_prefix+"-partial")
            await click("ReplaceObjects")
        var shift:Vector2=Vector2(170,212)-_leaf.START
        var at:Vector2=_leaf.get_global_transform_with_canvas()*(_leaf.START+Vector2(141,115))
        await slide_on_desk(at,at+shift)
        if pace_checks:
            verify(_leaf._aligned() and not _leaf._ready_word(),"four holes aligned before choosing how to record them")
            await shot(_prefix+"-aligned")
            await move_keys(["row0"])
            verify("MILL" in _leaf.message() and "PIER" in _leaf.message(),"compare the two visible spellings")
            verify(_leaf._ready_word() and ("不同" if _lang=="zh" else "differs") in _leaf.message(),"wrong index preserves the visible letters")
            await click("UndoMove")
            verify(_leaf._aligned() and not _leaf._ready_word(),"undo one lookup without moving the overlay")
            await move_keys(["row1"])
            verify(_leaf._ready_word() and _leaf.d.row==1,"direct index lookup without extra copy")
            await click("UndoMove")
            await move_keys(["copy"])
            await click("Hint")
            verify("OLD" in _leaf.message(),"copied letters lead to the prefix")
            await move_keys(["row1","mail","row0"])
            verify(not _leaf.d.get("mail",false),"switching the index cancels a pending tray transfer")
            await move_keys(["row1","mail","tray0"])
            verify("74" in _leaf.message() and not "47" in _leaf.message(),"notice reversed digits without printing the solution")
            await click("Hint")
            verify(("数字" if _lang=="zh" else "number") in _leaf.message(),"after copying, do not repeat the hole order")
        else:
            await move_keys(["copy","row1","mail","tray0"])
        verify(_leaf.d.get("word","")=="PIER" and _leaf._result=="","wrong tray keeps copied letters")
    elif code=="R1":
        await move_keys(["lamp"])
        verify(not _leaf.d.get("read",false),"partial impressions do not register the full number")
        await move_keys(["lamp"])
        verify(_leaf.d.get("read",false),"the visible ledger number is registered")
        await move_keys(["stub","shelf"])
        if pace_checks:
            await move_keys(["book2"])
            verify("B-72" in _leaf.message() and "B-27" in _leaf.message(),"only compare with the number already revealed under the lamp")
            await shot(_prefix+"-other-book")
            await move_keys(["shelf_return"])
        await move_keys(["book1"])
    if "--layouts" in OS.get_cmdline_user_args():
        await check_resizing(folio)
    await shot(_prefix+"-mid")
    verify(folio.detail.get_line_count()<=3,"feedback fits "+code)
    var saved:Dictionary=_leaf.d.duplicate(true)
    host.preferences.values.language="zh" if _lang=="en" else "en"
    host.modal.refresh_language()
    await settle(.18)
    verify(saved==_leaf.d and _leaf.english==(_lang=="zh"),"switch in progress preserves puzzle "+code)
    host.preferences.values.language=_lang
    host.modal.refresh_language()
    if not verify(not saved.is_empty(),"has a checkpoint "+code):return false
    await key(KEY_ESCAPE)
    if not verify(node("EvidenceFolio")==null and node("CampaignPaper")!=null,"Esc only closes the insert "+code):return false
    if not continuous:
        await key(KEY_ESCAPE)
        await wait_ready()
        if not verify(j.load_journey() and j.token()==token,"resume same event "+token):return false
        host.campaign._open_paper(j.current_step())
        await settle(.3)
    if not await click("ObjectTab"+code):return false
    _leaf=node("Object"+code)
    if not verify(is_instance_valid(_leaf),"reopen "+code):return false
    folio=host.modal.case_page
    verify(JSON.parse_string(JSON.stringify(saved))==JSON.parse_string(JSON.stringify(_leaf.d)),"restored puzzle "+code)
    match code:
        "A2":
            verify(_leaf._mask()==4 and _leaf._index("margin")==-1,"the bottom edge survives reopening")
            var space:Transform2D=_leaf.get_global_transform_with_canvas()
            var upper:Vector2=_leaf._transform(1,false)*Vector2(477,35)
            var peak_gap:Vector2=_leaf.BASE+Vector2(477,35)*_leaf.Z
            await slide_on_desk(space*upper,space*peak_gap)
            verify(_leaf._mask()==6 and not _leaf.d.joined,"upper and lower edges stay in place")
            await shot(_prefix+"-peak")
            await move_keys(["corner","gap"])
            verify(_leaf.d.get("joined",false) and not _leaf.d.get("fixed",false),"three actual fits precede taping")
            await click("UndoMove")
            verify(_leaf._mask()==6 and not _leaf.d.joined,"undo lifts only the last piece")
            await move_keys(["corner","gap"])
            await shot(_prefix+"-joined")
            if pace_checks:
                await click("Hint")
                verify(("粘牢" if _lang=="zh" else "slip") in _leaf.message(),"only the tape remains")
            await move_keys(["tape","gap"])
            await settle(.35)
            verify(not folio.note_paper.visible or not folio.detail.text.is_empty(),"no blank hint under the proof choices")
            await shot(_prefix+"-taped")
            await move_keys(["proof0","proof1"])
        "H1":await move_keys(["tray1"])
        "R1":
            if pace_checks:
                await move_keys(["peel"])
                verify(("编号对上" if _lang=="zh" else "number matches") in _leaf.prompt(),"match the jacket before opening")
                await move_keys(["open","voucher"])
                verify(_leaf.d.get("voucher",false) and not _leaf.d.get("l",false),"take the folded slip before the ticket")
                await shot(_prefix+"-slip-first")
                await move_keys(["left","l","slot_l","r","slot_r","carry","unfold"])
                verify(("折痕" if _lang=="zh" else "fold") in _leaf.message() and not ("晚场" if _lang=="zh" else "late show") in _leaf.message(),"first fold invites looking under the second, no show given away")
                await shot(_prefix+"-one-fold")
                await move_keys(["unfold","early","file"])
                verify(not _leaf.d.get("filed",false) and _leaf._result.is_empty(),"a wrong performance never files the receipt")
                await move_keys(["late","file","seal"])
            else:
                await move_keys(["peel","open","left","voucher","l","slot_l","r","slot_r","carry","unfold","unfold","late","file","seal"])
    await settle(.45)
    await shot(_prefix+"-finish")
    verify(folio.detail.get_line_count()<=3,"result fits "+code)
    if not verify(node("FileFinding")!=null,"solved "+code+" "+str(_leaf.d)):
        await key(KEY_ESCAPE)
        await key(KEY_ESCAPE)
        await wait_ready()
        return false
    await click("FileFinding")
    verify(host.modal.answer.get("case_verified",false) and j.token()==token,"no auto-delivery "+code)
    var copy:=State.new()
    copy.path=j.path
    verify(copy.load_journey() and copy.work(id).get("answer",{}).get("case_verified",false),"disk proof "+code)
    verify(Folio.finding(token,host.modal.answer,_lang=="en") in host.campaign._observed_facts(id,_lang=="en"),"recorded fact "+code)
    await shot(_prefix+"-back")
    if code=="R1" and not continuous:
        if not await click("PageNext"):return false
        await settle(.31)
        var ink:=node("DocumentInk") as RichTextLabel
        if not verify(is_instance_valid(ink),"the interview comes out of the programme"):return false
        var source:Dictionary=j.event(id).steps[0]
        var original:String=(source.pages_en if _lang=="en" else source.pages)[1]
        verify(ink.text==original.split("\n\n",true,1)[1],"one title and the unabridged interview")
        verify(ink.get_content_height()<=ink.size.y,"the last line of the interview fits without scrolling")
        await shot(_prefix+"-interview")
        await click("LoupeDock")
        await click_at(ink.get_global_rect().position+Vector2(70,ink.get_content_height()-12))
        verify(1 in host.modal.answer.seen,"the last line of the transcript is under the glass")
    if code=="A2" and not continuous:
        await click("LoupeDock")
        await click_at(node("InspectMark").get_global_rect().get_center())
        await shot("offer-seen")
        await click("LoupeDock")
    if code=="H1" and "--repeat-forwarding" in OS.get_cmdline_user_args():
        await check_forwarding("PIER · 47")
    if continuous:return true
    await key(KEY_ESCAPE)
    await wait_ready()
    return true

func check_resizing(folio:Control)->void:
    var original:=root.size
    var state:Dictionary=_leaf.d.duplicate(true)
    for pixels:Vector2i in [Vector2i(1920,1080),Vector2i(1600,900),Vector2i(1366,768),Vector2i(960,540)]:
        root.size=pixels
        await process_frame
        await process_frame
        await RenderingServer.frame_post_draw
        var label:=_prefix+" "+str(pixels)
        # ViewportTexture reports logical coordinates with canvas scaling.
        # Read the actual rendered pixels, including the 16:9 inset at 1366.
        var rendered:=root.get_texture().get_image().get_size()
        var expected:=Vector2i(1365,768) if pixels.x==1366 else pixels
        print("FOLIO_LAYOUT ",label," window=",root.size," image=",rendered)
        verify(root.size==pixels and rendered in [pixels,expected],"window matches "+label)
        var frames:Array[Rect2]=[]
        var clear:=true
        var bounds:=Rect2(Vector2.ZERO,Vector2(pixels)).grow(1)
        for control:Control in [folio.heading,folio.exit_tab,folio.zoom,folio.viewing,folio.detail,folio.undo,folio.reset,folio.guide]:
            var area:Rect2=root.get_final_transform()*control.get_global_rect()
            clear=clear and bounds.encloses(area)
            for other:Rect2 in frames:
                if other.intersects(area):clear=false
            frames.append(area)
        verify(clear,"paper and buttons clear "+label)
        verify(state==_leaf.d and folio.detail.get_line_count()<=3,"state and detail "+label)
        await shot(_prefix+"-width-"+str(pixels.x))
        var alternate:="zh" if _lang=="en" else "en"
        host.preferences.values.language=alternate
        host.modal.refresh_language()
        await process_frame
        await RenderingServer.frame_post_draw
        verify(_leaf.english==(alternate=="en") and state==_leaf.d,"language stays on current move "+label)
        verify(folio.heading.get_minimum_size().x<=folio.heading.size.x and folio.detail.get_line_count()<=3,"other language fits "+label)
        await shot(_prefix+"-width-"+str(pixels.x)+"-"+alternate)
        host.preferences.values.language=_lang
        host.modal.refresh_language()
    root.size=original
    await process_frame
    await process_frame

func move_keys(keys:Array)->void:
    for tag:String in keys:
        if _leaf._result!="":return
        if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
        var idx:int=_leaf._index(tag)
        if not verify(idx>=0,_prefix+" available "+tag+" "+str(_leaf.d)):return
        var rect:Rect2=_leaf._hits[idx].rect
        var point:=rect.get_center()
        for fx in [0.5,0.15,0.85]:
            for fy in [0.5,0.17,0.81]:
                if _leaf.target(point)!=tag:point=rect.position+rect.size*Vector2(fx,fy)
        if not verify(_leaf.target(point)==tag,_prefix+" unobstructed "+tag):return
        await click_at(_leaf.get_global_transform_with_canvas()*point)
        _steps+=1
        if _lang=="zh" and "--steps" in OS.get_cmdline_user_args():await shot(_prefix+"-%02d-"%_steps+tag)

# This path never injects a Godot event. A Windows client can exercise the
# real window or a tester can drag the same paper by hand.
func native_forwarding()->bool:
    var start:=Time.get_ticks_msec()
    var tab:=node("ObjectTabH1")
    if not verify(tab!=null,"H1 visible"):return false
    var at:=root.get_final_transform()*(tab.get_global_transform_with_canvas()*(tab.size*.5))
    var out:=FileAccess.open(evidence+"native.json",FileAccess.WRITE)
    out.store_string(JSON.stringify({"pid":OS.get_process_id(),"hwnd":DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE),"x":at.x,"y":at.y}))
    out.close()
    var recorded:={}
    while Time.get_ticks_msec()-start<45000:
        await process_frame
        if not is_instance_valid(host.modal):break
        var current:=node("ObjectH1")
        if current!=null:
            if not recorded.has("open"):
                recorded.open=true
                await shot("native-open")
            elif current.d.get("word","")=="PIER" and not recorded.has("copy"):
                recorded.copy=true
                await shot("native-copy")
            elif not current._result.is_empty() and not recorded.has("finish"):
                recorded.finish=true
                await shot("native-finish")
        elif recorded.has("finish"):
            await shot("native-back")
            break
    var found:bool=host.campaign.journey.work("cici_forward").get("answer",{}).get("case_verified",false)
    return verify(found and recorded.size()==3 and node("ObjectH1")==null,"native H1 drag, copy, file and return")

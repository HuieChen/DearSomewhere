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

# Optional exploration and shorter casting route. Keep the original individual stickers covered.
var pace_checks:bool="--qa-pace" in OS.get_cmdline_user_args()
var pair_shortcut:bool="--qa-pair" in OS.get_cmdline_user_args()
var continuous:=false
var inspected:Dictionary={}

func before_extract()->bool:
    return continuous and host.campaign.journey.token()=="war_letter:1"

func inspect_insert(token:String)->bool:
    if not continuous or token not in Folio.CASES or inspected.has(token):return true
    _prefix=_lang+"-"+Folio.CASES[token][0]
    await shot(_prefix+"-entry")
    if not await solve_insert(token):return false
    inspected[token]=true
    print("FILED_INSERT ",token," ",_prefix," ",host.campaign.journey.path)
    return true

func check_inserts()->void:
    if continuous:
        for token:String in Folio.CASES:
            verify(inspected.has(token),"filed during continuous journey "+token)

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if "--qa-v5" in args:
        continuous=true
        _lang="en" if "--english" in args else "zh"
        await super.run()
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
    if code=="W":j.state.events[id].choices["0"]={"seen":[0]}
    if code=="G1":
        j.state.flags.maya_letter_permission=true
        j.state.flags.maya_letter_read=true
        j.state.events.maya_fracture.done=true
        j.state.events.maya_fracture.step=2
        j.state.evidence.maya_photo="在书店。"
    if code=="S1":j.remember(id,"answer",{"extracted":true,"flap_open":true})
    if event.steps[index].place=="bookstore" and host.view!="bookstore":
        host._shop_room("bookstore")
        await wait_ready()
    if not verify(j.token()==token,"valid token "+token):return false
    host.campaign._open_paper(j.current_step())
    await settle(.42)
    await shot(_prefix+"-entry")
    if "--native" in OS.get_cmdline_user_args():
        return await native_forwarding()
    return await solve_insert(token)

func solve_insert(token:String)->bool:
    var j=host.campaign.journey
    var id:=token.get_slice(":",0)
    var code:String=Folio.CASES[token][0]
    if not await click("ObjectTab"+code):return false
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
        if code=="W":
            await key(KEY_RIGHT)
            await key(KEY_ENTER)
            verify(_leaf.d.get("number",false),"keyboard marks old number")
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
        if code in ["W","R1"]:verify(_leaf.prompt()!=_leaf.message(),"first hint adds evidence "+code)
        host.preferences.values.language="zh" if _lang=="en" else "en"
        host.modal.refresh_language()
        verify(_leaf._stage==1 and folio.detail.text==_leaf.hints()[0],"language preserves the current clue "+code)
        host.preferences.values.language=_lang
        host.modal.refresh_language()
        verify(folio.detail.text==_leaf.hints()[0],"the clue survives switching back "+code)
    verify(_leaf._stage==1 and _leaf.d.is_empty(),"a hint never solves "+code)
    if code=="W":
        await move_keys(["old","title","vacant"])
        if pace_checks:
            verify(_leaf.d.get("title",false) and not _leaf.d.has("number"),"title alone cannot settle an address")
            verify(("改过" if _lang=="zh" else "changed") in _leaf.message(),"one remaining external clue")
        verify(not _leaf.d.has("match"),"cannot skip comparing both marks")
    elif code=="A2":
        if pace_checks:
            await move_keys(["tape"])
            await click("Hint")
            await click("Hint")
            verify(_leaf._stage==3 and not _leaf.d.is_empty(),"last hint before resetting")
            await click("ReplaceObjects")
            verify(_leaf._stage==0 and _leaf.d.is_empty(),"reset clears assistance")
            await click("Hint")
            verify(_leaf._stage==1 and _leaf.d.is_empty(),"reset plus first hint never takes over")
        await move_keys(["tape","gap","tongs","scrap"])
        verify(_leaf.d.get("clean",false) and not _leaf.d.get("fixed",false),"remove a flake after premature tape")
        await click("UndoMove")
        verify(not _leaf.d.get("clean",false),"undo returns flake")
        await move_keys(["scrap","blot","corner","turn","corner","gap"])
        verify(not _leaf.d.get("joined",false),"upside down stays loose")
        await move_keys(["turn"])
    elif code=="H1":
        var shift:Vector2=_leaf.FIRST+Vector2.ONE*_leaf.CELL-_leaf.OFFSET-_leaf.START
        var at:Vector2=_leaf.get_global_transform_with_canvas()*_leaf.START+Vector2(141,190)
        await slide_on_desk(at,at+shift)
        if pace_checks:
            await move_keys(["copy"])
            await click("Hint")
            verify("OLD" in _leaf.message(),"copied letters lead to the prefix")
            await move_keys(["row1","mail","row0"])
            verify(not _leaf.d.get("mail",false),"switching the index cancels a pending tray transfer")
            await move_keys(["row1","mail","tray0"])
            await click("Hint")
            verify(("数字" if _lang=="zh" else "number") in _leaf.message(),"after copying, do not repeat the hole order")
        else:
            await move_keys(["copy","row1","mail","tray0"])
        verify(_leaf.d.get("word","")=="PIER" and _leaf._result=="","wrong tray keeps copied letters")
    elif code=="R1":
        await move_keys(["lamp","lamp","stub","shelf","book1"])
    elif code=="G1":
        await move_keys(["photo"])
        if pace_checks:
            await click("Hint")
            verify(("合照" if _lang=="zh" else "photograph") in _leaf.message(),"return the print before working the rails")
        await shot(_prefix+"-print")
        await move_keys(["photo","frame","slot","tile1","tile0"])
    else:
        await move_keys(["hire","frame0","g","frame0"])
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
        "W":
            await move_keys(["number","current","vacant","old"])
        "A2":
            if pace_checks:
                await move_keys(["corner","gap"])
                await click("Hint")
                verify(("粘牢" if _lang=="zh" else "slip") in _leaf.message(),"only the tape remains")
                await move_keys(["tape","gap","proof0","proof1"])
            else:
                await move_keys(["corner","gap","tape","gap","proof0","proof1"])
        "H1":await move_keys(["tray1"])
        "R1":
            if pace_checks:
                await move_keys(["peel"])
                verify(("编号对上" if _lang=="zh" else "number matches") in _leaf.prompt(),"match the jacket before opening")
                await move_keys(["open","left","voucher","l","slot_l","r","slot_r","carry","unfold","unfold","late","file","seal"])
            else:
                await move_keys(["peel","open","left","voucher","l","slot_l","r","slot_r","carry","unfold","unfold","late","file","seal"])
        "G1":
            await move_keys(["mail"])
            await turn_emerging_tag()
            if pace_checks:
                await move_keys(["pouch"])
                await click("Hint")
                verify(("手续" if _lang=="zh" else "last mark") in _leaf.message(),"one final stamp after filing")
                await move_keys(["stamp"])
            else:
                await move_keys(["pouch","stamp"])
        "S1":
            await move_keys(["key","frame1","g","frame1","night","frame2","r","frame2","g","frame2","post","frame3","r","frame3","g","frame3"])
            await shot(_prefix+"-boss")
            await move_keys(["keep"])
            var scenes:=["bag","beach","blame","show"]
            for i in 4:
                var panel:="frame"+str(i)
                if pair_shortcut:
                    await move_keys([scenes[i],panel,"pair",panel])
                    verify(int(_leaf._panels()[i].cast)==3,"both actors in one move")
                    if i==0:
                        await shot(_prefix+"-duo-start")
                        await move_keys(["r",panel])
                        verify(int(_leaf._panels()[i].cast)==2,"either actor can still be removed")
                        await click("UndoMove")
                        verify(int(_leaf._panels()[i].cast)==3,"restore the pair without losing the panel")
                else:
                    await move_keys([scenes[i],panel,"g",panel,"r",panel])
            await move_keys(["lens","frame1"])
            verify(_leaf._replay().won,"proof in second frame")
            await move_keys(["lens","frame0"])
            verify(not _leaf._replay().won,"earlier exposure removes apology")
            await click("UndoMove")
            await move_keys(["keep"])
    await settle(.45)
    await shot(_prefix+"-finish")
    verify(folio.detail.get_line_count()<=3,"result fits "+code)
    if not verify(node("FileFinding")!=null,"solved "+code+" "+str(_leaf.d)):
        await key(KEY_ESCAPE)
        await key(KEY_ESCAPE)
        await wait_ready()
        return false
    await click("FileFinding")
    if code=="W":
        await wait_ready()
        verify(j.token()=="war_letter:2" and j.state.flags.get("war_sealed",false),"take the sealed envelope to Arthur")
        var receipt:=State.new()
        receipt.path=j.path
        verify(receipt.load_journey() and j.PublicRoute.proven(receipt.state.events[id].choices.get("1",{})),"reload after sealed submit")
        verify("nineteen" not in JSON.stringify(j.state.evidence) and "十九" not in JSON.stringify(j.state.evidence),"no private evidence")
        verify("拆开" not in JSON.stringify(j.current_step().turns) and "opened it" not in JSON.stringify(j.current_step().turns),"sealed conversation")
        await shot(_prefix+"-back")
        if is_instance_valid(host.modal):await key(KEY_ESCAPE)
        await wait_ready()
        return true
    verify(host.modal.answer.get("case_verified",false) and j.token()==token,"no auto-delivery "+code)
    var copy:=State.new()
    copy.path=j.path
    verify(copy.load_journey() and copy.work(id).get("answer",{}).get("case_verified",false),"disk proof "+code)
    verify(Folio.finding(token,host.modal.answer,_lang=="en") in host.campaign._observed_facts(id,_lang=="en"),"recorded fact "+code)
    await shot(_prefix+"-back")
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

# Tap the leading edge as soon as the card is painted, before it settles.
# This covers both the right-hand edge and the absence of a ghost hit box
# to the left. No direct writes to the album state.
func turn_emerging_tag()->void:
    var index:int=_leaf._index("mail")
    if not verify(index>=0,"moving envelope visible"):return
    await click_at(_leaf.get_global_transform_with_canvas()*_leaf._hits[index].rect.get_center())
    for i in 90:
        await process_frame
        if _leaf._index("tag")>=0:break
    index=_leaf._index("tag")
    if not verify(index>=0,"route card appears without another pointer motion"):return
    var bounds:Rect2=_leaf._hits[index].rect
    var free_edge:=bounds.get_center()+Vector2(bounds.size.x*.39,0)
    var center:Vector2=_leaf._tag_center()
    if bounds.get_center().x>center.x+36:
        verify(_leaf.target(center-Vector2(bounds.size.x*.45,0))!="tag","no invisible hit at the resting edge")
    var point:Vector2=root.get_final_transform()*(_leaf.get_global_transform_with_canvas()*free_edge)
    var move:=InputEventMouseMotion.new()
    move.position=point
    move.global_position=point
    Input.parse_input_event(move)
    var button:=InputEventMouseButton.new()
    button.position=point
    button.global_position=point
    button.pressed=true
    button.button_index=MOUSE_BUTTON_LEFT
    Input.parse_input_event(button)
    await settle(.33)
    var now:int=_leaf._index("tag")
    verify(now>=0 and _leaf._hits[now].rect.has_point(free_edge),"pressed paper stays under the pointer")
    await shot(_prefix+"-press")
    var up:=button.duplicate() as InputEventMouseButton
    up.pressed=false
    Input.parse_input_event(up)
    await settle(.45)
    verify(_leaf.d.get("back",false),"turn the card from its exposed moving edge")
    print("ALBUM_EDGE ",_prefix," dx=",bounds.get_center().x-center.x," back=",_leaf.d.get("back",false))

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
        if _prefix.ends_with("G1"):await settle(.18)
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

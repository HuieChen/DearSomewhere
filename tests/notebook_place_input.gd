extends "res://tests/five_day_playthrough.gd"
## Real desk, cover, page corners and keys. No direct calls to page turns.
const Notebook = preload("res://scripts/campaign/grandma_notebook.gd")
var turns := 0
var journal_rows := []

func pointer(at:Vector2, index:MouseButton, down:bool)->void:
    var event:=InputEventMouseButton.new()
    event.position=at
    event.global_position=at
    event.button_index=index
    event.pressed=down
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if down and index==MOUSE_BUTTON_LEFT else 0
    root.push_input(event,true)
    await process_frame

func move_to(at:Vector2)->void:
    var event:=InputEventMouseMotion.new()
    event.position=at
    event.global_position=at
    event.button_mask=MOUSE_BUTTON_MASK_LEFT
    root.push_input(event,true)
    await process_frame

func wheel(up:=false)->void:
    var where:=Vector2(955,530)
    var kind:=MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
    await pointer(where,kind,true)
    await pointer(where,kind,false)

func current()->int:
    var book=node("GrandmaNotebookReader")
    return book._page if book else -1

# Compare the held leaf with the same stationary spread. Just finding a
# turn node cannot tell us whether the renderer culled its mesh.
func check_held_leaf() -> void:
    if DisplayServer.get_name()=="headless":return
    var reader=node("GrandmaNotebookReader")
    if not verify(reader!=null and is_instance_valid(reader._sheet),"drag has a physical leaf"):return
    var leaf:Control=reader._sheet
    await RenderingServer.frame_post_draw
    var first:=root.get_texture().get_image()
    first.save_png(evidence+"pull.png")
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var held:=root.get_texture().get_image()
    held.save_png(evidence+"held.png")
    leaf.hide()
    await RenderingServer.frame_post_draw
    var empty:=root.get_texture().get_image()
    leaf.show()
    var early:=0
    var later:=0
    var count:=0
    for y in range(held.get_height()/6,held.get_height()*5/6,4):
        for x in range(held.get_width()/2,held.get_width()*3/4,4):
            var under:=empty.get_pixel(x,y).get_luminance()
            if absf(first.get_pixel(x,y).get_luminance()-under)>.05:early+=1
            if absf(held.get_pixel(x,y).get_luminance()-under)>.05:later+=1
            count+=1
    print("HELD_LEAF ",early," ",later," ",count," angle ",reader._pulled," origin ",leaf.get_global_transform_with_canvas().origin)
    verify(early>count*.045 and later>count*.045,"visible curl on initial and held frames at reading scale")

func open_again()->bool:
    await key(KEY_J)
    if not verify(is_instance_valid(node("JournalCoverEdge")),"J opens owned notebook"):return false
    if node("JournalClasp").is_visible_in_tree():
        await click("JournalClasp")
        await settle(.28)
    await click("JournalCoverEdge")
    await settle(.68)
    return verify(node("JournalNext").is_visible_in_tree(),"real cover opened")

func without_seen(state:Dictionary)->String:
    var snapshot:Dictionary=state.duplicate(true)
    snapshot.flags.erase("notebook_seen")
    return JSON.stringify(snapshot)

func interrupt_turn(day:int,leaf:int)->void:
    var j=host.campaign.journey
    var bit:=1<<leaf
    var label:="day %d interrupted turn "%day
    verify(current()==leaf and node("JournalTurningPaper")!=null,label+"started")
    verify((int(j.state.flags.get("notebook_seen",0)) & bit)==0,label+"not read on release")
    var language:String=host.preferences.values.language
    if day in [1,3,5]:
        host.preferences.set_value("language","en" if language=="zh" else "zh")
    else:
        # Pick up the opposite corner before the first turn settles, then let go.
        var edge:=node("JournalPrevious").get_global_rect().get_center()
        await pointer(edge,MOUSE_BUTTON_LEFT,true)
        await move_to(edge+Vector2(32,0))
        await pointer(edge+Vector2(32,0),MOUSE_BUTTON_LEFT,false)
        verify(node("GrandmaNotebookReader")._returning,label+"reverse pull cancelled")
    await settle(.48)
    verify(current()==leaf and node("JournalTurningPaper")==null,label+"paper settled")
    verify(node("JournalLeafContent").get_meta("entry_id")==Notebook.entry_at(leaf).id,label+"correct ink")
    var seen:=int(j.state.flags.get("notebook_seen",0))
    verify((seen & bit)!=0,label+"read after settling")
    var saved=load("res://scripts/campaign/five_day_state.gd").new()
    saved.path=j.path
    verify(saved.load_journey() and not saved.recovered_backup and int(saved.state.flags.get("notebook_seen",0))==seen,label+"read marks survive reload")
    verify(Notebook.next_unread(j.state)==(leaf+1 if day==5 else -1),label+"only exposed entries count")
    if language!=host.preferences.values.language:
        host.preferences.set_value("language",language)

func check_day(day:int)->bool:
    var j=host.campaign.journey
    j.state.day=day
    var first:=0 if day==1 else int(Notebook.COUNTS[day-2])
    var limit:int=Notebook.COUNTS[day-1]-1
    var label:="day %d "%day
    if not await open_again():return false
    verify(current()==0,label+"new day has no stale bookmark")
    await click("JournalDay%d"%day)
    await settle(.15)
    verify(current()==first,label+"select first unlocked page for today")
    var snapshot:=without_seen(j.state)
    var start:=node("JournalNext").get_global_rect().get_center()
    var before:=turns
    await pointer(start,MOUSE_BUTTON_LEFT,true)
    await move_to(start+Vector2(-4,100))
    await pointer(start+Vector2(-4,100),MOUSE_BUTTON_LEFT,false)
    verify(current()==first and turns==before,label+"vertical slip is neither a click nor a turn")
    await pointer(start,MOUSE_BUTTON_LEFT,true)
    await move_to(start-Vector2(285,5))
    verify(current()==first and node("JournalTurningPaper")!=null,label+"page follows finger before release")
    if day==5:await check_held_leaf()
    await move_to(start-Vector2(19,0))
    await pointer(start-Vector2(19,0),MOUSE_BUTTON_LEFT,false)
    await settle(.3)
    verify(current()==first and turns==before and node("JournalTurningPaper")==null,label+"pull back restores silently")
    verify(Notebook.next_unread(j.state)==first+1,label+"preview leaves the next entry unread")
    await pointer(start,MOUSE_BUTTON_LEFT,true)
    await move_to(start-Vector2(165,5))
    await pointer(start-Vector2(185,2),MOUSE_BUTTON_LEFT,false)
    if "--interrupt-turns" in OS.get_cmdline_user_args():
        await interrupt_turn(day,first+1)
    else:
        await settle(.39)
    verify(current()==first+1 and turns==before+1,label+"corner drag turns once")
    var dragged:=current()
    if current()!=first+1:
        await click("JournalNext")
        await settle(.18)
    var end_pos:=node("JournalPrevious").get_global_rect().get_center()
    await pointer(end_pos,MOUSE_BUTTON_LEFT,true)
    await move_to(end_pos+Vector2(310,16))
    await pointer(end_pos+Vector2(310,16),MOUSE_BUTTON_RIGHT,true)
    await pointer(end_pos+Vector2(310,16),MOUSE_BUTTON_RIGHT,false)
    await pointer(end_pos+Vector2(310,16),MOUSE_BUTTON_LEFT,false)
    await settle(.38)
    verify(current()==first+1,label+"right click cancels backward drag")
    await pointer(end_pos,MOUSE_BUTTON_LEFT,true)
    await move_to(end_pos+Vector2(130,3))
    await pointer(end_pos+Vector2(130,3),MOUSE_BUTTON_LEFT,false)
    await settle(.38)
    verify(current()==first,label+"backward drag turns once")
    if current()!=first:
        await key(KEY_LEFT)
        await settle(.18)
    await wheel()
    await wheel()
    await wheel()
    await settle(.42)
    verify(current()==first+1,label+"wheel burst stays on the next sheet")
    var wheeled:=current()
    if current()!=first+1:
        await click("JournalNext")
        await settle(.2)
    if day==5:
        if "--interrupt-turns" in OS.get_cmdline_user_args():
            await wheel()
            verify(current()==limit-1 and node("JournalTurningPaper")!=null,label+"turn before putting away")
            await key(KEY_J)
            await settle(.25)
            verify(not is_instance_valid(host.modal) and Notebook.next_unread(j.state)==limit-1,label+"closing mid-turn leaves the entry unread")
            if not await open_again():return false
            verify(current()==limit-1 and Notebook.next_unread(j.state)==limit,label+"reopening credits the exposed bookmark")
        else:
            await key(KEY_PAGEDOWN)
        await key(KEY_PAGEDOWN)
        await settle(.3)
        verify(not j.state.flags.get("farewell_page",false),label+"reading the last page before the suitcase cannot finish the farewell")
    before=turns
    await wheel()
    verify(current()==limit and turns==before,label+"no unlock or sound past boundary")
    var ribbon:=node("JournalDay%d"%day) as Button
    verify(ribbon!=null and ribbon.get_theme_stylebox("normal") is StyleBoxTexture,label+"the selected bookmark keeps its cut edge after paging")
    await shot("day-%d-last"%day)
    await key(KEY_J)
    await settle(.25)
    var closed:=not is_instance_valid(host.modal)
    verify(closed,label+"J puts book away")
    if not closed:
        await key(KEY_ESCAPE)
        await settle(.27)
    if not await open_again():return false
    verify(current()==limit,label+"last reading place after reopening")
    journal_rows.append({"day":day,"first":first,"dragged":dragged,"wheel":wheeled,"closed":closed,"resumed":current()})
    verify(snapshot==without_seen(j.state),label+"only the read marks may change")
    await wheel(true)
    await settle(.38)
    verify(current()==limit-1,label+"wheel up")
    await click("CloseGrandmaNotebook")
    await settle(.27)
    return verify(not is_instance_valid(host.modal),label+"cross returns to room")

func compare_from_map()->void:
    var j=host.campaign.journey
    if not verify(j.new_journey(),"start a separate letter comparison"):return
    j.state.intro_seen=true
    var grandma:Dictionary=j.state.events.grandmother
    grandma.done=true
    grandma.step=j.event("grandmother").steps.size()
    j.state.evidence.notebook="外婆的本子"
    var letter:Dictionary=j.state.events.mayor
    letter.collected=true
    letter.step=1
    letter.choices["0"]={"seen":[0]}
    if not verify(j.select("mayor") and host.campaign.can_excerpt(),"letter is ready for comparison"):return
    host.campaign.mount()
    await wait_ready()
    await key(KEY_M)
    await settle(.32)
    if not verify(node("MapInspection")!=null,"M opens a map for the held letter"):return
    if not await open_again():return
    await wheel()
    await settle(.42)
    if not await click("CopyJournalParagraph04"):return
    var mark:Dictionary=host.campaign.current_excerpt()
    if not verify(mark.get("page")==1 and mark.get("paragraph")==4,"mark an actual passage on page two"):return
    await wheel(true)
    await settle(.42)
    verify(current()==0,"leave the marked spread")
    await key(KEY_J)
    await settle(.32)
    if not verify(node("MapInspection")!=null,"J restores the map instead of closing the room"):return
    await key(KEY_J)
    await settle(.85)
    if not verify(current()==1 and node("CopyJournalParagraph04")!=null,"letter excerpt wins over the reading place"):return
    verify(node("CopyJournalParagraph04").get_node("ExcerptMark").visible,"the chosen passage stays marked")
    var corner:=node("JournalPrevious").get_global_rect().get_center()
    await pointer(corner,MOUSE_BUTTON_LEFT,true)
    await move_to(corner+Vector2(395,0))
    await key(KEY_ENTER)
    if not verify(current()==1 and node("JournalTurningPaper")!=null,"Enter cannot activate the focused close button during a pull"):return
    await key(KEY_ESCAPE)
    await pointer(corner+Vector2(395,0),MOUSE_BUTTON_LEFT,false)
    verify(current()==1 and host.campaign.current_excerpt()==mark,"cancelled turn keeps the selected quote")
    await shot("letter-comparison")
    await key(KEY_J)
    await settle(.32)
    verify(node("MapInspection")!=null and j.load_journey() and host.campaign.current_excerpt()==mark,"reloaded map keeps the exact selected quote")
    await key(KEY_ESCAPE)
    await settle(.3)

func run()->void:
    if not "--isolated-save" in OS.get_cmdline_user_args() or evidence.is_empty():quit(2);return
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/book-only.json"
    verify(j.new_journey(),"isolated journey")
    j.state.intro_seen=true
    host._post_office_room(1)
    await settle(.4)
    await key(KEY_J)
    verify(not is_instance_valid(host.modal),"no book before gift")
    j.state.evidence.notebook="外婆的本子"
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind=="journal_turn":turns+=1)
    for day in range(5 if "--last-leaf" in OS.get_cmdline_user_args() else 1,6):
        if not await check_day(day):break
        if "--baseline" in OS.get_cmdline_user_args():break
    if journal_rows.size()==5:
        verify(j.save() and j.load_journey(),"fresh load of isolated state")
        if await open_again():
            verify(current()==0,"reload doesn't inherit a transient place")
            await click("JournalDay5")
            await settle(.2)
            var where:=node("JournalNext").get_global_rect().get_center()
            await pointer(where,MOUSE_BUTTON_LEFT,true)
            await move_to(where-Vector2(250,0))
            root.focus_exited.emit()
            await pointer(where-Vector2(250,0),MOUSE_BUTTON_LEFT,false)
            verify(current()==8 and node("JournalTurningPaper")==null,"losing focus cancels the active pull")
            await pointer(where,MOUSE_BUTTON_LEFT,true)
            await move_to(where-Vector2(260,0))
            host.preferences.set_value("language","en" if host.preferences.values.language=="zh" else "zh")
            await pointer(where-Vector2(260,0),MOUSE_BUTTON_LEFT,false)
            await settle(.32)
            verify(current()==8 and node("JournalTurningPaper")==null,"language switch during drag keeps the original leaf")
            await pointer(where,MOUSE_BUTTON_LEFT,true)
            await move_to(where-Vector2(270,0))
            await key(KEY_ESCAPE)
            await pointer(where-Vector2(250,0),MOUSE_BUTTON_LEFT,false)
            await settle(.28)
            verify(current()==8 and node("JournalTurningPaper")==null,"Escape cancels active drag only")
            await key(KEY_ESCAPE)
            await settle(.23)
            verify(not is_instance_valid(host.modal),"second Escape closes the book")
        await compare_from_map()
    print("VIEWPORT ",root.size," rendered ",root.get_texture().get_size())
    print("READING_PLACE ",checks," failures=",errors.size()," ",journal_rows)
    FileAccess.open(evidence+"place.json",FileAccess.WRITE).store_string(JSON.stringify({"rows":journal_rows,"turns":turns,"checks":checks,"failures":errors}))
    host.sound.shutdown()
    await settle(.4)
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)


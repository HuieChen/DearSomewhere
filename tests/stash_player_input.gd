extends "res://tests/resident_detours.gd"
## Rendered, routed input from the second-day checkpoint. Use --food-stash.
## Add --qa-grip-exit for a short pull (zh) or diagonal pull (en) at the gap.
## No direct moves or injected solutions. The old-build probe logs the same gestures.

var ordinary_pages:Array=[]
var followup_pages:Array=[]
var page_count:=0
var asked:=false

# Check the rendered pages against the authored turns independently of the
# runtime round_line filter. English and Chinese exercise opposite choices.
func click(id:String)->bool:
    if id!="AdvanceDialogue" or journey.token()!="food_application:2" or node("ReadDialogue")==null:
        return await super.click(id)
    var language:="en" if english else "zh"
    var step:Dictionary=journey.current_step()
    if ordinary_pages.is_empty():
        var expected:Array=step.turns.duplicate()
        expected.remove_at(14) # Only Arthur's answer to the optional question is held back.
        ordinary_pages=host.campaign._dialogue_pages(expected,language)
        followup_pages=host.campaign._dialogue_pages([step.turns[14]],language)
    var pages:Array=followup_pages if asked else ordinary_pages
    var index:=int(host.modal.get_meta("campaign_page"))
    if not verify(index<pages.size(),"only expected pages appear"):return false
    var page:Dictionary=pages[index]
    var speaker:=node("Speaker") as Label
    var spoken:=node("SpokenLine") as RichTextLabel
    # The authored cast ID is localised, the on-screen name is always Siri.
    var displayed:String="Siri" if page.speaker in ["小浣熊","Raccoon"] else page.speaker
    verify(speaker.text==displayed and spoken.get_parsed_text().strip_edges()==str(page.text).strip_edges(),"original speaker and ink on page %d"%index)
    verify(not journey.heard_mail_detail("music_home") and not journey.state.evidence.has("arthur_thursday"),"no note before the exchange ends")
    print("STASH_DIALOGUE ",language," optional=",asked," page=",index," ",speaker.text," ",spoken.get_parsed_text())
    if speaker.text in ["海鸥","Gull"]:await shot("gull")
    if asked:await shot("arthur-answer-%d"%index)
    var ask:=node("AskResident") as Button
    var offered:bool=not asked and index==pages.size()-1
    verify(ask!=null and ask.is_visible_in_tree()==offered,"the follow-up belongs to the final round page only")
    page_count+=1
    if offered and ask!=null:
        verify(ask.text==step.optional_question[int(english)] and not ask.get_global_rect().intersects(spoken.get_global_rect()),"Arthur's topic stays clear of his reply")
        await shot("arthur-question")
        if english!=("--other-choice" in OS.get_cmdline_user_args()):
            asked=true
            return await super.click("AskResident")
    return await super.click(id)

func check_conversation()->void:
    var question_expected:=english!=("--other-choice" in OS.get_cmdline_user_args())
    verify(asked==question_expected and page_count==ordinary_pages.size()+(followup_pages.size() if asked else 0),"all and only chosen pages were heard")
    verify(journey.state.evidence.has("arthur_thursday") and journey.heard_mail_detail("music_home"),"both shared clues survive the exchange")
    var aside:String=journey.event("food_application").steps[2].turns[14]["en" if english else "zh"]
    verify(not JSON.stringify(journey.state).contains(aside),"the optional aside never becomes a delivery record")

func mouse_at(point:Vector2,pressed:bool,button:MouseButton=MOUSE_BUTTON_LEFT)->void:
    var mouse:=InputEventMouseButton.new()
    mouse.position=root.get_final_transform()*point
    mouse.global_position=mouse.position
    mouse.button_index=button
    mouse.pressed=pressed
    Input.parse_input_event(mouse)
    await process_frame

func tap(point:Vector2)->void:
    await mouse_at(point,true)
    await mouse_at(point,false)
    await process_frame

func quick_key(code:Key,ctrl:=false)->void:
    for down in [true,false]:
        var k:=InputEventKey.new()
        k.keycode=code
        k.physical_keycode=code
        k.ctrl_pressed=ctrl
        k.pressed=down
        Input.parse_input_event(k)
        await process_frame

func pull_to(point:Vector2)->void:
    var motion:=InputEventMouseMotion.new()
    motion.position=root.get_final_transform()*point
    motion.global_position=motion.position
    motion.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(motion)
    await process_frame

func cancel_move(board,how:String)->void:
    var carton:=node("StashPiece6")
    var start:=carton.position
    var point:=carton.get_global_rect().get_center()
    await mouse_at(point,true)
    await pull_to(point-Vector2(82,3))
    verify(carton.position.x<start.x and board.positions[6]==13,how+" preview follows the grip without saving")
    match how:
        "escape":await quick_key(KEY_ESCAPE)
        "right":
            await mouse_at(point,true,MOUSE_BUTTON_RIGHT)
            await mouse_at(point,false,MOUSE_BUTTON_RIGHT)
        "focus":board.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await mouse_at(point-Vector2(82,3),false)
    await settle(.22)
    verify(node("StashBoard")==board and carton.position==start and board.positions[6]==13 and board.history.is_empty(),how+" cancels only the grip")

func check_note(board)->void:
    for label:Label in [board.goal,board.hint]:
        verify(label.get_line_count()==1 and board.note.get_global_rect().encloses(label.get_global_rect()),"the paper holds "+label.text)
    verify(not board.note.get_global_rect().intersects(board.GAP),"paper stays clear of the exit")

func open_stash_carton()->bool:
    if not await super.open_stash_carton():return false
    if "--before" in OS.get_cmdline_user_args():return true
    await process_frame
    var title:=node("StashTitle") as Label
    var board=node("StashBoard")
    if not verify(title!=null and title.get_line_count()==1 and title.get_rect().end.y<=board.ORIGIN.y,"single line of ink stays above the first row"):return false
    verify(not title.get_rect().intersects(node("StashClose").get_rect()),"the close tab is clear of the title")
    verify(title.get_minimum_size().x<=title.size.x and title.position.x>=538,"the full heading fits the tray")
    return true

func stash_route()->void:
    root.size=Vector2i(960,540) if english else Vector2i(1024,576)
    if "--full" in OS.get_cmdline_user_args():
        await super.stash_route()
        check_conversation()
    else:await play_stash()
    if is_instance_valid(host._street_road) and is_instance_valid(host._street_road.field_sound):
        host._street_road.field_sound.shutdown()
    host.sound.shutdown()
    var until:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<until:await process_frame
    verify(not host.sound.has_pending_playbacks(),"retire game audio before the fixture frees its host")
    await settle(.15)

func play_suggestions(board)->void:
    var peek:=node("StashOneHint")
    if not verify(peek!=null,"optional hint in tray"):return
    verify(not board.TRAY.intersects(peek.get_rect()) and not peek.get_rect().intersects(board.undo.get_rect()),"clear of tray and undo")
    await shot("untouched")
    # Interrupt a search, deliberately move a different piece and continue.
    await tap(peek.get_global_rect().get_center())
    await tap(board.pieces[1].get_global_rect().get_center())
    verify(not board.is_processing() and board.selected==1,"fresh input supersedes a hint")
    await quick_key(KEY_DOWN)
    await settle(.28)
    if not verify(board.positions[1]==4,"alternative opening move"):return
    var clock:=Time.get_ticks_msec()
    for i in 65:
        var before:Array=board.positions.duplicate()
        var history:Array=board.history.duplicate(true)
        var now:=Time.get_ticks_msec()
        if not await click("StashOneHint"):return
        while board.is_processing() and Time.get_ticks_msec()-now<9000:await process_frame
        if not verify(board.positions==before and board.history==history,"hint neither moves nor stores anything"):return
        var offset:Vector2i=board.suggested_step
        if not verify(offset in board.landing.values() and offset.length_squared()==1,"one reachable step "+str(i)):return
        var target:Rect2=board.landing.find_key(offset)
        check_note(board)
        if i==0 or i==10 or target==board.GAP:
            print("STEP ",i," ",board.hint.text," ms=",Time.get_ticks_msec()-now)
            await shot("suggest-"+str(i))
        await tap(board.get_global_transform_with_canvas()*target.get_center())
        await settle(.19)
        if target==board.GAP:
            print("TRAY_EXIT ",i+1," steps in ",Time.get_ticks_msec()-clock,"ms")
            await settle(.85)
            verify(node("StashBoard")==null and journey.work("food_application").get("stash_recovered",false),"exit goes through ordinary save")
            return
        if not verify(board.positions!=before and board.suggested_step==Vector2i.ZERO,"player commits the indicated move"):return
        if i==2:
            await click("StashUndo")
            verify(board.positions==before,"undo and ask again")
        if i==5:
            var saved:Array=board.positions.duplicate()
            await click("StashClose")
            await settle(.4)
            if not await open_stash_carton():return
            board=node("StashBoard")
            verify(board.positions==saved and board.suggested_step==Vector2i.ZERO,"re-open preserves only actual moves")
    verify(false,"suggested steps converge on the exit")

func play_stash()->void:
    await start_route("food_application",2,2)
    if "--observe" in OS.get_cmdline_user_args():
        root.unfocusable=false
        root.title="Dear Somewhere – Stash input"
    if not await travel("chess_stall") or not await open_stash_carton():return
    var board=node("StashBoard")
    if "--qa-one-hint" in OS.get_cmdline_user_args():
        await play_suggestions(board)
        return
    if "--observe" in OS.get_cmdline_user_args():
        await observe_window(board)
        return
    var carton:=node("StashPiece6")
    var center:=carton.get_global_rect().get_center()
    var vacancy:=center-Vector2(116,0)
    await shot("first-look")
    await tap(center)
    await settle(.12)
    await shot("tap-carton")
    await tap(vacancy)
    await settle(.13)
    var clicked:bool=board.positions[6]==12
    print("TAP_TO_SLIDE ",clicked)
    if "--before" in OS.get_cmdline_user_args():
        await slide_on_desk(center,center-Vector2(340,0))
        print("OUTSIDE_RELEASE_MOVED ",board.positions[6]!=13," UNDO_VISIBLE ",node("StashUndo")!=null)
        await shot("outside-release")
        return
    if not verify(clicked,"tap the carton and then its vacancy"):return
    check_note(board)
    await click("StashReset")
    verify(board.positions==board.START and not board.undo.disabled,"a reset can be undone")
    await click("StashUndo")
    verify(board.positions[6]==12 and board.history.size()==1,"undo returns to the position before reset")
    await quick_key(KEY_Z,true)
    verify(board.positions==board.START and board.undo.disabled,"Ctrl+Z walks back one more step")
    await slide_on_desk(center,center-Vector2(340,0))
    verify(board.positions==board.START and board.history.is_empty(),"releasing well outside the tray changes nothing")
    for how:String in ["escape","right","focus"]:
        await cancel_move(board,how)
        if not errors.is_empty():return
    await tap(node("StashPiece0").get_global_rect().get_center())
    check_note(board)
    verify(board.landing.is_empty(),"blocked bag offers no false destination")
    await shot("blocked")
    await slide_on_desk(node("StashPiece0").get_global_rect().get_center(),board.GAP.get_center())
    verify(not board.finished and board.positions==board.START and board.history.is_empty(),"a blocked bag cannot jump to the gap")
    await tap(vacancy)
    verify(board.positions==board.START,"empty cell cannot pull a blocked bag through the boxes")
    await slide_on_desk(center,center-Vector2(8,5))
    verify(board.positions==board.START and board.history.is_empty(),"a small shake never commits a move")
    await slide_on_desk(center,center+Vector2.RIGHT*board.CELL)
    verify(board.positions==board.START and board.history.is_empty() and board.selected==6 and Vector2i.LEFT in board.landing.values(),"blocked drag keeps the legal retry visible")
    var blocked:String=board.hint.text
    check_note(board)
    await quick_key(KEY_RIGHT)
    verify(board.hint.text==blocked and not blocked.is_empty() and board.history.is_empty(),"blocked arrow keeps the same feedback")
    await shot("blocked-direction")
    await tap(vacancy)
    if not verify(board.positions[6]==12 and board.history.size()==1,"retry without selecting the carton again"):return
    await quick_key(KEY_Z,true)
    if not await wait_for_stash(board):return
    verify(board.positions==board.START and board.history.is_empty(),"one undo removes only the retry")
    var path:String=journey.path
    var before:Dictionary=journey.work("food_application")
    # Occupy the temporary file path with an isolated directory. The real
    # atomic writer must fail to open it without touching the existing save.
    journey.path=path+".blocked"
    verify(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(journey.path+".tmp"))==OK,"create write-failure fixture")
    await slide_on_desk(center,vacancy)
    check_note(board)
    verify(journey.work("food_application")==before and board.history.is_empty() and board.positions==board.START and board.goal.text!=board.goal_text,"failed write restores board, history and work")
    await shot("retry")
    journey.path=path
    await slide_on_desk(center,vacancy)
    verify(board.positions[6]==12 and board.goal.text==board.goal_text,"same move retries after save failure")
    await click("StashClose")
    await quick_key(KEY_Z,true)
    await settle(.22)
    if not verify(not host.busy and host.modal==null and journey._letter_write==null,"cross ignores undo while the tray fades"):return
    if not revisit_chapter(false):return
    var legacy_ok:=await check_legacy_resume(path)
    journey.path=path
    if not legacy_ok or not verify(journey.load_journey(),"reopen the saved puzzle"):return
    if not await open_stash_carton():return
    board=node("StashBoard")
    if not verify(board.positions[6]==12 and not board.undo.disabled,"undo survives a real reload"):return
    await quick_key(KEY_ESCAPE)
    await quick_key(KEY_Z,true)
    await settle(.22)
    if not verify(not host.busy and host.modal==null and journey._letter_write==null,"Escape ignores undo while the tray fades"):return
    await key(KEY_ESCAPE)
    if not await click("SheetAction_0"):return
    await wait_ready()
    if not verify(host.modal==null and host.campaign.at("chess_stall") and journey.token()=="food_application:2","Pause and Resume return to the same unsolved carton"):return
    if not await open_stash_carton():return
    board=node("StashBoard")
    if not verify(board.positions[6]==12 and not board.undo.disabled,"input during dismissal leaves the saved layout intact"):return
    await click("StashUndo")
    verify(board.positions==board.START and board.undo.disabled,"undo after reload restores the exact layout")
    var keyboard_piece:=node("StashPiece6")
    keyboard_piece.grab_focus()
    await quick_key(KEY_LEFT)
    await quick_key(KEY_UP)
    verify(board.positions[6]==8 and board.history.size()==2,"two fast keys move twice without losing a turn")
    await quick_key(KEY_Z,true)
    await quick_key(KEY_Z,true)
    verify(board.positions==board.START and board.undo.disabled,"rapid undo matches rapid keys")
    if not await check_regrip(board):return
    if not await check_overlapping_moves(board):return
    if not await open_stash_carton():return
    board=node("StashBoard")
    verify(board.positions[6]==8 and board.history.size()==2,"reloaded both gestures from the deferred close")
    await quick_key(KEY_Z,true)
    await quick_key(KEY_Z,true)
    verify(board.positions==board.START,"reloaded undo chain ends at the original arrangement")
    await complete_by_click(board)

# Strip only the newer undo field from a genuine saved move. Never change the
# original slot or inject a layout into an open tray.
func check_legacy_resume(path:String)->bool:
    var legacy=journey.get_script().new()
    legacy.path=path
    if not verify(legacy.load_journey(),"read the isolated chapter checkpoint"):return false
    legacy.path=path+".legacy"
    legacy.state.events.food_application.work["2"].erase("stash_undo")
    if not verify(legacy.save(),"write a layout-only save to its own slot"):return false
    journey.path=legacy.path
    if not verify(journey.load_journey() and not journey.recovered_backup,"legacy layout reopens from disk"):return false
    if not await open_stash_carton():return false
    var board=node("StashBoard")
    if not verify(board.positions[6]==12 and board.undo.disabled,"old layout has no invented undo history"):return false
    var face:=node("StashPiece6").get_node("ObjectArt") as TextureRect
    var grip:=face.get_global_rect().get_center()
    await slide_on_desk(grip,grip+Vector2.UP*board.CELL)
    if not verify(board.positions[6]==8 and board.history.size()==1,"drag the visible carton after a legacy load"):return false
    await quick_key(KEY_Z,true)
    if not await wait_for_stash(board):return false
    if not verify(board.positions[6]==12 and board.undo.disabled,"legacy undo stops at the saved board"):return false
    await key(KEY_ESCAPE)
    await wait_ready()
    return verify(host.modal==null and journey.load_journey() and journey.work("food_application").stash_layout[6]==12,"legacy retry survives another close and load")

# Slow just the picture, beginning before its first tween tick, so even a
# slow host delivers the second press while the original cell is still covered.
func slow_next_slide(board,carton:Control)->void:
    carton.item_rect_changed.connect(func():
        if board.motion and board.motion.is_valid():board.motion.set_speed_scale(.015),CONNECT_ONE_SHOT)

func check_regrip(board)->bool:
    if not await wait_for_stash(board):return false
    await settle(.15)
    var carton:=node("StashPiece6")
    var face:=carton.get_node("ObjectArt") as TextureRect
    var center:=carton.get_global_rect().get_center()
    var left:Vector2=center+Vector2.LEFT*board.CELL
    await tap(center)
    slow_next_slide(board,carton)
    await tap(left)
    var grip:=face.get_global_rect().get_center()
    if not verify(board.positions[6]==12 and not carton.get_global_rect().has_point(grip),"visible carton has not reached its new button"):return false
    await mouse_at(grip,true)
    await pull_to(grip+Vector2.UP*board.CELL*.6)
    verify(board.held==6 and board.positions[6]==12 and not face.get_global_rect().intersects(node("StashPiece0").get_global_rect()),"turn the corner without cutting across the occupied bag")
    await mouse_at(grip+Vector2.UP*board.CELL,false)
    await settle(.15)
    if not verify(board.positions[6]==8 and board.history.size()==2,"a second drag starts on the moving picture"):return false
    slow_next_slide(board,carton)
    await quick_key(KEY_Z,true)
    grip=face.get_global_rect().get_center()
    if not verify(board.positions[6]==12 and not carton.get_global_rect().has_point(grip),"undo is still sliding"):return false
    await slide_on_desk(grip,grip+Vector2.RIGHT*board.CELL)
    if not verify(board.positions==board.START and board.history.size()==2,"drag directly out of undo into a new move"):return false
    await quick_key(KEY_Z,true)
    await settle(.16)
    await tap(left)
    await mouse_at(center,true)
    verify(board.pending_target==Vector2i.RIGHT,"press the dot without releasing")
    await quick_key(KEY_Z,true)
    await mouse_at(center,false)
    if not verify(board.positions[6]==12 and board.history.size()==1 and board.pending_target==Vector2i.ZERO,"cancel the pressed dot without undoing the earlier slide"):return false
    await quick_key(KEY_Z,true)
    await settle(.16)
    if not verify(board.positions==board.START and board.history.is_empty(),"the next undo removes just the earlier slide"):return false
    carton.grab_focus()
    slow_next_slide(board,carton)
    await quick_key(KEY_LEFT)
    if not verify(Vector2i.RIGHT in board.landing.values() and face.get_global_rect().has_point(center),"a keyboard move leaves a dot under the picture"):return false
    await tap(center)
    if not verify(board.positions==board.START and board.history.size()==2,"tapping the covered dot keeps its usual action"):return false
    await quick_key(KEY_Z,true)
    await quick_key(KEY_Z,true)
    return verify(board.positions==board.START and board.history.is_empty(),"re-grip and dot histories unwind exactly")

func wait_for_stash(board)->bool:
    var limit:=Time.get_ticks_msec()+5000
    while board.writing and Time.get_ticks_msec()<limit:await process_frame
    return verify(not board.writing,"the last puzzle change reached disk")

# Use the real chapter snapshots on the fixture's own save. The second reload
# checks that returning from day one does not depend on in-memory state.
func revisit_chapter(recovered:bool)->bool:
    var visit=journey.get_script().new()
    visit.path=journey.path
    if not verify(visit.load_journey() and visit.token()=="food_application:2","resume at the tree"):return false
    var saved:Dictionary=visit.work("food_application")
    if not verify(saved.get("stash_recovered",false)==recovered and not saved.get("stash_layout",[]).is_empty(),"correct progress before leaving chapter two"):return false
    if not verify(visit.select_chapter(1) and visit.load_journey() and visit.state.day==1,"reopen day one from disk"):return false
    if not verify(not visit.work("food_application").has("stash_layout"),"day one has no active puzzle"):return false
    if not verify(visit.select_chapter(2) and visit.load_journey() and visit.token()=="food_application:2","return to the same step on day two"):return false
    return verify(visit.work("food_application")==saved,"the layout, undo history and recovery flag stay together")

# Hold an actual arrival at its acknowledgement boundary for several frames.
# This exercises a slow writer without relying on the host disk being slow.
func check_overlapping_moves(board)->bool:
    if not await wait_for_stash(board):return false
    var file:String=journey.path
    var gate=journey.begin_arrival(host.campaign._location_snapshot())
    if not verify(gate!=null,"single writer is available"):return false
    node("StashPiece6").grab_focus()
    var frame:=Engine.get_frames_drawn()
    await quick_key(KEY_LEFT)
    await quick_key(KEY_UP)
    await quick_key(KEY_Z,true)
    verify(board.writing and board.positions[6]==12 and board.history.size()==1,"two moves and undo are visible while waiting")
    await quick_key(KEY_UP)
    var archived:Dictionary=journey.work("food_application")
    verify(archived.get("stash_layout",[])==board.START and archived.get("stash_undo",[]).is_empty(),"unverified moves are not published")
    await quick_key(KEY_ESCAPE)
    verify(board.close_pending and node("StashBoard")==board and host.busy,"dismissal waits for the latest position")
    if DisplayServer.get_name()!="headless":verify(Engine.get_frames_drawn()>frame,"drawing continues during pending save")
    verify(await journey.finish_arrival(self,gate),"arrival finished before the latest board")
    var limit:=Time.get_ticks_msec()+5000
    while node("StashBoard")!=null and Time.get_ticks_msec()<limit:await process_frame
    if not verify(not host.busy and host.modal==null and journey._letter_write==null,"close drains queued moves before leaving"):return false
    var loaded=journey.get_script().new()
    loaded.path=file
    if not verify(loaded.load_journey(),"deferred save is readable on disk"):return false
    var checkpoint:Dictionary=loaded.work("food_application")
    return verify(checkpoint.stash_layout[6]==8 and checkpoint.stash_undo.size()==2,"last position and undo are on disk together")

func drag_from_hem(board)->bool:
    if not await wait_for_stash(board):return false
    var layout:Array=board.positions.duplicate()
    var stack:Array=board.history.duplicate(true)
    var gap:Vector2=board.GAP.get_center()-Vector2(0,board.GAP.size.y*.5)
    var side:float=-1.0 if english else 1.0
    var bag:Control=node("StashPiece0")
    var seat:=bag.get_global_rect()
    var art:=bag.get_node("ObjectArt") as TextureRect
    var rest:=art.get_global_rect()
    var rim:=gap+Vector2(side*(seat.size.x*.5+22),18)
    await slide_on_desk(seat.get_center()+Vector2(side*86,5),rim)
    if not verify(is_instance_valid(board) and not board.finished and bag.get_global_rect()==seat and art.get_global_rect().is_equal_approx(rest),"wood beside the opening returns the bag and its hitbox"):return false
    await slide_on_desk(gap-Vector2(0,4),gap+Vector2(0,2))
    if not verify(is_instance_valid(board) and not board.finished and not board.writing and board.positions==layout and board.history==stack,"a shake on the seam writes no move"):return false
    verify(board.selected==0 and board.landing.has(board.GAP),"the opening stays available after a miss")
    check_note(board)
    await shot("rim-return")
    # One pull ends inside the opening before the usual drag threshold.
    # The other approaches it diagonally with more sideways than downward travel.
    var start:=gap-Vector2(62 if english else 0,17)
    var end:=gap+Vector2(0,10 if english else 4)
    # The same blocked temporary path as before, this time at the exit.
    var file:String=journey.path
    journey.path=file+".blocked"
    await slide_on_desk(start,end)
    if is_instance_valid(board):await wait_for_stash(board)
    journey.path=file
    if not verify(is_instance_valid(board) and not board.finished and board.positions==layout and board.history==stack and bag.get_global_rect()==seat,"an unsaved exit returns the bag and preserves undo"):return false
    verify(board.goal.text!=board.goal_text and not journey.work("food_application").get("stash_recovered",false) and node("ReadDialogue")==null,"no reward or dialogue before a successful write")
    await slide_on_desk(start,end)
    return verify(board.finished,"diagonal pull through the gap" if english else "short pull through the gap")

func complete_by_click(board)->void:
    # Piece ID, then the target grid cell on the newly exposed leading edge.
    # Multi-cell pieces deliberately use opposite sides of the strip in the two locales.
    var route:=[[6,12],[6,8],[7,12],[0,13,14],[2,5],[2,6],[1,1,5],[6,0],[7,4],
        [0,8,12],[2,14],[3,10],[4,2,6],[5,3],[2,15],[2,11],[10,14,15],[9,19],
        [8,18],[0,16,17],[3,8],[2,9],[10,10,11],[8,14],[8,15],[0,14,18],[0,20]]
    for step:Array in route:
        var piece:=node("StashPiece%d"%step[0])
        var old:int=board.positions[step[0]]
        await tap(piece.get_global_rect().get_center())
        var cell:int=step[2] if english and step.size()==3 else step[1]
        var target:Vector2=board.ORIGIN+(Vector2(board.cell_at(cell))+Vector2(.5,.5))*board.CELL
        if cell==20:target=board.GAP.get_center()
        if step==[7,12] or step==[0,20]:
            await shot("exit" if step[1]==20 else "two-choices")
            check_note(board)
        if cell==20 and "--qa-grip-exit" in OS.get_cmdline_user_args():
            if not await drag_from_hem(board):return
        else:await tap(target)
        if not verify(board.finished or board.positions[step[0]]!=old,"click move %s, target %s"%[step,target]):return
        if not board.finished:verify(board.valid_layout(board.positions),"no overlap after "+str(step))
    await quick_key(KEY_ESCAPE)
    await settle(.65)
    verify(node("ReadDialogue")!=null and journey.work("food_application").get("stash_recovered",false),"rapid Escape at the exit still reaches Arthur once")
    await shot("arthur")
    if not revisit_chapter(true):return
    if "--other-choice" in OS.get_cmdline_user_args() or "--qa-grip-exit" in OS.get_cmdline_user_args():
        await settle(.35)
        if await finish_speech():check_conversation()

# The operator supplies all input from here. Do not infer human play from a trace.
func observe_window(board)->void:
    var deadline:=Time.get_ticks_msec()+65000
    var last:=""
    var count:=0
    while node("StashBoard")==board and Time.get_ticks_msec()<deadline:
        var now:=str(board.positions," selected=",board.selected," undo=",board.history.size())
        if now!=last:
            print("OBSERVED ",Time.get_ticks_msec()," ",now)
            last=now
            await settle(.15)
            await shot("window-%02d"%count)
            count+=1
        await process_frame
    print("WINDOW_STATES ",count)
    verify(count>1 and node("StashBoard")==null,"window interaction and explicit return")

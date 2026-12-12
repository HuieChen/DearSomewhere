extends "res://tests/resident_detours.gd"
## Rendered, routed input from the second-day checkpoint. Use --food-stash.
## No direct moves or injected solutions. The old-build probe logs the same gestures.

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

func cancel_move(board,how:String)->void:
    var carton:=node("StashPiece6")
    var start:=carton.position
    var point:=carton.get_global_rect().get_center()
    await mouse_at(point,true)
    var motion:=InputEventMouseMotion.new()
    motion.position=root.get_final_transform()*(point-Vector2(82,3))
    motion.global_position=motion.position
    motion.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(motion)
    await process_frame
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
    if "--full" in OS.get_cmdline_user_args():await super.stash_route()
    else:await play_stash()
    if is_instance_valid(host._street_road) and is_instance_valid(host._street_road.field_sound):
        host._street_road.field_sound.shutdown()
    host.sound.shutdown()
    var until:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<until:await process_frame
    verify(not host.sound.has_pending_playbacks(),"retire game audio before the fixture frees its host")
    await settle(.15)

func play_stash()->void:
    await start_route("food_application",2,2)
    if "--observe" in OS.get_cmdline_user_args():
        root.unfocusable=false
        root.title="Dear Somewhere – Stash input"
    if not await travel("chess_stall") or not await open_stash_carton():return
    var board=node("StashBoard")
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
    await tap(vacancy)
    verify(board.positions==board.START,"empty cell cannot pull a blocked bag through the boxes")
    await slide_on_desk(center,center-Vector2(8,5))
    verify(board.positions==board.START and board.history.is_empty(),"a small shake never commits a move")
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
    await settle(.22)
    if not verify(journey.load_journey(),"reopen the saved puzzle"):return
    if not await open_stash_carton():return
    board=node("StashBoard")
    if not verify(board.positions[6]==12 and not board.undo.disabled,"undo survives a real reload"):return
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
    await complete_by_click(board)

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
        await tap(target)
        if not verify(board.finished or board.positions[step[0]]!=old,"click move %s, target %s"%[step,target]):return
        if not board.finished:verify(board.valid_layout(board.positions),"no overlap after "+str(step))
    await quick_key(KEY_ESCAPE)
    await settle(.65)
    verify(node("ReadDialogue")!=null and journey.work("food_application").get("stash_recovered",false),"rapid Escape at the exit still reaches Arthur once")
    await shot("arthur")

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

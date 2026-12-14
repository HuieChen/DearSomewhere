extends "res://tests/five_day_playthrough.gd"
## Back to the tree after a full shift, using the chapter on the title screen.
var english:=false
var snapshot:=""
func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1600,900)
    root.content_scale_size=root.size
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:=evidence+"qa/"
    DirAccess.make_dir_recursive_absolute(folder)
    host.core.save_path=folder+"legacy.json"
    host.preferences.path=folder+"prefs.json"
    host.campaign.journey.path=folder+"campaign.json"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--checkpoint="):snapshot=arg.trim_prefix("--checkpoint=")
        if arg=="--qa-language=en":english=true
    if not verify(not snapshot.is_empty() and DirAccess.copy_absolute(snapshot,host.campaign.journey.path)==OK,"supply a completed journey via --checkpoint=<after-credits.json>"):quit(1);return
    host.preferences.values.text_speed="instant"
    host.preferences.set_value("language","en" if english else "zh")
    host._title()
    await settle(.5)
    await visit()
    print("RETURN_TO_BOARD ",checks," ",errors)
    if not errors.is_empty():quit(1);return
    root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

func choose(option:String)->bool:
    for step in 12:
        var button:=node("Choice_"+option)
        if is_instance_valid(button) and button.is_visible_in_tree():
            if button.disabled:
                await settle(.1)
                continue
            return await click(button.name)
        if not is_instance_valid(host.modal):return false
        await key(KEY_SPACE)
    return false

func open_table(again:bool)->bool:
    if not await click("ChessConversation"):return false
    for i in 120:
        if is_instance_valid(node("ChessInvitation")):break
        await process_frame
    await settle(.45)
    if not verify(await choose("yes"),"Anne takes a seat"):return false
    await settle(.42)
    for i in 6:
        if is_instance_valid(node("Choice_gomoku")):break
        await key(KEY_SPACE)
    var option:=node("Choice_gomoku")
    if not verify(is_instance_valid(option),"can decline or select each game"):return false
    await settle(.25)
    await shot("resume-options" if again else "first-options")
    print("AT_TABLE ",again," ",option.text)
    verify(("Continue" in option.text or "接着" in option.text)==again,"only ongoing games offer to resume")
    if not await choose("gomoku"):return false
    await settle(.42)
    return verify(is_instance_valid(node("PlayingBoard")),"board opens")

func visit()->void:
    if not await click("ContinueShift") or not await click("ChapterDay2"):return
    for i in 180:
        if host.view!="title":break
        await process_frame
    await wait_ready()
    var j=host.campaign.journey
    if not verify(j.state.day==2 and j.state.events.food_application.done,"Anne delivered the list to the cook"):return
    var task:String=j.token()
    if not await travel("chess_stall"):return
    var guest:=node("ChessVisitor")
    if not verify(is_instance_valid(guest),"street table present"):return
    await settle(.65)
    print("AFTER_WORK ",j.state.minute," ",task," ",guest.guest," ",guest.guest_name())
    await shot("after-work")
    if not verify(guest.guest=="resident","Arthur kept his promise"):return
    var floor_siri:=node("RaccoonAtChess")
    if guest.guest=="resident":verify(floor_siri==null or not floor_siri.is_visible_in_tree(),"Arthur holds the only Siri")
    if not await open_table(false):return
    var board:=node("PlayingBoard")
    if not verify(board.model.moves.is_empty(),"no pre-played answer"):return
    await click_at(board.get_global_transform()*board.center(112))
    await settle(1.2)
    var first:Array=board.model.moves.duplicate(true)
    verify(first.size()==2 and first[0]==112 and board.model.cells[112]==1,"Anne has black and guest answered")
    await shot("two-stones")
    if not await click("LeaveTable"):return
    await settle(.6)
    if not await travel("market") or not await travel("chess_stall"):return
    guest=node("ChessVisitor")
    if not await open_table(true):return
    board=node("PlayingBoard")
    verify(board.model.moves==first and board.model.side==1,"game survives a detour to market")
    if not await click("NewGame"):return
    await settle(.3)
    var actions:=node("MoveActions")
    if not verify(is_instance_valid(actions) and actions.get_child_count()==2,"restart asks before clearing"):return
    await click_at(actions.get_child(1).get_global_rect().get_center())
    verify(board.model.moves==first,"cancel keeps the board")
    await click("LeaveTable")
    await settle(.65)
    var saved=load("res://scripts/campaign/five_day_state.gd").new()
    saved.path=j.path
    if not verify(saved.load_journey(),"reopen completed day after chess"):return
    var stones:Array=saved.state.chess_corner[guest.guest+"/gomoku"].moves
    print("RELOADED ",saved.token()," ",stones," ",first)
    verify(saved.token()==task,"no mail progression")
    verify(stones.size()==first.size() and str(stones.map(func(v):return int(v)))==str(first),"saved game has both original moves")

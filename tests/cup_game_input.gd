extends "res://tests/round_guidance_input.gd"

func run()->void:
    root.unfocusable=true
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/arthur.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    setup_step("mayor",1)
    host.core.state.minute=605
    j.state.minute=605
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    await settle(.65)
    await match_cups()
    print("ARTHUR_CUPS checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func match_cups()->void:
    var visitor=host._street_road.world.get_node("ChessVisitor")
    if not verify(visitor.guest=="resident","Arthur is at the board"):return
    var j=host.campaign.journey
    var saved:Dictionary=j.state.duplicate(true)
    if not await sit_down(true):return
    await settle(.64)
    await shot("invite")
    if not await click("Choice_cups"):return
    await settle(.55)
    var g=node("ArthurCups")
    if not verify(g!=null,"Arthur’s game opens from dialogue"):return
    await shot("start")
    for trial in range(40):
        g._deal()
        var slot:int=g.start_slot
        var moved:=0
        for n in g.path:
            if slot in [n,n+1]:
                slot=2*n+1-slot
                moved+=1
        verify(moved>=2 and slot in [0,1,2],"fair permutation")
    var cues:Array[String]=[]
    host.sound.cue_played.connect(func(k:String,_file:String):
        if k.begins_with("cup_"):cues.append(k))
    var start:int=g.start_slot
    var moves:Array=g.path.duplicate()
    if not await click("MixCups"):return
    verify(g.speed<=.56 and moves.size()==4,"quicker first round")
    await settle(1.56)
    await shot("move")
    verify(not g.spots[0].is_visible_in_tree(),"no early guess")
    await click_at(g._at(0))
    await settle(2.6)
    verify(g.phase==g.GUESS and g.order[g.target]==start,"same hidden stone at the end")
    verify(cues.count("cup_move")==moves.size() and cues.count("cup_set")==2,"one slide per exchange and two contacts")
    await shot("guess")
    var result:int=g.target
    if not await click("LiftCup"+str((result+1)%3)):return
    await settle(1.25)
    verify(g.phase==g.RESULT and g.target!=g.picked,"wrong guess reveals both cups")
    verify(cues.count("cup_lift")==2,"lift the guess, then the real cup")
    await shot("miss")
    if not await click("ReplayCups"):return
    await settle(.32)
    await shot("slow")
    await settle(5.1)
    if not verify(g.phase==g.GUESS and moves==g.path and start==g.start_slot and result==g.target,"identical slower shuffle"):return
    if result!=1:await key(KEY_LEFT if result==0 else KEY_RIGHT)
    await key(KEY_ENTER)
    await settle(1.25)
    verify(g.phase==g.RESULT and g.picked==result,"keyboard can win")
    await shot("found")
    if not await click("MixCups"):return
    verify(g.level==0,"a slow replay never raises the difficulty")
    await click("MixCups")
    await settle(4.25)
    if not await click("LiftCup"+str(g.target)):return
    await settle(1.16)
    await shot("second")
    if not await click("MixCups"):return
    verify(g.level==1 and g.path.size()==5,"regular win adds one pass")
    await click("MixCups")
    await settle(1.58)
    await key(KEY_ESCAPE)
    await settle(.55)
    verify(not is_instance_valid(host.modal) and j.state.events==saved.events and j.state.get("chess_corner",{})==saved.get("chess_corner",{}),"exit while mixing leaves mail and matches alone")
    if not await sit_down():return
    await settle(.6)
    if not await choose("gomoku"):return
    await settle(.55)
    verify(node("ChessTable")!=null,"regular games remain available")
    await key(KEY_ESCAPE)
    await settle(.36)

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

func sit_down(cups:bool=false)->bool:
    var visitor=host._street_road.world.get_node("ChessVisitor")
    if not verify(visitor.bubble.visible,"street invitation visible"):return false
    await shot("street")
    if not await click("ChessConversation"):return false
    for i in 220:
        if is_instance_valid(node("ChessInvitation")):break
        await process_frame
    await settle(.45)
    await shot("invited")
    if cups:
        for i in 6:
            if is_instance_valid(node("Choice_cups")):break
            await key(KEY_SPACE)
        return true
    if not verify(await choose("yes"),"sit at Arthur’s board"):return false
    for i in 6:
        if is_instance_valid(node("Choice_gomoku")):break
        await key(KEY_SPACE)
    return true

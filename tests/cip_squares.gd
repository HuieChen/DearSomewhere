extends "res://tests/choice_branches.gd"
const Game=preload("res://scripts/chess_corner/squares.gd")
const Desk=preload("res://scripts/chess_corner/square_table.gd")
const ChessGuest=preload("res://scripts/chess_corner/visitor.gd")

func logic()->void:
    var cross:=[-1,17,-1,3,4,31,-1,30,-1]
    verify(Game.score(cross,[]).total==13,"straight and triple cross")
    verify(Game.score(cross,["cross","straight","triple","echo","center"]).total==44,"base once then independent boosts")
    verify(Game.line([0,1,2],[])=="run","straight flush")
    verify(Game.line([12,0,1],[])=="flush","ace is low")
    verify(Game.line([12,25,1],[])=="pair","pair")
    verify(Game.line([1,29,5],["color"])=="flush","colour")
    verify(Game.line([0,15,29],["wide"])=="straight","wider straight")
    var lesson:=Game.new()
    lesson.start(Game.LESSON)
    for i in 5:
        verify(lesson.place(lesson.data.hand.find(Game.OPENING[i]),[4,3,5,1,7][i]),"lesson move "+str(i))
    verify(Game.score(lesson.data.board,[]).total==13,"intro cross")
    var stock:Array=lesson.data.hand+lesson.data.draw+lesson.data.board.filter(func(id):return id>=0)
    stock.sort()
    verify(stock==range(52),"all 52 cards after lesson")
    var m:=Game.new()
    m.start(31)
    var start:=m.data.duplicate(true)
    verify(m.place(0,0) and not m.place(0,0) and not m.place(-1,2),"occupied and invalid slots")
    verify(m.refresh() and m.refresh() and not m.refresh(),"two redraws")
    var loaded:=Game.new()
    loaded.restore(JSON.parse_string(JSON.stringify(m.data)))
    verify(loaded.undo() and not loaded.undo() and loaded.data.draw==start.draw and loaded.data.hand==start.hand and loaded.data.discard.is_empty(),"undo restores the entire draw")
    for i in 5:
        m.data.board=[0,1,2,13,14,15,26,27,28]
        m.data.phase="lock"
        verify(m.settle() and not m.settle(),"settle once")
        if i==4:break
        if not verify(m.data.phase=="upgrade","reach upgrades"):return
        var key:String=m.data.offers.front()
        verify(m.upgrade(key) and not m.upgrade(key),"one award")
        var size_before:int=m.data.deck.size()
        verify(m.edit("clone" if i%2==0 else "remove",i),"deck edit")
        verify(m.data.deck.size()==size_before+(1 if i%2==0 else -1),"deck conservation")
    verify(m.data.phase=="won" and m.data.history.size()==5,"campaign win")
    m.start(31)
    verify(m.data==start,"seed replay")
    m.data.board=[0,17,32,21,27,9,41,12,18]
    m.data.phase="lock"
    verify(m.settle() and m.data.phase=="lost" and not m.upgrade("cross"),"no upgrade on loss")

func run()->void:
    logic()
    if "--logic" in OS.get_cmdline_user_args():
        print("CARD LOGIC ",checks," ",errors)
        quit(int(not errors.is_empty()))
        return
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/squares/world.json"
    host.preferences.path="user://qa/squares/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/squares/campaign.json"
    await start_route("radio",3,4)
    verify(not ChessGuest.can_play_squares(host),"protect radio story")
    journey.state.events.radio.done=true
    journey.state.events.radio.step=4
    verify(ChessGuest.can_play_squares(host),"after the radio")
    Desk.open(host)
    await settle(.4)
    var desk:Desk=host.modal.get_child(-1)
    await shot("tutorial-"+en_locale)
    for i in 5:
        await click("Hand"+str(desk.model.data.hand.find(Game.OPENING[i])))
        await click("Slot"+str([4,3,5,1,7][i]))
    verify(Game.score(desk.model.data.board,[]).total==13,"tutorial from real deal")
    await shot("cross-"+en_locale)
    desk.model.start(31)
    desk.repaint()
    await click("Hand0")
    await click("Slot4")
    await click("Refresh")
    await click("UndoCard")
    verify(desk.model.data.board[4]==-1 and desk.model.data.swaps==2,"undo from table")
    for i in 9:
        await click("Hand0")
        await click("Slot"+str(i))
        if i==5:await shot("cards-"+en_locale)
    verify(desk.model.data.phase=="lock","nine legal moves")
    await click("Deck")
    await shot("deck-"+en_locale)
    await click("BackToBoard")
    await click("Settle")
    await click("SkipCount")
    var state:String=desk.model.data.phase
    await shot("results-"+en_locale)
    await key(KEY_ESCAPE)
    await settle(.45)
    verify(journey.load_journey(),"restore table")
    Desk.open(host)
    await settle(.3)
    desk=host.modal.get_child(-1)
    verify(desk.model.data.phase==state and desk.model.data.history.size()==1,"single settlement survives reload")
    if state=="lost":await click("Retry")
    desk.model.data.board=[0,1,2,13,14,15,26,27,28]
    desk.model.data.phase="lock"
    desk.repaint()
    await click("Settle")
    await shot("count-"+en_locale)
    await settle(2.0)
    verify(not desk.playing and desk.model.data.phase=="upgrade","count resolves once")
    await shot("upgrade-"+en_locale)
    await click("Offer0")
    await click("Slot4")
    await click("clone")
    verify(desk.model.data.round>=1 and desk.model.data.deck.size()==53,"copy starts next round")
    print("CIP SQUARES ",checks," checks ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(int(not errors.is_empty()))

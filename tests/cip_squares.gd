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
    var planning:=Game.new()
    planning.start(1)
    planning.data.board[3]=3
    planning.data.hand=[17,31,22,29]
    planning.data.draw=[5,57,12,30]
    planning.data.discard=[43]
    var original_plan:=planning.data.duplicate(true)
    verify(planning.continuations(0,4)==[[1,2,3]],"counts separate hand and pile, including copies, ignoring discards and the played card")
    verify(planning.data==original_plan,"count does not change upcoming draws")
    planning.data.draw.reverse()
    verify(planning.continuations(0,4)==[[1,2,3]],"pile order remains unknown")
    verify(planning.continuations(0,3)==[] and planning.continuations(-1,1)==[],"do not preview illegal moves")
    planning.data.board[0]=13
    verify(planning.continuations(0,4).size()==1,"no diagonal without upgrade")
    planning.data.rules=["diag"]
    verify(planning.continuations(0,4).size()==2,"diagonal included with upgrade")
    var lesson:=Game.new()
    lesson.start(Game.LESSON)
    for i in 5:
        verify(lesson.place(lesson.data.hand.find(Game.OPENING[i]),[4,3,5,1,7][i]),"lesson move "+str(i))
    verify(Game.score(lesson.data.board,[]).total==13,"intro cross")
    var stock:Array=lesson.data.hand+lesson.data.draw+lesson.data.board.filter(func(id):return id>=0)
    stock.sort()
    verify(stock==range(52),"all 52 cards after lesson")
    var prior:Dictionary=lesson.data.duplicate(true)
    var one:=int(lesson.data.hand[1])
    verify(lesson.refresh(1) and lesson.data.hand.size()==4 and lesson.data.discard==[one] and lesson.data.hand[0]==prior.hand[0],"swap just the chosen card")
    verify(not lesson.refresh(4),"invalid swap")
    var trial:=Game.new()
    trial.start(16)
    var board:=[0,1,2,13,14,15,26,27,28]
    trial.data.board=board.duplicate()
    trial.data.board[4]=-1
    trial.data.rules=["echo","cross","center","diag","corners"]
    trial.data.hand=[14]
    var probe:=trial.preview(0,4)
    var gain:=0
    for item in probe.lines+probe.additions:gain+=int(item[2])
    verify(probe.delta==gain and gain>0,"all preview bonuses itemised")
    trial.data.sequence=[0,1,2,3,5,6,7,8]
    trial.place(0,4)
    verify(trial.undo() and 4 not in trial.data.sequence,"undo erases a single replay entry")
    trial.place(0,4)
    trial.settle()
    var saved:=Game.new()
    saved.restore(JSON.parse_string(JSON.stringify(trial.data)))
    var replay:Dictionary=saved.data.recaps[0]
    var cumulative:=0
    for step in range(1,10):
        var trace:=Game.rewind(replay,step)
        cumulative+=trace.gain
        verify(trace.tally.total==cumulative,"replay subtotals "+str(step))
    verify(cumulative==saved.data.history[0] and saved.data.recaps.size()==1,"one immutable recap")
    var m:=Game.new()
    m.start(31)
    var start:=m.data.duplicate(true)
    verify(m.preview(0,0).delta==0 and m.data==start,"hover is pure")
    verify(m.place(0,0) and not m.place(0,0) and not m.place(-1,2),"occupied and invalid slots")
    verify(m.refresh() and m.refresh() and not m.refresh(),"two redraws")
    var loaded:=Game.new()
    loaded.restore(JSON.parse_string(JSON.stringify(m.data)))
    verify(loaded.data==m.data,"all table fields round trip before undo")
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
    verify(not is_instance_valid(host.modal),"no play away from stall")
    journey.state.selected="dog_gift"
    journey.save()
    await visit("chess_stall")
    await click("ChessConversation")
    await answer_option("squares")
    await settle(.6)
    if not verify(is_instance_valid(node("Hand0")),"table reached from stall"):
        quit(1)
        return
    var desk:Desk=host.modal.get_child(-1)
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--whole="):
            await play_run(desk,int(arg.trim_prefix("--whole=")))
            print("FULL TABLE ",checks," ",errors)
            await retire_fixture()
            quit(int(not errors.is_empty()))
            return
    await shot("tutorial-"+en_locale)
    verify(node("Example4")!=null,"show the shared centre before placing a card")
    verify(node("TownCloth").texture==preload("res://assets/authoring/tarot_table/cloth.webp"),"same table cloth as the reading table")
    var post=preload("res://modules/letter_office/atelier/postage.gd")
    for rule in Game.RULES:
        var issue:String=Desk.Cards.ISSUES[rule]
        verify(post.stock.has(issue) and post.PAGES.any(func(p):return issue in p) and post.texture(issue)!=null,"available in the office "+issue)
    await click("Rules")
    await shot("scoring-"+en_locale)
    await click("FoldNote")
    verify(node("Hand0")!=null,"rule sheet closes back onto the game")
    var example:Dictionary=desk.model.data.duplicate(true)
    await click("Refresh")
    verify(node("Example4")==null and not desk.lesson(),"changing the deal removes the sample")
    desk.model.restore(example)
    desk.repaint()
    var first:Dictionary=desk.model.data.duplicate(true)
    await click("Hand0")
    verify(desk.choice==0 and desk.over==-1 and not is_instance_valid(desk.ghost),"mouse selects without guessing a destination")
    await key(KEY_1)
    await key(KEY_1)
    verify(desk.choice==0 and desk.over==4,"keyboard starts from the centre of the lesson")
    await key(KEY_1)
    for count in [4,5]:
        desk.model.restore(first)
        if count==5:desk.model.data.hand.append(desk.model.data.draw.pop_front())
        desk.repaint()
        await click("Hand2")
        await settle(.22)
        var last_slot:Button=desk.slots[7]
        var lower:=last_slot.get_rect().end-Vector2(14,3)
        var chosen:int=desk.model.data.hand[2]
        verify(desk.hand[2].position.y>last_slot.get_rect().end.y+5,"lifted fan leaves the bottom edge free "+str(count))
        await click_at(lower)
        verify(desk.model.data.board[7]==chosen,"click bottom edge "+str(count))
    desk.model.restore(first)
    desk.repaint()
    await settle(.3)
    await slide_on_desk(node("Hand0").get_global_rect().get_center(),Vector2(340,325))
    verify(desk.model.data==first,"invalid drag returns unchanged")
    await slide_on_desk(node("Hand0").get_global_rect().get_center()+Vector2(-34,41),node("Slot4").get_global_rect().get_center())
    verify(desk.model.data.board[4]==Game.OPENING[0],"drag with grip offset")
    for i in range(1,5):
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
        if i==1:
            var hover:=InputEventMouseMotion.new()
            hover.position=root.get_final_transform()*node("Slot1").get_global_rect().get_center()
            hover.global_position=hover.position
            Input.parse_input_event(hover)
            await settle(.19)
            var guide:=node("HintLine") as Label
            verify(guide.text.contains("Pile " if english else "牌堆") and guide.get_line_count()==guide.get_visible_line_count(),"plan on the paper without committing")
            verify(desk.model.data.board[1]==-1,"hover never places")
            verify(desk.ghost!=null and desk.ghost.visible and desk.ghost.mouse_filter==Control.MOUSE_FILTER_IGNORE and desk.ghost.get_rect()==desk.slots[1].get_rect(),"ghost leaves the square clickable")
            await shot("chances-"+en_locale)
        await click("Slot"+str(i))
        if i==5:await shot("cards-"+en_locale)
    verify(desk.model.data.phase=="lock","nine legal moves")
    var locked:=desk.model.data.duplicate(true)
    # A legal last position that cannot yet cover the target. No suggestion of
    # a best card and no forced redraw when the player tries the hover.
    desk.model.data.board=[0,18,35,23,12,41,33,27,-1]
    desk.model.data.hand=[9,21,11,50]
    desk.model.data.draw=range(52).filter(func(x):return x not in desk.model.data.hand and x not in desk.model.data.board)
    desk.model.data.phase="play"
    desk.model.data.swaps=1
    desk.repaint()
    await settle(.35)
    var message:=node("HintLine") as Label
    verify(message.text.contains("one redraw" if english else "最后一次换牌") and message.get_line_count()==message.get_visible_line_count(),"last redraw reminder fits")
    await click("Hand0")
    desk.update_preview(8,true)
    verify(desk.potential.text.contains("short" if english else "还差") and desk.model.data.swaps==1,"prospective shortfall without spending a swap")
    await shot("last-space-"+en_locale)
    desk.model.restore(locked)
    desk.repaint()
    await settle(.35)
    await click("Deck")
    await shot("deck-"+en_locale)
    await click("BackToBoard")
    await click("Settle")
    await click("SkipCount")
    var state:String=desk.model.data.phase
    var current_deal:=desk.model.data.duplicate(true)
    await click("Replay")
    if verify(desk.detail=="recap","see earlier moves"):
        await click("Earlier")
        verify(desk.past_step==8 and node("Replayed8")==null,"see eight cards")
        await shot("review-"+en_locale)
        await key(KEY_RIGHT)
        verify(desk.past_step==9 and node("Replayed8")!=null,"see ninth placement")
        await click("BackToBoard")
    verify(desk.model.data==current_deal,"replay cannot change seed or issue rewards")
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
    for index in 3:
        var offer:Button=node("Offer"+str(index))
        verify(offer.has_node("Issue_"+desk.model.data.offers[index]),"stamp corresponds to the offered rule")
        for text in offer.get_children():
            if text is Label:verify(text.get_line_count()==text.get_visible_line_count(),"room for "+text.text)
    await shot("upgrade-"+en_locale)
    var winning:int=desk.model.data.history.back()
    await click("Offer0")
    verify(desk.on_table.total==winning,"a new stamp cannot change a previous score")
    verify(node("Equipped")!=null and node("Issue_"+desk.model.data.rules[0])!=null,"selected issue travels to the next hand")
    await shot("selected-"+en_locale)
    await click("Slot4")
    await click("clone")
    verify(desk.model.data.round>=1 and desk.model.data.deck.size()==53,"copy starts next round")
    print("CIP SQUARES ",checks," checks ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))

func answer_option(id:String)->bool:
    for wait in 135:
        if is_instance_valid(host.modal):break
        await process_frame
    await settle(.47)
    for pass_index in 20:
        if is_instance_valid(node("Choice_"+id)):return await click("Choice_"+id)
        if is_instance_valid(node("ChoicePageNext")):
            await click("ChoicePageNext")
            continue
        if not is_instance_valid(node("AdvanceDialogue")):break
        await key(KEY_SPACE)
        await settle(.11)
    return verify(false,"Reach choice "+id)

func play_run(table:Desk,number:int)->void:
    const Policy=preload("res://tests/cip_balance.gd")
    var random:=RandomNumberGenerator.new()
    random.seed=number*97+1
    table.model.start(number)
    table.repaint()
    for n in 5:
        for i in 9:
            var d:=table.model.data
            if not verify(d.round==n and d.phase=="play" and d.board.count(-1)==9-i,"deal matches remaining spaces"):return
            var move:=Policy.pick(d,"ahead",random)
            var card:int=d.hand[move[2]]
            if not await click("Hand"+str(move[2])):return
            if not await click("Slot"+str(move[1])):return
            if not verify(d.board[move[1]]==card,"place once"):return
            if n==2 and i==3:
                var mid:=d.duplicate(true)
                await key(KEY_ESCAPE)
                await settle(.5)
                if not verify(journey.load_journey(),"load mid-game"):return
                Desk.open(host)
                await settle(.5)
                table=host.modal.get_child(-1)
                for k in mid:
                    if table.model.data.get(k)!=mid[k]:print("RESTORE DIFF ",k,mid[k],table.model.data.get(k))
                if not verify(table.model.data==mid,"restored seed sequence, upgrades, draw, discard and undo"):return
        var score:int=Game.score(table.model.data.board,table.model.data.rules).total
        if not await click("Settle"):return
        await settle(2.6)
        if not verify(table.model.data.history.size()==n+1 and table.model.data.history[n]==score,"one score"):return
        await shot("round"+str(n+1)+"-"+en_locale)
        print("TABLE ",number," ",n+1," ",score," ",table.model.data.phase)
        if n==4:
            verify(table.model.data.phase=="won" and table.model.data.recaps.size()==5,"five rounds without injecting hands or score")
            verify(node("FiveRoundsClear")!=null,"victory stamp belongs to a complete game")
            verify(table.lines.get_line_count()==1,"win total fits on one line")
            await click("Replay")
            verify(table.past_round==4,"return to last round")
            await shot("allrounds-"+en_locale)
            return
        if not verify(table.model.data.phase=="upgrade","legal play reached upgrade"):return
        await click("Offer0")
        verify(table.on_table.total==score,"keep the settled score while editing")
        await click("Slot4")
        await click(["remove","clone","skip"][number%3])

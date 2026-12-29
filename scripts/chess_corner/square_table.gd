extends Control
const UI=preload("res://scripts/ui/paper_ui.gd")
const Rules=preload("res://scripts/chess_corner/squares.gd")
const INK:=Color("344942")
const RED:=Color("9a413a")
const NAMES:={
    "pair":["对子","Pair"],"triple":["三条","Three alike"],"straight":["顺子","Straight"],
    "flush":["同花","Flush"],"run":["同花顺","Straight flush"],"none":["散牌","No hand"],
    "cross":["十字路口","Crossroads"],"echo":["回声","Echo"],"diag":["对角线","Diagonals"],
    "color":["红黑同盟","Two colours"],"wide":["一步之遥","One apart"],"corners":["四角","Corners"],
    "scraps":["拾荒者","Salvage"],"choice":["多一张","One more"],"refresh":["再来一次","Again"],
    "center":["焦点","Focus"],"edges":["邻居","Neighbours"]
}
const EFFECTS:={
    "pair":["每对 +3","Each pair +3"],"triple":["每组三条 +6","Each triple +6"],
    "straight":["顺子与同花顺 +4","Straights and straight flushes +4"],
    "flush":["同花与同花顺 +4","Flushes and straight flushes +4"],
    "cross":["中间行、列都有牌型，两线再加一次基础分。","Score both middle lines’ base points again if both make hands."],
    "echo":["每张参与两条以上有效线的牌 +2。","Each card in two or more hands adds 2."],
    "diag":["两条对角线也计分。","Score both diagonals too."],
    "color":["全红或全黑也算同花。","All red or all black also counts as a flush."],
    "wide":["三个不同点数首尾相差 3 也算顺子。","Three different ranks spanning four values also make a straight."],
    "corners":["四角同花 +14，否则同色 +8。","Four corners of one suit +14, or one colour +8."],
    "scraps":["填满的散牌线得 3 分，不触发交叉。","Full lines with no hand earn 3. No crossing bonus."],
    "choice":["每次从五张牌中选。","Choose from five cards."],
    "refresh":["每轮多两次刷新。","Two more redraws per round."],
    "center":["中心每参与一个牌型 +3。","Each hand through the centre adds 3."],
    "edges":["横竖相邻同点每对 +3。","Each horizontal or vertical pair of equal neighbours adds 3."]
}

const P=preload("res://scripts/ui/town_stationery.gd")
const Cards=preload("res://scripts/chess_corner/printed_deck.gd")
const HONEY:=Color("ffce79")
const IVORY:=Color("ffefc9")
const FELT:=Color("482739")
const Cloth=preload("res://assets/authoring/tarot_table/cloth.webp")
const Wire=preload("res://scripts/ui/kept_photo_view.gd")
const SLOT:=Vector2(146,173)
var game
var model:=Rules.new()
var page:Control
var ghost:Control
var preview_total:Label
var slots:Array[Button]=[]
var hand:Array[Button]=[]
var en:=false
var choice:=-1
var detail:=""
var error:=""
var playing:=false
var quiet:=false
var hint:Label
var score:Label
var lines:Label
var potential:Label
var last_position:=Vector2.ZERO
var last_card:=-1
var pressed:=-1
var press_at:=Vector2.ZERO
var grip:=Vector2.ZERO
var dragging:=false
var over:=-1
var trace:Control
var path:=[]
var tagged:Dictionary={}
var phase_id:=0
var past_round:=0
var past_step:=9
var on_table:Dictionary={}
var rack:Button

static func open(host)->void:
    if not host.campaign.active() or not host.campaign.at("chess_stall") or not host.campaign.journey.state.events.radio.done:return
    var overlay:Control=host._overlay(true,.42,false)
    overlay.name="BetweenTheSquares"
    var desk:=new()
    desk.game=host
    UI.place(desk,overlay,Rect2(0,0,1600,900))

func _ready()->void:
    en=game.preferences.values.language=="en"
    quiet=game.preferences.values.get("reduced_motion",false)
    var saved:Dictionary=game.campaign.journey.state.get("squares",{})
    if saved.is_empty():model.start(Rules.LESSON)
    else:model.restore(saved)
    P.picture(self,Cloth,Rect2(-64,-32,1728,972)).name="TownCloth"
    repaint()
    if not quiet:
        for i in hand.size():
            var card:=hand[i]
            card.set_meta("lift",P.arrive(card,Vector2(330,-145),.22+i*.045))

func tr2(zh:String,english:String)->String:return english if en else zh

func action(id:String,copy:String,box:Rect2,cb:Callable,strong:=false)->Button:
    var b:=UI.paper_action(page,copy,box,cb,strong)
    b.name=id
    UI.fit_action(b,24,17)
    return b

func commit(change:Callable,cue:="paper")->bool:
    if playing:return false
    var journey=game.campaign.journey
    var old:Dictionary=journey.state.get("squares",{})
    var previous:=model.data.duplicate(true)
    if change.call()==false:return false
    journey.state.squares=model.data.duplicate(true)
    var saved:bool=journey.save()
    if saved:
        error=""
        choice=-1
        detail=""
        game.sound.play(cue,-5)
    else:
        journey.state.squares=old
        model.data=previous
        error=tr2("未能保存。手牌没变，可以重试。","Couldn’t save. Your hand is unchanged.")
        last_card=-1
    repaint()
    return saved

func restart(same:bool)->void:
    var number:int=model.data.seed if same else randi_range(1,999999)
    commit(func():
        model.start(number)
        return true,"sheet_turn")

func toggle(kind:String)->void:
    if playing:return
    detail="" if detail==kind else kind
    repaint()

func focus_choice(index:int,keyboard:=true)->void:
    choice=-1 if choice==index else index
    if model.data.phase=="edit":
        repaint()
        return
    for i in hand.size():
        var b:=hand[i]
        Cards.skins(b,false,choice==i)
        return_home(i)
    game.sound.play("paper_touch",-7)
    update_preview(-1,true)
    if choice>=0 and keyboard:
        if lesson() and model.data.board[4]<0:
            slots[4].grab_focus()
            update_preview(4,true)
            return
        for i in 9:
            if model.data.board[i]<0:
                slots[i].grab_focus()
                update_preview(i,true)
                break

func place(index:int)->void:
    if model.data.phase=="edit":
        focus_choice(index)
        return
    if choice<0:
        hint.text=tr2("先从手里挑一张。","Choose a card from your hand first.")
        return
    if model.data.board[index]!=-1:return
    last_card=model.data.hand[choice]
    last_position=hand[choice].position
    var tick:=model.preview(choice,index)
    if commit(model.place.bind(choice,index),"paper_stop") and tick.delta>0:
        flash(tick.lines)
        delta_tag(index,int(tick.delta))

func delta_tag(index:int,amount:int)->void:
    var chip:=P.paint(page,Rect2(slots[index].get_rect().get_center()+Vector2(31,-50),Vector2(82,52)),Color("b44935"),19,4)
    P.text(chip,"+"+str(amount),Rect2(0,0,82,51),28,IVORY,true)
    var t:=chip.create_tween()
    if not quiet:t.tween_property(chip,"position:y",chip.position.y-25,.23).set_trans(Tween.TRANS_SINE)
    t.tween_interval(.48)
    t.tween_property(chip,"modulate:a",0.0,.13)
    t.tween_callback(chip.queue_free)

func home(i:int)->Vector2:
    var n:int=model.data.hand.size()
    var offset:=float(i)-(n-1)*.5
    var spread:=165.0 if n<=4 else 151.0
    return Vector2(718+offset*spread,631+offset*offset*4-(26 if choice==i or hand[i].is_hovered() or hand[i].has_focus() else 0))

func stop_motion(b:Button)->void:
    if b.has_meta("lift"):
        var t:Tween=b.get_meta("lift")
        if t.is_valid():t.kill()
        b.remove_meta("lift")
        b.modulate.a=1.0

func return_home(i:int)->void:
    if i==pressed or i>=hand.size() or playing:return
    var b:=hand[i]
    stop_motion(b)
    var point:=home(i)
    var angle:=0.0 if choice==i or b.is_hovered() or b.has_focus() else (float(i)-(hand.size()-1)*.5)*.072
    b.z_index=2 if choice==i or b.is_hovered() or b.has_focus() else 0
    if quiet:
        b.position=point
        b.rotation=angle
        b.scale=Vector2.ONE
        return
    var t:=b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    t.tween_property(b,"position",point,.16)
    t.tween_property(b,"rotation",angle,.16)
    t.tween_property(b,"scale",Vector2.ONE,.16)
    b.set_meta("lift",t)

func lesson()->bool:
    var d:=model.data
    if d.round!=0 or d.seed!=Rules.LESSON or d.phase!="play":return false
    var rank_list:=[]
    for i in [1,3,4,5,7]:
        var card:int=d.board[i]
        if card<0:continue
        var rank:=Rules.rank_of(card)
        if i in [3,5]:
            if rank not in [4,6] or rank in rank_list:return false
            rank_list.append(rank)
        elif rank!=5:return false
    for i in [0,2,6,8]:
        if d.board[i]>=0:return false
    return d.swaps==2

func illustrate(ticket:Control)->void:
    var cells:=[1,3,4,5,7]
    var example:=[43,29,17,5,30]
    var fives:=[17,43,30]
    for slot in [1,4,7]:fives.erase(model.data.board[slot])
    for n in [2,0,4]:
        if model.data.board[cells[n]]<0 and not fives.is_empty():example[n]=fives.pop_front()
    if model.data.board[3]==5 or model.data.board[5]==29:
        example[1]=5
        example[3]=29
    for k in cells.size():
        var slot:int=cells[k]
        var id:int=model.data.board[slot]
        var box:=Rect2(68+(slot%3)*66,155+(slot/3)*79,57,76)
        var face:=Cards.face(ticket,example[k] if id<0 else id,box,"Example"+str(k),en)
        if id<0:face.modulate.a=.54
    P.text(ticket,"+5",Rect2(271,234,61,72),23,P.VERMILION,true)
    P.text(ticket,"+8",Rect2(133,110,59,48),23,P.TEAL,true)

func dial_text()->String:
    var d:=model.data
    match d.phase:
        "lost":return tr2("还差 %d 分。重试会发到同一副牌。","%d short. Retry to play this deal again.")%(model.goal()-int(on_table.total))
        "won":return tr2("换你洗牌！","Your shuffle!")
        "edit":return tr2("点桌面一张牌，选复制或移除。下轮生效。","Pick a card to copy or remove for the rest of this game.")
        "upgrade":return tr2("选一条规则留到第五轮。","Choose a rule to keep for the rest of this game.")
        "lock":return tr2("九格都满了。结算之前还能撤销。","Nine down. Ready to score?") if not d.used else tr2("九格都满了。","All nine squares filled.")
    if d.phase=="play" and d.board.count(-1)==1 and int(on_table.total)<model.goal():
        if d.swaps>0:
            return tr2("剩一格，还能换 %d 次。选一张只换它，不选就换整手。","One space left. %d redraws left. Pick one card to swap it, or redraw the whole hand.")%d.swaps if d.swaps>1 else tr2("剩一格，最后一次换牌。可以换一张，也可以换整手。","One space and one redraw left. Swap a card or redraw the whole hand.")
        return tr2("最后一格。拿起一张牌，试试能得几分。","Last space. Hold a card over it to see the score.")
    if lesson():
        if d.board[4]<0:
            return tr2("拖一张 5 到正中间。也可以先点手牌，再点空格。","Drag a 5 to the centre. Or tap a card, then an empty square.")
        if d.board[3]<0 or d.board[5]<0:
            return tr2("在 5 两旁放 4 和 6，凑成顺子。两边的顺序随你。","Put a 4 and a 6 either side of the 5. A straight scores in either order.")
        if d.board[1]<0 or d.board[7]<0:
            return tr2("顺子得了 5 分。再让中间的 5 跟上、下两张 5 凑成三条。","Five for the straight. Add a 5 above and below the middle one for three of a kind.")
        return tr2("中间的 5 用了两次！四个角还空着，找找还有哪一列能得分。","That 5 scored twice! Try scoring again with the corners.")
    return tr2("横、竖各算一次。拿起牌，在空格上看看能多得几分。","Each row and column scores once. Hold a card over an empty space to preview the gain.")

func line_text(item:Array)->String:
    var idx:int=item[1]
    var prefix:=""
    if idx>=0:
        prefix=[tr2("行","Row "),tr2("列","Col "),tr2("斜","Diag ")][idx/3]+str(idx%3+1)+"   "
    return prefix+NAMES[item[0]][int(en)]+"   +"+str(item[2])

func log_text(limit:int)->String:
    var rows:=PackedStringArray()
    var special:=0
    var history:Array=on_table.log.slice(0,limit)
    for item:Array in history:
        if item[1]<0:
            special+=int(item[2])
        elif item[2]>0 or history.size()<=6:
            rows.append(line_text(item))
    if special:rows.append(tr2("强化合计  +%d","Upgrades   +%d")%special)
    if rows.is_empty():return tr2("凑齐一行或一列，\n这里记下这一手。","Complete a row or column to start the tally.")
    return "\n".join(rows)

func next_hand(slot:int,index:int)->String:
    if lesson():return dial_text()
    var rows:=model.continuations(slot,index)
    if rows.is_empty():return tr2("这里暂时没有成牌。","No new hand here yet.")
    var tips:=PackedStringArray([tr2("能接成牌的张数","Cards that score")])
    for row:Array in rows:
        var n:=int(row[0])
        var axis:String=[tr2("行","Row "),tr2("列","Col "),tr2("斜","Diag ")][n/3]+str(1+n%3)
        tips.append(axis+tr2("   手上 %d 张 · 牌堆 %d 张","   Hand %d · Pile %d")%[row[1],row[2]])
    return "\n".join(tips)

func update_preview(index:int,force:=false)->void:
    if playing or model.data.phase!="play" or not is_instance_valid(hint):return
    if index==over and not force:return
    over=index
    var picked:=pressed if dragging else choice
    var preview:=model.preview(picked,index)
    path.clear()
    tagged.clear()
    if is_instance_valid(ghost):
        ghost.hide()
        ghost.queue_free()
        ghost=null
    preview_total.text=""
    if not preview.is_empty():
        if not dragging:
            ghost=Cards.face(page,model.data.hand[picked],slots[index].get_rect(),"PreviewFace",en)
            ghost.modulate.a=.72
            ghost.mouse_filter=MOUSE_FILTER_IGNORE
        if preview.delta>0:
            preview_total.text="%d  →  %d"%[on_table.total,preview.total]
        for i in (8 if "diag" in model.data.rules else 6):
            if index in Rules.LINES[i]:path.append(i)
        var made:=PackedStringArray()
        for item:Array in preview.lines:
            if item[2]>0:
                made.append(line_text(item))
                tagged[item[1]]=item[2]
        for item:Array in preview.additions:made.append(line_text(item))
        potential.text=tr2("落在这里  +%d","Here   +%d")%preview.delta
        if model.data.board.count(-1)==1:
            var gap:=model.goal()-int(preview.total)
            potential.text=tr2("+%d  ·  还差 %d","+%d  ·  %d short")%[preview.delta,gap] if gap>0 else tr2("+%d  ·  达标","+%d  ·  Target met")%preview.delta
            if gap>0 and model.data.swaps>0 and made.size()<=4:
                made.append(tr2("还能换 %d 次","Redraws left   %d")%model.data.swaps)
        if made.size()>5:
            var extra:=0
            for row in preview.additions:extra+=int(row[2])
            made.resize(made.size()-preview.additions.size())
            made.append(tr2("强化合计   +%d","Upgrades   +%d")%extra)
        hint.text="\n".join(made) if not made.is_empty() else next_hand(picked,index)
    else:
        potential.text=tr2("已达标","Target met") if on_table.total>=model.goal() else tr2("还差 %d 分","%d to go")%(model.goal()-int(on_table.total))
        hint.text=error if error else dial_text()
    if is_instance_valid(rack):rack.text=(tr2("换这一张   × %d","Swap one   × %d") if choice>=0 else tr2("换一手   × %d","Redraw   × %d"))%model.data.swaps
    if is_instance_valid(rack):UI.fit_action(rack,22,15)
    P.fit(hint,24)
    for i in 9:
        if model.data.board[i]==-1:Cards.skins(slots[i],true,not preview.is_empty() and i==index)
    trace.queue_redraw()

func trace_lines()->void:
    for i:int in path:
        var row:Array=Rules.LINES[i]
        var a:=slots[row[0]].get_rect().get_center()
        var b:=slots[row[2]].get_rect().get_center()
        var v:=Vector2(0,91) if i<3 else (Vector2(85,0) if i<6 else Vector2.ZERO)
        if i in [2,5]:v=-v
        var ink:=Color("ffd275cd")
        if i>=6:ink.a=.33
        trace.draw_line(a-v,b-v,ink,4,true)
        for point in [a-v,b-v]:trace.draw_circle(point,5,ink,true,-1,true)
        if i<6 and tagged.get(i,0)>0:
            var at:=Vector2(1072,b.y) if i<3 else Vector2(a.x,35)
            trace.draw_circle(at,24,Color("381e24"),true,-1,true)
            trace.draw_circle(at,22,HONEY,true,-1,true)
            trace.draw_string(UI.ACTION_FONT,at+Vector2(-24,7),"+"+str(tagged[i]),HORIZONTAL_ALIGNMENT_CENTER,48,20,Color("512633"))

func flash(log:Array)->void:
    path.clear()
    tagged.clear()
    for item:Array in log:
        if item[1]<0 or item[2]<=0:continue
        path.append(item[1])
        tagged[item[1]]=item[2]
        var delay:=0.0
        for i:int in Rules.LINES[item[1]]:
            var b:=slots[i]
            b.self_modulate=Color("ffe2a2")
            if not quiet:
                var t:=b.create_tween()
                t.tween_property(b,"scale",Vector2.ONE*1.055,.09).set_delay(delay)
                t.tween_property(b,"scale",Vector2.ONE,.12)
                delay+=.038
            b.create_tween().tween_property(b,"self_modulate",Color.WHITE,.31)
    trace.queue_redraw()

func finish_count()->void:
    if not playing:return
    playing=false
    repaint()

func settle_table()->void:
    if playing or model.data.phase!="lock":return
    # Preserve the curve and the settlement before any skippable feedback.
    var before:=model.data.duplicate(true)
    var journey=game.campaign.journey
    var old:Dictionary=journey.state.get("squares",{})
    if not model.settle():return
    journey.state.squares=model.data.duplicate(true)
    if not journey.save():
        model.data=before
        journey.state.squares=old
        error=tr2("没能写下分数。再试一次。","The score didn’t save. Try again.")
        repaint()
        return
    if quiet:
        repaint()
        return
    playing=true
    if page.has_node("LockNotice"):page.get_node("LockNotice").hide()
    for nested:Button in page.find_children("*","Button",true,false):
        if nested.name!=&"LeaveSquares":nested.disabled=true
    var ticket:=phase_id
    var tally:=0
    var log:Array=on_table.log
    for b in page.get_children():
        if b is Button and b.name!=&"LeaveSquares":
            b.disabled=true
            if str(b.name) in ["Settle","UndoCard"]:b.hide()
    action("SkipCount",tr2("看结果","Show result"),Rect2(650,716,300,72),finish_count,true)
    potential.text=tr2("计分中","Counting")
    for n in log.size():
        if not is_inside_tree() or not playing or ticket!=phase_id:return
        var row:Array=log[n]
        tally+=int(row[2])
        score.text="%d / %d"%[tally,model.goal()]
        lines.text=log_text(n+1)
        P.fit(lines,23)
        hint.text=line_text(row)
        flash([row])
        if row[2]>0:game.sound.play("letter_postage",-13.0+minf(6,n*.8))
        await get_tree().create_timer(.19 if row[2]>0 else .08).timeout
    if ticket==phase_id:finish_count()

func _notification(event:int)->void:
    if event in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and pressed>=0:release_hand()

func release_hand()->void:
    var old:=pressed
    pressed=-1
    dragging=false
    if old>=0:return_home(old)
    update_preview(-1,true)

func slot_at(point:Vector2)->int:
    for i in slots.size():
        if slots[i].get_rect().grow(5).has_point(point) and model.data.board[i]<0:return i
    return -1

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or not is_instance_valid(game.modal) or game.modal!=get_parent():return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
        if not detail.is_empty():toggle(detail)
        elif pressed>=0:release_hand()
        else:return
        get_viewport().set_input_as_handled()
        return
    if detail=="recap" and event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
        seek_to(past_round,past_step+(1 if event.keycode==KEY_RIGHT else -1))
        get_viewport().set_input_as_handled()
        return
    if not detail.is_empty() or playing or model.data.phase!="play":return
    var cursor:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position if event is InputEventMouse else Vector2.ZERO
    if event is InputEventMouseMotion:
        if pressed==-1:
            if choice>=0:update_preview(slot_at(cursor))
            return
        if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
            release_hand()
            return
        if dragging or cursor.distance_to(press_at)>6:
            dragging=true
            var b:=hand[pressed]
            b.z_index=5
            b.position=cursor-grip
            # Keep the point under the finger, including at the bent outer cards.
            update_preview(slot_at(cursor))
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton:
        if event.button_index==2 and event.pressed and (pressed>=0 or choice>=0):
            choice=-1
            release_hand()
            repaint()
            get_viewport().set_input_as_handled()
            return
        if event.button_index!=1:return
        if event.pressed and pressed==-1:
            # At the fan edges the card on top owns the shared sliver.
            var order:=range(hand.size())
            order.reverse()
            order.sort_custom(func(a,b):return hand[a].z_index>hand[b].z_index)
            for i:int in order:
                var b:=hand[i]
                if not Rect2(Vector2.ZERO,b.size).has_point(b.get_transform().affine_inverse()*cursor):continue
                pressed=i
                press_at=cursor
                stop_motion(b)
                grip=cursor-b.position
                game.sound.play("paper_touch",-10)
                get_viewport().set_input_as_handled()
                return
        elif not event.pressed and pressed!=-1:
            var slot:=slot_at(cursor)
            var which:=pressed
            var moved:=dragging or cursor.distance_to(press_at)>6
            get_viewport().set_input_as_handled()
            if event.canceled:release_hand()
            elif moved and slot>=0:
                pressed=-1
                dragging=false
                choice=which
                place(slot)
            elif moved:
                release_hand()
                game.sound.play("letter_slide",-7)
            else:
                pressed=-1
                focus_choice(which,false)
    elif event is InputEventKey and event.pressed and not event.echo and pressed<0:
        if event.keycode>=KEY_1 and event.keycode<KEY_1+hand.size():focus_choice(event.keycode-KEY_1)
        elif event.keycode==KEY_Z and event.ctrl_pressed:commit(model.undo)
        else:return
        get_viewport().set_input_as_handled()

func board()->void:
    var d:=model.data
    for i in 9:
        var at:=Vector2(557+(i%3)*170,60+(i/3)*182)
        var live:bool=not playing and (d.phase=="edit" or (d.phase=="play" and d.board[i]<0))
        var b:=Cards.face(page,d.board[i],Rect2(at,SLOT),"Slot"+str(i),en,live,d.phase=="edit" and choice==i)
        slots.append(b)
        if live:
            b.pressed.connect(place.bind(i))
            b.focus_entered.connect(update_preview.bind(i))
        if last_card>=0 and int(d.board[i])==last_card and not quiet:
            var t:=b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            t.tween_property(b,"position",at,.17).from(last_position)
            t.tween_property(b,"scale",Vector2.ONE,.17).from(Vector2.ONE*1.13)
    last_card=-1
    trace=Control.new()
    P.quiet(trace,page,Rect2(0,0,1600,900))
    trace.draw.connect(trace_lines)

func legend()->void:
    var d:=model.data
    # Keep the grid and hand clear. The score and the pen marks use the
    # tabletop directly; only the two sheets you can consult are paper.
    P.text(page,tr2("方寸之间","Between the Squares"),Rect2(138,67,343,56),32 if en else 38,IVORY,true)
    P.text(page,tr2("第 %d 轮   /   5","Round %d   /   5")%(1+int(d.round)),Rect2(153,127,309,39),23,HONEY,true)
    score=P.text(page,"%d / %d"%[on_table.total,model.goal()],Rect2(139,165,330,78),61,IVORY,true)
    score.name="Total"
    var progress:=clampf(float(on_table.total)/model.goal(),0,1)
    P.paint(page,Rect2(170,253,264,9),Color("251829"),4)
    if progress>0:P.paint(page,Rect2(170,253,264*progress,9),HONEY,4)
    potential=P.text(page,tr2("本轮得分","Round score"),Rect2(136,266,333,52),27,HONEY,true)
    preview_total=P.text(page,"",Rect2(173,312,256,36),24,IVORY,true)
    preview_total.name="PlannedScore"
    var slip:=UI.paper_leaf(page,Rect2(150,360,313,269))
    slip.rotation=-.029
    Wire.paper_clip(slip,true,.45)
    for i in 5:
        var kind:String=["pair","flush","straight","triple","run"][i]
        var bonus:=0
        if kind in d.rules:bonus={"pair":3,"flush":4,"straight":4,"triple":6}[kind]
        if kind=="run":bonus=4*int("straight" in d.rules)+4*int("flush" in d.rules)
        var tint:=P.VERMILION if bonus else P.INK
        P.text(slip,NAMES[kind][int(en)],Rect2(29,15+i*37,181,38),23,tint)
        P.text(slip,"+"+str(Rules.POINTS[kind]+bonus),Rect2(199,15+i*37,73,38),24,tint,true)
    P.paint(slip,Rect2(21,207,269,2),Color("b99b74"),0)
    P.ink_button(slip,"Rules",tr2("牌型与强化  ›","Hands & rules  ›"),Rect2(16,211,281,53),toggle.bind("rules"))
    var showing_lesson:bool=lesson() and on_table.log.is_empty()
    # Leave the centre clear while the first hands form. A shorter slip
    # has room for two to four lines and the available upgrades.
    var short:bool=not showing_lesson and d.phase=="play" and on_table.log.size()<=3
    var ticket:=UI.paper_leaf(page,Rect2(1119,133,326,300) if short else Rect2(1119,87,326,408))
    ticket.pivot_offset=ticket.size*.5
    ticket.rotation=.026
    Wire.paper_clip(ticket,false,.72)
    if not d.get("recaps",[]).is_empty():
        P.ink_button(ticket,"Replay",tr2("回看这一局 ›","Replay rounds ›"),Rect2(39,14,276,50),review_game)
    else:
        P.text(ticket,tr2("本轮记分","Score slip"),Rect2(29,10,280,52),27,P.VERMILION,true)
    P.paint(ticket,Rect2(21,66,284,2),Color("a9865a"),0)
    lines=P.text(ticket,log_text(on_table.log.size()),Rect2(23,85,280,301),24,P.INK)
    lines.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    lines.name="Lines"
    if showing_lesson:
        lines.text=tr2("同一张牌，两次得分","One card scores twice")
        lines.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        lines.position=Vector2(18,73)
        lines.size=Vector2(291,42)
        P.fit(lines,23)
        illustrate(ticket)
    elif not d.rules.is_empty():
        lines.size.y=106 if short else 216
        P.fit(lines,23)
        var row:=Cards.button(ticket,"Equipped",Rect2(12,ticket.size.y-103,302,95),true)
        for state in ["normal","hover","pressed"]:row.add_theme_stylebox_override(state,StyleBoxEmpty.new())
        var names:=PackedStringArray()
        for i in d.rules.size():
            var key:String=d.rules[i]
            names.append(NAMES[key][int(en)])
            var art:=Cards.mount_stamp(row,key,Rect2(151-35*d.rules.size()+70*i,9,68,77))
            art.rotation=(-.07 if i%2==0 else .048)
        row.accessibility_name=", ".join(names)
        row.tooltip_text=row.accessibility_name
        row.pressed.connect(toggle.bind("rules"))
    elif short:
        lines.size.y=143
        P.fit(lines,24)
        P.paint(ticket,Rect2(21,230,284,2),Color("ac886380"),0)
        var used:int=9-d.board.count(-1)
        P.text(ticket,tr2("已放下  %d / 9","Cards down   %d / 9")%used,Rect2(14,235,298,54),22,P.TEAL,true)
    if d.phase=="won":
        win_stamp(ticket)
        lines.text=tr2("五轮合计　%d 分","Total   %d pts")%d.history.reduce(func(a,b):return a+b,0)
        lines.size.y=90
        lines.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        lines.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        P.fit(lines,27)
    var tips:=Rect2(1095,446,365,166) if short else Rect2(1095,496,365,144)
    hint=P.text(page,error if error else dial_text(),tips,24,IVORY,true)
    hint.name="HintLine"
    for n in 4:
        var back:=Cards.backing(page,Rect2(1286+n*3,647-n*3,109,154))
        back.pivot_offset=back.size*.5
        back.rotation=.13-n*.029
    var deck:=Cards.button(page,"Deck",Rect2(1235,628,211,187),true)
    for style in ["normal","hover","pressed"]:deck.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    var band:=UI.paper_leaf(deck,Rect2(11,59,196,61))
    band.rotation=-.055
    deck.accessibility_name=tr2("余牌 %d","Draw pile  %d")%d.draw.size()
    P.text(band,deck.accessibility_name,Rect2(6,4,184,52),25,P.TEAL,true)
    deck.pressed.connect(toggle.bind("deck"))
    P.text(page,tr2("局号 %d","Seed %d")%d.seed,Rect2(1212,801,249,39),18,IVORY,true)

func win_stamp(memo:Control)->void:
    var seal:=P.quiet(Control.new(),memo,Rect2(38,189,250,107))
    seal.name="FiveRoundsClear"
    seal.pivot_offset=seal.size*.5
    seal.rotation=-.078
    seal.draw.connect(func():
        var red:=Color("aa4339de")
        var r:=Rect2(Vector2.ZERO,seal.size)
        seal.draw_rect(r,red,false,5,true)
        seal.draw_rect(r.grow(-7),red,false,2,true)
        var label:=tr2("五 轮 全 胜","FIVE ROUNDS")
        seal.draw_string(UI.ACTION_FONT,Vector2(0,56),label,HORIZONTAL_ALIGNMENT_CENTER,250,29,red)
        for k in 5:
            var x:=51.0+37*k
            seal.draw_circle(Vector2(x,80),10,red,false,2.0,true)
            seal.draw_polyline(PackedVector2Array([Vector2(x-5,80),Vector2(x-1,85),Vector2(x+9,72)]),red,3,true))
    if not quiet:
        var t:=seal.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        t.tween_property(seal,"scale",Vector2.ONE,.22).from(Vector2.ONE*1.27)
        t.parallel().tween_property(seal,"modulate:a",1.0,.13).from(0.0)

func deal()->void:
    var d:=model.data
    for i in d.hand.size():
        var b:=Cards.face(page,d.hand[i],Rect2(0,0,164,210),"Hand"+str(i),en,true,choice==i)
        hand.append(b)
        b.position=home(i)
        b.rotation=(float(i)-(d.hand.size()-1)*.5)*.072
        b.mouse_entered.connect(return_home.bind(i))
        b.mouse_exited.connect(return_home.bind(i))
        b.focus_entered.connect(return_home.bind(i))
        b.focus_exited.connect(return_home.bind(i))
        b.pressed.connect(focus_choice.bind(i))
    rack=action("Refresh","",Rect2(184,655,221,68),redraw_hand,true)
    rack.disabled=d.swaps<=0
    var undo:=action("UndoCard",tr2("撤销","Undo"),Rect2(185,733,219,60),commit.bind(model.undo,"letter_slide"))
    undo.disabled=d.undo.is_empty() or d.used
    rack.tooltip_text=tr2("先选牌可只换一张，不选则换整手。","Select one to swap it, or clear the selection to redraw all.")
    update_preview(-1,true)

func redraw_hand()->void:
    var old:=choice
    if commit(model.refresh.bind(choice),"sheet_turn") and not quiet:
        for i in hand.size():
            if old<0 or i==hand.size()-1:hand[i].set_meta("lift",P.arrive(hand[i],Vector2(124,-53),.16+i*.03))

func offer()->void:
    var d:=model.data
    P.text(page,tr2("第 %d 轮　·　%d 分","Round %d   ·   %d points")%[int(d.round)+1,on_table.total],Rect2(449,71,702,57),30,HONEY,true)
    P.text(page,tr2("选一枚邮票","Choose a stamp"),Rect2(384,121,832,86),50,IVORY,true)
    P.text(page,tr2("带着它的规则打完这一局。","Its rule stays in play for the rest of this game."),Rect2(273,208,1054,49),25,IVORY,true)
    for i in 3:
        var key:String=d.offers[i]
        var b:=Cards.button(page,"Offer"+str(i),Rect2(231+389*i,299,360,427),true)
        Cards.skins(b,false)
        b.rotation=[-.041,.008,.04][i]
        b.accessibility_name=NAMES[key][int(en)]+" "+EFFECTS[key][int(en)]
        b.pressed.connect(commit.bind(model.upgrade.bind(key),"letter_postage"))
        Cards.mount_stamp(b,key,Rect2(74,21,212,188))
        P.text(b,NAMES[key][int(en)],Rect2(15,222,330,56),33,P.VERMILION,true)
        P.text(b,EFFECTS[key][int(en)],Rect2(25,276,310,82),23,P.INK,true)
        P.paint(b,Rect2(34,365,292,2),Color("af936b86"),0)
        var gain:=int(Rules.score(d.board,d.rules+[key]).total)-int(on_table.total)
        var example:=tr2("刚才这盘能多得 %d 分","Last board: +%d")%gain
        if key in ["choice","refresh"]:example=tr2("下次发牌生效","Next deal")
        P.text(b,example,Rect2(10,369,340,47),21,P.TEAL,true)
        if not quiet:
            b.modulate.a=0
            var reveal:=b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            reveal.tween_property(b,"modulate:a",1.0,.22).set_delay(.05*i)
            reveal.tween_property(b,"position:y",299.0,.28).from(368.0)
            b.set_meta("lift",reveal)
        b.mouse_entered.connect(raise_offer.bind(b,true))
        b.mouse_exited.connect(raise_offer.bind(b,false))
        b.focus_entered.connect(raise_offer.bind(b,true))
        b.focus_exited.connect(raise_offer.bind(b,false))
    action("Replay",tr2("回看这一轮","Review round"),Rect2(665,755,270,62),review_game)
    if not error.is_empty():P.text(page,error,Rect2(383,260,834,37),20,HONEY,true)

func raise_offer(card:Button,lift:bool)->void:
    if not is_instance_valid(card) or not card.is_inside_tree():return
    card.z_index=int(lift)+1
    card.modulate.a=1
    if quiet:return
    stop_motion(card)
    var t:=card.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel()
    t.tween_property(card,"scale",Vector2.ONE*(1.05 if lift else 1.0),.14)
    t.tween_property(card,"position:y",282.0 if lift else 299.0,.14)
    card.set_meta("lift",t)

func results()->void:
    var d:=model.data
    var memo:=P.paper(page,Rect2(455,657,696,191),-.009)
    memo.name="LockNotice"
    if d.phase=="edit":
        P.text(memo,tr2("改造牌库","Shape the deck")+"   /   "+(Cards.caption(d.board[choice],en) if choice>=0 else tr2("选桌面一张","Pick a card above")),Rect2(17,13,661,69),32,P.INK,true)
        for i in 3:
            var key:String=["clone","remove","skip"][i]
            var b:=P.ink_button(memo,key,[tr2("复制一张","Copy"),tr2("移除一张","Remove"),tr2("直接发牌","Skip")][i],Rect2(26+i*219,97,202,70),commit.bind(model.edit.bind(key,choice),"sheet_turn"),true)
            b.disabled=i<2 and choice<0
    elif d.phase=="lock":
        P.text(memo,tr2("九张已落定","Nine cards down"),Rect2(17,13,661,67),32,P.TEAL,true)
        P.ink_button(memo,"UndoCard",tr2("撤销一次","Undo once"),Rect2(50,91,243,70),commit.bind(model.undo,"letter_slide")).disabled=d.undo.is_empty() or d.used
        P.ink_button(memo,"Settle",tr2("逐行计分","Score round"),Rect2(318,91,332,70),settle_table,true)
    else:
        var history:=PackedStringArray()
        for amount in d.history:history.append(str(amount))
        P.text(memo,tr2("每轮得分","By round")+"   /   "+"   ·   ".join(history),Rect2(17,13,661,68),29,P.INK,true)
        P.ink_button(memo,"Retry",tr2("同一局重试","Retry deal"),Rect2(40,94,291,69),restart.bind(true))
        P.ink_button(memo,"NewDeal",tr2("重新洗牌","New shuffle"),Rect2(350,94,303,69),restart.bind(false),true)

func review_game()->void:
    if playing or model.data.get("recaps",[]).is_empty():return
    seek_to(model.data.recaps.size()-1,9)

func seek_to(index:int,step:int)->void:
    if playing or index<0 or index>=model.data.recaps.size():return
    past_round=index
    var log:Dictionary=model.data.recaps[index]
    past_step=clampi(step,1,9) if log.sequence.size()==9 else 9
    detail="recap"
    repaint()
    game.sound.play("paper_touch",-11)

func draw_recap(sheet:Control)->void:
    var rec:Dictionary=model.data.recaps[past_round]
    var view:=Rules.rewind(rec,past_step)
    P.text(sheet,tr2("第 %d 轮","Round %d")%rec.round,Rect2(77,36,260,72),37,P.TEAL)
    for i in model.data.recaps.size():
        var n:int=model.data.recaps[i].round
        var tab:=P.ink_button(sheet,"Round"+str(n),str(n),Rect2(555+i*78,42,65,58),seek_to.bind(i,9),i==past_round)
        tab.accessibility_name=tr2("重看第 %d 轮","Review round %d")%n
    P.text(sheet,"%d / %d"%[view.tally.total,rec.goal],Rect2(957,30,257,79),46,P.VERMILION,true)
    P.paint(sheet,Rect2(66,112,1144,2),Color("b3986f"),0)
    var felt:=P.paint(sheet,Rect2(63,134,458,484),FELT,21,6)
    for i in 9:
        var box:=Rect2(39+(i%3)*132,19+(i/3)*151,111,143)
        if view.board[i]<0:
            Cards.face(felt,-1,box,"OpenPast"+str(i),en)
        else:
            if view.last==i:P.paint(felt,box.grow(5),HONEY,9)
            Cards.face(felt,view.board[i],box,"Replayed"+str(i),en)
    var summary:=PackedStringArray()
    for row:Array in view.tally.log:
        if row[2]>0:summary.append(line_text(row))
    if summary.is_empty():summary.append(tr2("还没凑成牌型。","No hand made yet."))
    var timeline:=P.text(sheet,"\n".join(summary),Rect2(572,156,372,427),25,P.INK)
    timeline.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    if rec.sequence.size()==9:
        P.text(sheet,tr2("第 %d 手","Card %d of 9")%past_step,Rect2(943,163,262,60),31,P.TEAL,true)
        P.text(sheet,Cards.caption(rec.board[view.last],en),Rect2(931,232,286,70),25,P.INK,true)
        P.text(sheet,"+%d"%view.gain,Rect2(954,304,234,91),52,P.VERMILION,true)
        P.ink_button(sheet,"Earlier",tr2("上一手","Previous"),Rect2(976,415,205,62),seek_to.bind(past_round,past_step-1)).disabled=past_step==1
        P.ink_button(sheet,"Later",tr2("下一手","Next"),Rect2(976,497,205,62),seek_to.bind(past_round,past_step+1)).disabled=past_step==9
    else:
        P.text(sheet,tr2("旧牌局，只留了最后的桌面。","This older deal only kept the final table."),Rect2(932,230,265,189),24,P.TEAL,true)

func unfold()->void:
    # Never show the order of the draw pile. Copies of the same face share a count.
    var cover:=P.paint(page,Rect2(0,0,1600,900),Color("0a1519bb"),0)
    cover.mouse_filter=MOUSE_FILTER_STOP
    var sheet:=P.paper(cover,Rect2(159,83,1282,742),-.008)
    var d:=model.data
    P.close_tab(cover,Rect2(1469,51,74,70),toggle.bind(detail)).name="FoldNote"
    if detail=="recap":
        draw_recap(sheet)
    elif detail=="deck":
        P.text(sheet,tr2("余牌  %d     /     牌库  %d","Draw pile  %d     /     Deck  %d")%[d.draw.size(),d.deck.size()],Rect2(52,35,1178,75),38,P.INK,true)
        P.text(sheet,tr2("只列余牌，不按抽取次序。浅色已无剩余，数字表示份数。","Remaining cards by suit. Pale cards are out. A number below a card means extra copies."),Rect2(74,108,1139,53),25,P.TEAL,true)
        var counts:={}
        for card:int in d.draw:counts[card%52]=int(counts.get(card%52,0))+1
        for i in 52:
            var x:=75+(i%13)*88
            var y:=178+(i/13)*113
            var card:=Cards.face(sheet,i,Rect2(x,y,71,95),"Draw"+str(i),en)
            if not counts.has(i):card.modulate.a=.25
            elif counts[i]>1:
                var badge:=P.paint(sheet,Rect2(x+23,y+73,54,30),RED,12)
                P.text(badge,"×"+str(counts[i]),Rect2(0,0,54,30),19,IVORY,true)
    else:
        P.text(sheet,tr2("凑三张","Making a hand"),Rect2(64,35,532,95),38,P.VERMILION)
        P.text(sheet,tr2("每个横排、竖列只算最高的一种。A 是 1，K 是 13，首尾不相连。","Score the best hand once in each row and column. A is 1. K is 13. No wrapping around."),Rect2(65,134,516,119),25)
        var sample:=[[4,17,36],[1,8,12],[3,17,31],[4,17,30],[6,7,8]]
        for i in 5:
            var key:String=["pair","flush","straight","triple","run"][i]
            var y:=277+i*70
            for k in 3:
                var card:int=sample[i][k]
                var swatch:=P.paint(sheet,Rect2(69+k*70,y,58,55),Color("fff7e0"),6,2)
                var ink:=RED if Rules.suit(card)%2 else INK
                swatch.draw.connect(Cards.pip.bind(swatch,Rules.suit(card),Vector2(42,29),10,ink))
                P.text(swatch,Cards.rank_label(card),Rect2(3,3,25,48),23,ink,true)
            P.text(sheet,NAMES[key][int(en)]+"  +"+str(Rules.POINTS[key]),Rect2(306,y,270,54),24)
        P.paint(sheet,Rect2(623,75,2,555),Color("c1a47a"),0)
        P.text(sheet,tr2("带进本轮的规则","Active upgrades"),Rect2(687,34,525,89),36,P.TEAL)
        if d.rules.is_empty():
            Cards.mount_stamp(sheet,"cross",Rect2(807,161,242,213))
            P.text(sheet,tr2("第一轮先试试交叉。横排 4、5、6 和竖列三个 5，共用一张 5 可以得 13 分。达标后选一张强化，接着可以改造牌库。","Try crossing a row of 4, 5, 6 with a column of three 5s. The shared 5 helps score 13. Meet the target to choose an upgrade and then edit your deck."),Rect2(681,390,507,218),26)
        for i in d.rules.size():
            var key:String=d.rules[i]
            Cards.mount_stamp(sheet,key,Rect2(673,135+124*i,81,89))
            P.text(sheet,NAMES[key][int(en)],Rect2(771,121+124*i,447,43),25,P.VERMILION)
            P.text(sheet,EFFECTS[key][int(en)],Rect2(771,166+124*i,449,77),23)
    P.ink_button(sheet,"BackToBoard",tr2("回到桌面","Back to table"),Rect2(489,642,313,73),toggle.bind(detail),true).grab_focus()

func repaint()->void:
    phase_id+=1
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    page=Control.new()
    UI.place(page,self,Rect2(0,0,1600,900))
    hand.clear()
    slots.clear()
    path.clear()
    tagged.clear()
    pressed=-1
    dragging=false
    over=-1
    rack=null
    var scoring_rules:Array=model.data.rules
    if model.data.phase=="edit":
        # The selected stamp belongs to the next round. The board still
        # shows the round that paid for it, even after reopening the save.
        var recaps:Array=model.data.get("recaps",[])
        scoring_rules=recaps.back().rules if not recaps.is_empty() else scoring_rules.slice(0,-1)
    on_table=Rules.score(model.data.board,scoring_rules)
    if not detail.is_empty():
        unfold()
        return
    if model.data.phase=="upgrade":
        offer()
    else:
        board()
        legend()
        if model.data.phase=="play":deal()
        else:results()
    var close:=P.close_tab(page,Rect2(1511,12,74,70),game._dismiss_modal.bind(true))
    close.name="LeaveSquares"
    close.accessibility_name=tr2("收起牌局","Save and leave")

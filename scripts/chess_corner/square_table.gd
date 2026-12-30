extends Control
const UI=preload("res://scripts/ui/paper_ui.gd")
const Rules=preload("res://scripts/chess_corner/squares.gd")
const INK:=Color("344942")
const RED:=Color("9a413a")
const NAMES:={
    "pair":["对子","Pair"],"triple":["三条","Three of a kind"],"straight":["顺子","Straight"],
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
    "refresh":["每轮多换两次牌。","Two more redraws per round."],
    "center":["中心每参与一个牌型 +3。","Each hand through the centre adds 3."],
    "edges":["横竖相邻同点每对 +3。","Each horizontal or vertical pair of equal neighbours adds 3."]
}

const P=preload("res://scripts/ui/town_stationery.gd")
const Cards=preload("res://scripts/chess_corner/printed_deck.gd")
const HONEY:=Color("ffce79")
const IVORY:=Color("ffefc9")
const FELT:=Color("1b5552")
const SLOT:=Vector2(143,164)
const BOARD_ORIGIN:=Vector2(623,70)
const PITCH:=Vector2(209,177)
var selected:Array=[]
var vertical:=false
var batch_ghosts:Array[Control]=[]
var play_button:Button
var axis_button:Button
var landing:={}
var held_at:={}
var medals:Dictionary={}
var aim:=-1
var guide_rows:Dictionary={}
var pointer_input:=true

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
    if not host.campaign.active() or not host.campaign.at("chess_stall") or not (host.campaign.in_town_visit() or host.campaign.journey.state.events.radio.done):return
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
    mount_table()
    repaint()
    if not quiet:
        for i in hand.size():
            var card:=hand[i]
            card.set_meta("lift",P.arrive(card,Vector2(330,-145),.22+i*.045))

func tr2(zh:String,english:String)->String:return english if en else zh

func mount_table()->void:
    P.tabletop(self).name="StallWood"
    var mat:=P.paint(self,Rect2(18,14,1564,868),FELT,24,8)
    mat.name="CardTable"
    # Woven texture comes from the grain of the same blank stationery.
    P.picture(mat,P.stock(),Rect2(9,9,1546,850),Color("205f5f"))
    var fabric:=P.quiet(Control.new(),mat,Rect2(9,9,1546,850))
    fabric.draw.connect(func():
        for edge in [14,19]:
            var bounds:=Rect2(Vector2.ONE*edge,fabric.size-Vector2.ONE*edge*2)
            fabric.draw_rect(bounds,Color("bbca9059"),false,1.45,true)
        for i in 4:
            var origin:=Vector2(17 if i%2==0 else fabric.size.x-17,17 if i<2 else fabric.size.y-17)
            Cards.pip(fabric,3,origin,7,Color("ead699af")))

func action(id:String,copy:String,box:Rect2,cb:Callable,strong:=false)->Button:
    var b:=UI.ink_action(page,copy,box,cb)
    b.name=id
    var fill:=Color("d65b38") if strong else Color("eec77a")
    var light:=Color("fff7de") if strong else Color("282f36")
    for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
        var skin:=StyleBoxFlat.new()
        skin.set_corner_radius_all(12)
        skin.bg_color=fill.lightened(.11) if state=="hover" else fill
        skin.border_color=Color("8c3428") if strong else Color("ae7641")
        skin.border_width_bottom=3 if state=="pressed" else 6
        if state=="focus":
            skin.bg_color=Color.TRANSPARENT
            skin.border_color=Color("fff6b5")
            skin.set_border_width_all(2)
        elif state=="disabled":
            skin.bg_color=Color("336562")
            skin.border_color=Color("143d3d")
        else:
            skin.shadow_color=Color("0d292a80")
            skin.shadow_offset=Vector2(0,4)
            skin.shadow_size=4
        b.add_theme_stylebox_override(state,skin)
        b.add_theme_color_override("font_"+state+"_color" if state!="normal" else "font_color",light if state!="disabled" else Color("b0c6af"))
    UI.fit_action(b,27,17)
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
        selected.clear()
        aim=-1
        detail=""
        game.sound.play(cue,-5)
    else:
        journey.state.squares=old
        model.data=previous
        held_at.clear()
        error=tr2("未能保存。手牌没变，可以重试。","Couldn’t save. Your hand is unchanged.")
        landing.clear()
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

func first_cell()->int:
    if aim>=0 and model.data.board[aim]<0:return aim
    if lesson():
        if selected.size()==1 and model.data.board[4]<0:return 4
        var lane: Array=Rules.LINES[4 if vertical else 1]
        for i:int in lane:
            if model.data.board[i]<0:return i
    for i in ([0,1,2,3,4,5,6,7,8] if not vertical else [0,3,6,1,4,7,2,5,8]):
        if model.data.board[i]<0:return i
    return -1

func focus_choice(index:int,keyboard:=true)->void:
    if model.data.phase=="edit":
        choice=-1 if index==choice else index
        repaint()
        return
    if index in selected:selected.erase(index)
    else:
        if selected.size()>=mini(3,model.data.board.count(-1)):selected.pop_front()
        selected.append(index)
    choice=int(selected.front()) if not selected.is_empty() else -1
    if selected.size()<=2:aim=-1
    for i in hand.size():
        Cards.skins(hand[i],false,i in selected)
        mark_pick(i)
        return_home(i)
    game.sound.play("paper_touch",-7)
    var at:=first_cell()
    update_preview(at if selected.size()>1 or (keyboard and choice>=0) else -1,true)
    if choice>=0 and keyboard and at>=0:slots[at].grab_focus()

func change_axis()->void:
    if playing:return
    vertical=not vertical
    aim=-1
    game.sound.play("paper_touch",-8)
    var at:=first_cell() if not selected.is_empty() else -1
    update_preview(at,true)
    if not pointer_input and at>=0:slots[at].grab_focus()

func send_hand()->void:
    if choice>=0 and not playing:place(first_cell())

func place(index:int,grip_order:int=0)->void:
    if model.data.phase=="edit":
        focus_choice(index)
        return
    if choice<0:
        hint.text=tr2("先从手里挑一张。","Choose a card first.")
        return
    var tick:=model.plan(selected,index,vertical,grip_order)
    if tick.is_empty():return
    landing.clear()
    held_at.clear()
    for i in hand.size():held_at[model.data.hand[i]]=hand[i].position
    for k in selected.size():
        landing[tick.cells[k]]=hand[selected[k]].position
    if not commit(model.play_hand.bind(selected.duplicate(),index,vertical,grip_order),"paper_stop"):
        landing.clear()
        return
    held_at.clear()
    if tick.delta>0:
        flash(tick.lines+tick.additions)
        delta_tag(index,int(tick.delta))
        if not quiet:
            score.scale=Vector2.ONE*1.14
            score.create_tween().tween_property(score,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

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
    var spread:=161.0 if n<=4 else 150.0
    return Vector2(761+offset*spread,630+offset*offset*4-(27 if i in selected or hand[i].is_hovered() or hand[i].has_focus() else 0))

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
    var angle:=0.0 if i in selected or b.is_hovered() or b.has_focus() else (float(i)-(hand.size()-1)*.5)*.072
    b.z_index=2 if i in selected or b.is_hovered() or b.has_focus() else 0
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

func mark_pick(i:int)->void:
    var b:=hand[i]
    var badge:=b.get_node_or_null("Order")
    if is_instance_valid(badge):
        badge.visible=i in selected
        if badge.visible:badge.get_child(0).text=str(1+selected.find(i))

func add_pick(b:Button,index:int)->void:
    var tag:=P.paint(b,Rect2(65,-12,36,34),Color("b7452b"),17,3)
    tag.name="Order"
    P.text(tag,"",Rect2(0,0,36,34),22,IVORY,true)
    mark_pick(index)

func dial_text()->String:
    var d:=model.data
    match d.phase:
        "lost":return tr2("还差 %d 分。重试会发到同一副牌。","%d short. Retry to play this deal again.")%(model.goal()-int(on_table.total))
        "won":return tr2("换你洗牌！","Your shuffle!")
        "edit":return tr2("邮票和牌库的改动，从下一轮开始生效。","Your new stamp and deck changes take effect next round.")
        "upgrade":return tr2("选一条规则留到第五轮。","Choose a rule to keep for the rest of this game.")
        "lock":return tr2("九格都满了。结算之前还能撤销。","Nine down. Ready to score?") if not d.used else tr2("九格都满了。","All nine squares filled.")
    if d.phase=="play" and d.board.count(-1)==1 and int(on_table.total)<model.goal():
        if d.swaps>0:
            return tr2("剩一格，还能换 %d 次。选一张只换它，不选就换整手。","One space left. %d redraws left. Pick one card to swap it, or redraw the whole hand.")%d.swaps if d.swaps>1 else tr2("剩一格，最后一次换牌。可以换一张，也可以换整手。","One space and one redraw left. Swap a card or redraw the whole hand.")
        return tr2("最后一格。拿起一张牌，试试能得几分。","Last space. Hold a card over it to see the score.")
    if lesson():
        if d.board[4]<0 and d.board.count(-1)==9:
            return tr2("点出 4、5、6，试试顺子。也可以单拖一张 5 放在中间。","Pick 4, 5, 6 for a straight, or drag a 5 to the centre.")
        if d.board[4]<0:
            return tr2("中间留给 5，它能同时凑两手。","A 5 in the centre can score both ways.")
        if d.board[3]<0 or d.board[5]<0:
            return tr2("在 5 两旁放 4 和 6，凑成顺子。两边的顺序随你。","Put a 4 and a 6 either side of the 5. A straight scores in either order.")
        if d.board[1]<0 or d.board[7]<0:
            return tr2("顺子得了 5 分。再让中间的 5 跟上、下两张 5 凑成三条。","Five for the straight. Add a 5 above and below the middle one for three of a kind.")
        return tr2("一张 5，横着顺子，竖着三条。","That 5 scored twice! Try scoring again with the corners.")
    if d.rules.size()>0 and d.board.count(-1)==9:
        var newest:String=d.rules.back()
        return NAMES[newest][int(en)]+"\n"+EFFECTS[newest][int(en)]
    return tr2("选一到三张。横竖都能得分。","Pick up to three in order. Rows and columns both score.")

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
    if special:rows.append(tr2("邮票合计  +%d","Stamps   +%d")%special)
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
    var picks:=selected.duplicate()
    if dragging and pressed not in picks:picks=[pressed]
    var preview:=model.plan(picks,index,vertical,picks.find(pressed) if dragging else 0)
    if not preview.is_empty() and not dragging:aim=index
    for i in [3,4,5]:
        var sample:=page.get_node_or_null("Example"+str(i))
        if sample:
            sample.visible=picks.is_empty()
            slots[i].set_meta("guide",sample.visible)
            slots[i].queue_redraw()
    for b in batch_ghosts:
        if is_instance_valid(b):
            b.hide()
            b.queue_free()
    batch_ghosts.clear()
    ghost=null
    path.clear()
    tagged.clear()
    preview_total.text=""
    if not preview.is_empty():
        for k in picks.size():
            if dragging and picks.size()==1:continue
            var dst:int=preview.cells[k]
            var copy:=Cards.face(page,model.data.hand[picks[k]],slots[dst].get_rect(),"PreviewFace"+str(k),en)
            copy.modulate.a=.77
            copy.mouse_filter=MOUSE_FILTER_IGNORE
            batch_ghosts.append(copy)
            if not ghost:ghost=copy

        if preview.delta>0:
            preview_total.text="%d  →  %d"%[on_table.total,preview.total]
        var made:=PackedStringArray()
        for item:Array in preview.lines:
            if item[2]>0:
                path.append(item[1])
                made.append(line_text(item))
                tagged[item[1]]=item[2]
        for item:Array in preview.additions:made.append(line_text(item))
        potential.text=tr2("落在这里  +%d","Here   +%d")%preview.delta
        if model.data.board.count(-1)==picks.size():
            var gap:=model.goal()-int(preview.total)
            potential.text=tr2("+%d  ·  还差 %d","+%d  ·  %d short")%[preview.delta,gap] if gap>0 else tr2("+%d  ·  达标","+%d  ·  Target met")%preview.delta
            if gap>0 and model.data.swaps>0 and made.size()<=4:
                made.append(tr2("还能换 %d 次","Redraws left   %d")%model.data.swaps)
        if made.size()>5:
            var extra:=0
            for row in preview.additions:extra+=int(row[2])
            made=PackedStringArray([tr2("这手牌  +%d","This hand  +%d")%(int(preview.delta)-extra)])
            if extra>0:made.append(tr2("邮票  +%d","Stamps  +%d")%extra)
        hint.text="\n".join(made) if not made.is_empty() else (next_hand(picked,index) if picks.size()==1 else tr2("换个落点试试。","Try a different starting square."))
    else:
        potential.text=tr2("已达标","Target met") if on_table.total>=model.goal() else tr2("还差 %d 分","%d to go")%(model.goal()-int(on_table.total))
        hint.text=error if error else dial_text()
    if is_instance_valid(rack):
        var count:=selected.size()
        rack.text=(tr2("换 %d 张","Swap %d")%count if count else tr2("全换","Redraw"))+"  ×"+str(model.data.swaps)
        UI.fit_action(rack,25,16)
        play_button.disabled=count==0
        play_button.text=tr2("打出 %d 张","Play %d")%count if count>0 else tr2("出牌","Play")
        axis_button.text=tr2("竖着出  ↓","Down  ↓") if vertical else tr2("横着出  →","Across  →")
        UI.fit_action(axis_button,24,16)
        if count>0 and not preview.is_empty() and preview.delta>0:
            play_button.text+="   +%d"%preview.delta
        UI.fit_action(play_button,26,16)

    if dragging and pressed>=0:
        hand[pressed].modulate.a=.16 if not preview.is_empty() and picks.size()>1 else 1.0
    light_guide(preview.get("lines",[]))
    P.fit(hint,24)
    for i in 9:
        if model.data.board[i]==-1:Cards.skins(slots[i],true,not preview.is_empty() and i in preview.cells)
    sync_focus_ring()
    trace.queue_redraw()

func sync_focus_ring()->void:
    # ModalFocus always retains the first legal cell. Suppress its keyboard
    # outline while pointing without fighting for focus on every frame.
    if not is_instance_valid(page) or not detail.is_empty():return
    for b in slots:
        if b.focus_mode==Control.FOCUS_NONE:continue
        var current:=b.get_theme_stylebox("focus")
        if pointer_input:
            if current is StyleBoxEmpty:continue
            b.set_meta("key_ring",current)
            b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
        elif b.has_meta("key_ring"):
            b.add_theme_stylebox_override("focus",b.get_meta("key_ring"))
            b.remove_meta("key_ring")

func trace_lines()->void:
    # Stationary scoring marks stay at the ends of a completed row/column.
    # A valid preview replaces only the affected marks.
    for item:Array in on_table.log:
        var k:=int(item[1])
        if k>=0 and k<6 and item[2]>0 and not tagged.has(k) and not playing:
            draw_total(k,int(item[2]),false)
    for i:int in path:
        var row:Array=Rules.LINES[i]
        # Anchor the line to the cloth while the actual cards travel to it.
        var a:=BOARD_ORIGIN+Vector2(row[0]%3,row[0]/3)*PITCH+SLOT*.5
        var b:=BOARD_ORIGIN+Vector2(row[2]%3,row[2]/3)*PITCH+SLOT*.5
        var v:=Vector2(0,88) if i<3 else (Vector2(103,0) if i<6 else Vector2.ZERO)
        if i in [2,5]:v=-v
        var ink:=Color("ffd275cd")
        if i>=6:ink.a=.33
        trace.draw_line(a-v,b-v,ink,4,true)
        for point in [a-v,b-v]:trace.draw_circle(point,5,ink,true,-1,true)
        if i<6 and tagged.get(i,0)>0:draw_total(i,tagged[i],true)

func draw_total(index:int,gain:int,lit:bool)->void:
    var middle:=BOARD_ORIGIN+SLOT*.5
    var at:=Vector2(1224,middle.y+PITCH.y*index) if index<3 else Vector2(middle.x+(index-3)*PITCH.x,44)
    trace.draw_circle(at,23,Color("123839"),true,-1,true)
    trace.draw_circle(at,21,HONEY if lit else Color("bcd7bc"),true,-1,true)
    trace.draw_string(UI.ACTION_FONT,at+Vector2(-24,7),"+"+str(gain),HORIZONTAL_ALIGNMENT_CENTER,48,20,Color("263737"))

func flash(log:Array)->void:
    path.clear()
    tagged.clear()
    var popped:={}
    for item:Array in log:
        if item[2]<=0:continue
        var kind:String=item[0]
        var ids:=[kind]
        if kind=="run":ids.append_array(["straight","flush"])
        for key in ids:
            if medals.has(key) and not popped.has(key) and not quiet:
                var ticket:Control=medals[key]
                var pulse:=ticket.create_tween()
                pulse.tween_property(ticket,"scale",Vector2.ONE*1.15,.1)
                pulse.tween_property(ticket,"scale",Vector2.ONE,.18).set_trans(Tween.TRANS_SINE)
                popped[key]=true
        if item[1]<0:continue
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
    if old>=0:
        hand[old].modulate.a=1.0
        return_home(old)
    update_preview(first_cell() if selected.size()>1 or (choice>=0 and aim>=0) else -1,true)

func slot_at(point:Vector2)->int:
    for i in slots.size():
        if slots[i].get_rect().grow(5).has_point(point) and model.data.board[i]<0:return i
    return -1

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or not is_instance_valid(game.modal) or game.modal!=get_parent():return
    if pointer_input and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
        pointer_input=false
        sync_focus_ring()
    elif not pointer_input and event is InputEventMouse:
        pointer_input=true
        sync_focus_ring()
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
        if not detail.is_empty():toggle(detail)
        elif pressed>=0:release_hand()
        elif not selected.is_empty():
            choice=-1
            selected.clear()
            aim=-1
            repaint()
        else:return
        get_viewport().set_input_as_handled()
        return
    if detail=="recap" and event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
        seek_to(past_round,past_step+(1 if event.keycode==KEY_RIGHT else -1))
        get_viewport().set_input_as_handled()
        return
    if not detail.is_empty() or playing:return
    if model.data.phase in ["play","lock"] and pressed<0 and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Z and event.ctrl_pressed:
        commit(model.undo,"letter_slide")
        get_viewport().set_input_as_handled()
        return
    if model.data.phase!="play":return
    var cursor:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position if event is InputEventMouse else Vector2.ZERO
    if event is InputEventMouseMotion:
        if pressed==-1:
            if choice>=0:
                var at:=slot_at(cursor)
                update_preview(aim if at<0 and selected.size()>1 else at)
            return
        if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
            release_hand()
            return
        if dragging or cursor.distance_to(press_at)>6:
            var first_motion:=not dragging
            dragging=true
            var b:=hand[pressed]
            b.z_index=5
            b.position=cursor-grip
            # Keep the point under the finger, including at the bent outer cards.
            update_preview(slot_at(cursor),first_motion)
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton:
        if event.button_index==2 and event.pressed and (pressed>=0 or choice>=0):
            choice=-1
            selected.clear()
            aim=-1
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
                if which not in selected:selected=[which]
                choice=selected.front()
                place(slot,selected.find(which))
            elif moved:
                release_hand()
                game.sound.play("letter_slide",-7)
            else:
                pressed=-1
                focus_choice(which,false)
    elif event is InputEventKey and event.pressed and not event.echo and pressed<0:
        if event.keycode>=KEY_1 and event.keycode<KEY_1+hand.size():focus_choice(event.keycode-KEY_1)
        elif event.keycode==KEY_R:change_axis()
        elif event.keycode==KEY_ENTER and event.ctrl_pressed:send_hand()
        else:return
        get_viewport().set_input_as_handled()

func board()->void:
    var d:=model.data
    for i in 9:
        var at:=BOARD_ORIGIN+Vector2(i%3,i/3)*PITCH
        var live:bool=not playing and (d.phase=="edit" or (d.phase=="play" and d.board[i]<0))
        var b:=Cards.face(page,d.board[i],Rect2(at,SLOT),"Slot"+str(i),en,live,d.phase=="edit" and choice==i)
        slots.append(b)
        if live:
            b.pressed.connect(place.bind(i))
            b.focus_entered.connect(func():
                if not pointer_input:update_preview(i))
        if landing.has(i) and not quiet and not error:
            var t:=b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            var delay:=float(landing.keys().find(i))*.035
            b.z_index=1
            t.tween_property(b,"position",at,.16).from(landing[i]).set_delay(delay)
            t.tween_property(b,"scale",Vector2.ONE,.16).from(Vector2.ONE*1.13).set_delay(delay)
            t.chain().tween_callback(func():b.z_index=0)
    landing.clear()
    trace=Control.new()
    P.quiet(trace,page,Rect2(0,0,1600,900))
    trace.draw.connect(trace_lines)

func legend()->void:
    var d:=model.data
    var complete:int=d.round
    var strip:=P.paint(page,Rect2(54,50,350,798),Color("0a383a"),22,6)
    P.text(strip,tr2("方寸之间","Between the Squares"),Rect2(8,12,334,61),34,IVORY,true)
    for i in 5:
        var dot:=P.paint(strip,Rect2(33+58*i,79,52,7),HONEY if i<=complete else Color("36716a"))
        if i==int(d.round):dot.modulate.a=.77
    P.text(strip,tr2("第 %d 轮  /  5","Round %d  /  5")%(int(d.round)+1),Rect2(32,101,286,42),25,HONEY,true)
    score=P.text(strip,"%d / %d"%[on_table.total,model.goal()],Rect2(9,141,332,95),64,IVORY,true)
    score.name="Total"
    score.pivot_offset=score.size*.5
    potential=P.text(strip,tr2("达标","Target met") if on_table.total>=model.goal() else tr2("还差 %d 分","%d to go")%(model.goal()-int(on_table.total)),Rect2(7,234,336,43),26,HONEY,true)
    preview_total=P.text(strip,"",Rect2(25,277,300,43),28,IVORY,true)
    preview_total.name="PlannedScore"
    var ticket:=P.paper(strip,Rect2(17,322,316,279),-.017)
    lines=P.text(ticket,log_text(on_table.log.size()),Rect2(20,18,276,241),23,P.INK)
    lines.name="Lines"
    if d.phase=="won":
        lines.text=tr2("五轮合计　%d 分","Total   %d pts")%d.history.reduce(func(a,b):return a+b,0)
        lines.size.y=86
        lines.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        P.fit(lines,28)
        win_stamp(ticket)
    elif d.phase=="play":
        lines.hide()
        for i in 5:
            var key:String=["pair","flush","straight","triple","run"][i]
            var bonus:=0
            if key in d.rules:bonus={"pair":3,"flush":4,"straight":4,"triple":6}[key]
            if key=="run":bonus=4*int("straight" in d.rules)+4*int("flush" in d.rules)
            var y:=16+i*50
            if i>0:P.paint(ticket,Rect2(22,y-3,270,1),Color("92533845"),0)
            var ink:=P.VERMILION if bonus else P.INK
            var band:=P.paint(ticket,Rect2(11,y,294,45),Color("f4d48b"),6)
            band.name="Mark_"+key
            guide_rows[key]=band
            var count:int=on_table.log.filter(func(row):return row[0]==key).size()
            var legend_text:String=NAMES[key][int(en)]
            if count>1:legend_text+=" ×"+str(count)
            P.text(ticket,legend_text,Rect2(24,y,189,45),25,ink)
            P.text(ticket,"+"+str(Rules.POINTS[key]+bonus),Rect2(215,y,76,45),27,ink,true)
        light_guide([])
    hint=P.text(strip,error if error else dial_text(),Rect2(18,613,314,164),24,IVORY,true)
    hint.name="HintLine"
    if not d.rules.is_empty():
        var row:=Cards.button(page,"Equipped",Rect2(427,80,145,494),true)
        for state in ["normal","hover","pressed"]:row.add_theme_stylebox_override(state,StyleBoxEmpty.new())
        var names:=PackedStringArray()
        for i in d.rules.size():
            var key:String=d.rules[i]
            names.append(NAMES[key][int(en)])
            var stamp:=Cards.mount_stamp(row,key,Rect2(15,6+123*i,113,114))
            stamp.pivot_offset=stamp.size*.5
            stamp.rotation=-.07 if i%2==0 else .04
            medals[key]=stamp
        row.accessibility_name=", ".join(names)
        var effects:=PackedStringArray()
        for i in d.rules.size():
            effects.append(names[i]+"   "+str(EFFECTS[d.rules[i]][int(en)]))
        row.tooltip_text="\n".join(effects)
        row.pressed.connect(toggle.bind("rules"))
    elif lesson():
        # Demonstrate the first playable line on the playing surface, not a second board.
        for i in [3,4,5]:
            if d.board[i]!=-1:continue
            var sample:=Cards.face(page,[29,17,5][i-3],slots[i].get_rect(),"Example"+str(i),en)
            sample.modulate.a=.34
            slots[i].set_meta("guide",true)
            slots[i].queue_redraw()
    action("Rules",tr2("牌型","Hands"),Rect2(1349,87,150,56),toggle.bind("rules"))
    if not d.get("recaps",[]).is_empty():
        action("Replay",tr2("复盘","Replay"),Rect2(1349,153,150,54),review_game)
    for n in 4:
        var back:=Cards.backing(page,Rect2(1356+n*3,248-n*3,124,166))
        back.pivot_offset=back.size*.5
        back.rotation=.12-n*.028
    var deck:=Cards.button(page,"Deck",Rect2(1330,225,190,249),true)
    for style in ["normal","hover","pressed"]:deck.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    deck.accessibility_name=tr2("余牌 %d","Draw pile  %d")%d.draw.size()
    P.text(deck,deck.accessibility_name,Rect2(0,199,190,49),25,IVORY,true)
    deck.pressed.connect(toggle.bind("deck"))
    deck.tooltip_text=tr2("查看牌库  ·  局号 %d","View deck  ·  Seed %d")%d.seed

func light_guide(pending:Array)->void:
    for key:String in guide_rows:
        var next:bool=pending.any(func(row):return row[0]==key)
        var made:bool=on_table.log.any(func(row):return row[0]==key)
        var band:Panel=guide_rows[key]
        band.visible=made or next
        band.modulate=Color.WHITE if next else Color("9dd8b281")

func win_stamp(memo:Control)->void:
    var seal:=P.quiet(Control.new(),memo,Rect2(34,122,250,107))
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
        var b:=Cards.face(page,d.hand[i],Rect2(0,0,164,210),"Hand"+str(i),en,true,i in selected)
        hand.append(b)
        b.position=home(i)
        add_pick(b,i)
        b.rotation=(float(i)-(d.hand.size()-1)*.5)*.072
        b.mouse_entered.connect(return_home.bind(i))
        b.mouse_exited.connect(return_home.bind(i))
        b.focus_entered.connect(return_home.bind(i))
        b.focus_exited.connect(return_home.bind(i))
        b.pressed.connect(focus_choice.bind(i))
        if not quiet and not held_at.is_empty():
            var delta:Vector2=Vector2(93,-31)
            if held_at.has(d.hand[i]):delta=held_at[d.hand[i]]-b.position
            if delta.length_squared()>1:
                b.set_meta("lift",P.arrive(b,delta,.15))
    play_button=action("PlayHand","",Rect2(1283,622,232,80),send_hand,true)
    play_button.mouse_entered.connect(func():
        if choice>=0 and pressed<0:update_preview(first_cell(),true))
    play_button.focus_entered.connect(func():
        if choice>=0:update_preview(first_cell(),true))
    axis_button=action("Direction","",Rect2(1283,713,232,58),change_axis)
    axis_button.tooltip_text=tr2("横排或竖列  ·  R","Across or down  ·  R")
    rack=action("Refresh","",Rect2(1283,782,232,60),redraw_hand)
    rack.disabled=d.swaps<=0
    var undo:=action("UndoCard",tr2("撤销","Undo"),Rect2(1349,517,150,56),commit.bind(model.undo,"letter_slide"))
    undo.disabled=d.undo.is_empty() or d.used
    rack.tooltip_text=tr2("换掉选中的牌。没选牌就换整手。","Swap selected cards, or redraw the whole hand.")

    update_preview(first_cell() if selected.size()>1 else -1,true)

func redraw_hand()->void:
    var old:=selected.size()
    if commit(model.discard.bind(selected.duplicate()),"sheet_turn") and not quiet:
        for i in hand.size():
            if old==0 or i>=hand.size()-old:hand[i].set_meta("lift",P.arrive(hand[i],Vector2(124,-53),.16+i*.03))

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
        var example:=tr2("上轮用它不加分","No bonus on that board")
        if gain>0:example=tr2("上轮用它能多得 %d 分","Last round with this stamp  +%d")%gain
        elif gain<0:example=tr2("上轮用它会少得 %d 分","Last round with this stamp  −%d")%(-gain)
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
    if not d.get("recaps",[]).is_empty():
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
    var memo:=P.paper(page,Rect2(555,646,696,191),-.009)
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
        P.text(sheet,tr2("第 %d 张","Card %d of 9")%past_step,Rect2(943,163,262,60),31,P.TEAL,true)
        P.text(sheet,Cards.caption(rec.board[view.last],en),Rect2(931,232,286,70),25,P.INK,true)
        P.text(sheet,"+%d"%view.gain,Rect2(954,304,234,91),52,P.VERMILION,true)
        P.ink_button(sheet,"Earlier",tr2("上一张","Previous"),Rect2(976,415,205,62),seek_to.bind(past_round,past_step-1)).disabled=past_step==1
        P.ink_button(sheet,"Later",tr2("下一张","Next"),Rect2(976,497,205,62),seek_to.bind(past_round,past_step+1)).disabled=past_step==9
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
        P.text(sheet,tr2("按顺序选一到三张，点空位就能打出。R 切换横竖。每行、列只算最高牌型。A 最小，不接 K。","Pick up to 3 in order and tap an empty spot. R turns the hand. Each line scores once. Ace is low."),Rect2(65,134,516,119),25)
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
        P.text(sheet,tr2("已选邮票","Your stamps") if not d.rules.is_empty() else tr2("一张牌，两次得分","Scoring twice"),Rect2(687,34,525,89),36,P.TEAL)
        if d.rules.is_empty():
            for i in 5:
                var spot:Vector2=[Vector2(0,0),Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)][i]
                var box:=Rect2(Vector2(903,217)+spot*Vector2(98,87),Vector2(67,83))
                if i==0:P.paint(sheet,box.grow(5),P.GOLD,9)
                Cards.face(sheet,Rules.OPENING[i],box,"Shared"+str(i),en)
            P.text(sheet,tr2("横排 4、5、6 和竖列三个 5，共用一张 5 可以得 13 分。填满九格且达标后，选邮票，再改牌库。","A 5 can be part of both a straight and three of a kind. That’s 13 points. Fill all nine squares and meet the target to pick a stamp and change the deck."),Rect2(681,390,507,218),26)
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
    medals.clear()
    guide_rows.clear()
    slots.clear()
    batch_ghosts.clear()
    ghost=null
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
        sync_focus_ring()
    var close:=P.close_tab(page,Rect2(1511,12,74,70),game._dismiss_modal.bind(true))
    close.name="LeaveSquares"
    close.accessibility_name=tr2("收起牌局","Save and leave")

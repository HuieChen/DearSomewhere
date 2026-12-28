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
var game
var model:=Rules.new()
var page:Control
var en:=false
var choice:=-1
var detail:=""
var error:=""
var playing:=false

static func open(host)->void:
    var overlay:Control=host._overlay(true,.42,false)
    overlay.name="BetweenTheSquares"
    var desk:=new()
    desk.game=host
    UI.place(desk,overlay,Rect2(0,0,1600,900))

func _ready()->void:
    en=game.preferences.values.language=="en"
    var saved:Dictionary=game.campaign.journey.state.get("squares",{})
    if saved.is_empty():model.start(Rules.LESSON)
    else:model.restore(saved)
    repaint()

func tr2(zh:String,english:String)->String:return english if en else zh

func label(copy:String,box:Rect2,pt:=24,color:=INK)->Label:
    var ink:=UI.label(page,"",box,pt,color)
    ink.clip_text=true
    ink.size=box.size
    ink.text=copy
    ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    for size_pt in range(pt,16,-1):
        ink.add_theme_font_size_override("font_size",size_pt)
        if ink.get_visible_line_count()>=ink.get_line_count():break
    return ink

func action(id:String,copy:String,box:Rect2,cb:Callable,strong:=false)->Button:
    var b:=UI.paper_action(page,copy,box,cb,strong)
    b.name=id
    UI.fit_action(b,23,17)
    return b

func commit(change:Callable)->void:
    if playing:return
    var journey=game.campaign.journey
    var old:Dictionary=journey.state.get("squares",{})
    var previous:=model.data.duplicate(true)
    if change.call()==false:return
    journey.state.squares=model.data.duplicate(true)
    if journey.save():
        error=""
        choice=-1
        detail=""
        game.sound.play("paper",-5)
    else:
        journey.state.squares=old
        model.data=previous
        error=tr2("未能保存，请重试。","Couldn’t save. Try again.")
    repaint()

func restart(same:bool)->void:
    var number:int=model.data.seed if same else randi_range(1,999999)
    commit(func():
        model.start(number)
        return true)

func toggle(kind:String)->void:
    detail="" if detail==kind else kind
    repaint()

func pick(index:int)->void:
    choice=-1 if choice==index else index
    repaint()

func place(index:int)->void:
    if choice>=0:commit(model.place.bind(choice,index))

func emblem(canvas:Control,kind:int,center:Vector2,r:float,tint:Color)->void:
    var axis:=Vector2.UP if kind==0 else Vector2.DOWN
    if kind==3:
        canvas.draw_colored_polygon(PackedVector2Array([center+Vector2.UP*r,center+Vector2.RIGHT*r*.78,center+Vector2.DOWN*r,center+Vector2.LEFT*r*.78]),tint)
        return
    if kind in [0,2]:
        canvas.draw_colored_polygon(PackedVector2Array([center,center+Vector2(-.36,1)*r,center+Vector2(.36,1)*r]),tint)
    for signum:int in [-1,1]:
        canvas.draw_circle(center+Vector2.RIGHT*signum*r*.38-axis*r*.14,r*.49,tint,true,-1,true)
    if kind==2:canvas.draw_circle(center+Vector2.UP*r*.57,r*.5,tint,true,-1,true)
    else:canvas.draw_colored_polygon(PackedVector2Array([center+axis*r,center+Vector2(-.83,0)*r,center+Vector2(.83,0)*r]),tint)

func card(id:int,box:Rect2,tag:String,cb:Callable,selected:=false)->void:
    if selected:box.position.y-=12
    var b:=Button.new()
    b.name=tag
    var live:=cb.is_valid()
    b.focus_mode=FOCUS_ALL if live else FOCUS_NONE
    b.mouse_filter=MOUSE_FILTER_STOP if live else MOUSE_FILTER_IGNORE
    b.mouse_default_cursor_shape=CURSOR_POINTING_HAND if live else CURSOR_ARROW
    var tint:=Color("ffe8b4") if selected else (Color("ffefd0") if id>=0 else Color("553425ac"))
    for state in ["normal","hover","pressed","focus"]:
        var style:=StyleBoxFlat.new()
        style.bg_color=tint.lightened(.11) if state=="hover" else (Color.TRANSPARENT if state=="focus" else tint)
        style.set_corner_radius_all(13)
        style.set_border_width_all(3)
        style.border_color=Color("78b598") if state=="focus" or selected else Color("f0cb91")
        style.shadow_size=6 if state!="focus" else 0
        style.shadow_offset=Vector2(0,4)
        b.add_theme_stylebox_override(state,style)
    UI.place(b,page,box)
    if live:b.pressed.connect(cb)
    if id<0:
        b.accessibility_name=tr2("空位","Empty square")+" "+tag
        return
    var rank:int=Rules.rank_of(id)
    var suit:int=Rules.suit(id)
    var title:String={1:"A",11:"J",12:"Q",13:"K"}.get(rank,str(rank))
    var color:=RED if suit%2 else INK
    b.accessibility_name=(["Spades","Hearts","Clubs","Diamonds"] if en else ["黑桃","红桃","梅花","方块"])[suit]+" "+title
    b.draw.connect(func():
        b.draw_string(UI.ACTION_FONT,Vector2(0,52),title,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,44,color)
        emblem(b,suit,Vector2(box.size.x*.5,box.size.y*.69),25,color))

func finish_count()->void:
    if playing:
        playing=false
        repaint()

func settle_table()->void:
    if playing or model.data.phase!="lock":return
    # Persist the result before playback. Leaving the table never settles it twice.
    commit(model.settle)
    if model.data.phase=="lock":return
    playing=true
    var screen:=page
    var lines:Label=page.get_node("Lines")
    var points:Label=page.get_node("Total")
    var tally:=0
    var log:Array=Rules.score(model.data.board,model.data.rules).log
    var note:Label=page.get_node("HintLine")
    note.text=tr2("按行、列依次计分，再加额外奖励。","Count rows and columns first, then add bonuses.")
    for button in page.get_children():
        if button is Button and button.name!="LeaveSquares" and not str(button.name).begins_with("Slot"):
            button.disabled=true
    var shade:=ColorRect.new()
    shade.color=Color("352315fb")
    UI.place(shade,page,Rect2(468,597,670,277))
    action("SkipCount",tr2("查看结果","Show result"),Rect2(657,685,290,71),finish_count,true)
    for n in log.size():
        if not playing or page!=screen:return
        var row:Array=log[n]
        tally+=int(row[2])
        lines.lines_skipped=0
        lines.max_lines_visible=n+1
        points.text="%d / %d"%[tally,Rules.GOALS[model.data.round]]
        for i in 9:
            var tile:Button=screen.get_node("Slot"+str(i))
            tile.modulate=Color.WHITE if row[1]<0 or i in Rules.LINES[row[1]] else Color("aba095")
        if row[2]>0:game.sound.play("paper",-11)
        await get_tree().create_timer(.22).timeout
    if page==screen:finish_count()

func repaint()->void:
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    page=Control.new()
    UI.place(page,self,Rect2(0,0,1600,900))
    var d:=model.data
    var phase:String=d.phase
    var result:=Rules.score(d.board,d.rules)
    var goal:int=Rules.GOALS[d.round]
    var lang:=int(en)
    UI.paper_leaf(page,Rect2(44,86,414,694))
    UI.paper_leaf(page,Rect2(1140,86,423,694))
    label(tr2("方寸之间","Between the Squares"),Rect2(82,123,345,63),32,RED)
    label(tr2("第 %d 轮  /  5","Round %d  /  5")%(d.round+1),Rect2(83,198,313,45),26)
    label("%d / %d"%[result.total,goal],Rect2(81,249,324,68),49,RED).name="Total"
    var hints:=tr2("选一张牌，再选一个空位。每行每列只取最高牌型。中心牌能同时帮两条线。","Choose a card, then a square. Count the best hand in each row and column. The centre helps both ways.")
    if phase=="play" and d.seed==Rules.LESSON and d.round==0 and d.swaps==2:
        hints=tr2("教学牌序。点一张牌，再点空格。横排 4、5、6 是顺子，竖排三个 5 是三条。共用中间的 5 就有 13 分。","Practice deal. Pick a card, then a square. A row of 4, 5, 6 and a column of three 5s can share the centre 5 for 13 points.")
    if phase=="lost":hints=tr2("还差 %d 分。","Short by %d points.")%(goal-result.total)
    elif phase=="won":hints=tr2("五轮都过了！","All five rounds cleared!")
    elif phase=="edit":hints=tr2("点桌上一张牌，再选复制或移除。下轮生效。","Pick a card on the table. Copy or remove it for future rounds.")
    elif phase=="upgrade":hints=tr2("选一条新规则，后面每轮都生效。","Choose a rule for all remaining rounds.")
    label(error if error else hints,Rect2(84,327,335,168),23).name="HintLine"
    label(tr2("对子 2　同花 4　顺子 5\n三条 8　同花顺 12\nA 算 1，K 算 13。","Pair 2   Flush 4   Straight 5\nThree alike 8   Straight flush 12\nA is 1. K is 13."),Rect2(83,504,334,123),22)
    label(tr2("余牌 %d　局号 %d","Draw %d    Seed %d")%[d.draw.size(),d.seed],Rect2(84,629,329,48),20)
    action("Deck",tr2("查看牌库","View deck"),Rect2(89,683,303,58),toggle.bind("deck"))
    label(tr2("本轮计分","This round"),Rect2(1176,122,263,51),31,RED)
    var rows:=[]
    for part:Array in result.log:
        var i:int=part[1]
        var prefix:=""
        if i>=0:prefix=([tr2("行","Row "),tr2("列","Col "),tr2("斜","Diag ")][i/3]+str(i%3+1))+"   "
        rows.append(prefix+NAMES[part[0]][lang]+"   +"+str(part[2]))
    label("\n".join(rows) if rows else tr2("凑齐一条线就能看到分数。","Complete a line to see its score."),Rect2(1178,177,338,377),23).name="Lines"
    var active:=[]
    for rule in d.rules:active.append(NAMES[rule][lang])
    label("  ·  ".join(active),Rect2(1179,562,345,104),22,RED)
    if not active.is_empty():action("Rules",tr2("强化说明","Rule details"),Rect2(1180,682,327,59),toggle.bind("rules"))
    for i in 9:
        var cb:=Callable()
        if phase=="edit":cb=pick.bind(i)
        elif phase=="play" and d.board[i]<0 and choice>=0:cb=place.bind(i)
        card(d.board[i],Rect2(568+(i%3)*160,60+(i/3)*183,140,165),"Slot"+str(i),cb,phase=="edit" and choice==i)
    if phase in ["play","lock"]:
        if phase=="play":
            for i in d.hand.size():card(d.hand[i],Rect2(800-d.hand.size()*68+i*136,689,121,152),"Hand"+str(i),pick.bind(i),choice==i)
            action("Refresh",tr2("换牌 × %d","Redraw × %d")%d.swaps,Rect2(557,603,230,57),commit.bind(model.refresh)).disabled=d.swaps<=0
        else:action("Settle",tr2("结算","Score round"),Rect2(549,603,235,65),settle_table,true)
        action("UndoCard",tr2("撤销一次","Undo once"),Rect2(811,603,228,57),commit.bind(model.undo)).disabled=d.undo.is_empty()
    elif phase=="upgrade":
        for i in 3:
            var key:String=d.offers[i]
            action("Offer"+str(i),NAMES[key][lang],Rect2(473+i*221,608,211,56),commit.bind(model.upgrade.bind(key)),true)
            UI.paper_leaf(page,Rect2(473+i*221,671,211,181))
            label(EFFECTS[key][lang],Rect2(487+i*221,680,183,158),20)
    elif phase=="edit":
        for i in 3:
            var key:String=["clone","remove","skip"][i]
            action(key,[tr2("复制","Copy"),tr2("移除","Remove"),tr2("跳过","Skip")][i],Rect2(475+i*220,656,204,76),commit.bind(model.edit.bind(key,choice))).disabled=i<2 and choice<0
    else:
        action("Retry",tr2("同一局重试","Retry seed"),Rect2(498,646,277,69),restart.bind(true))
        action("NewDeal",tr2("重新洗牌","New shuffle"),Rect2(793,646,281,69),restart.bind(false),true)
    if detail!="":
        var cover:=ColorRect.new()
        cover.color=Color("241a158c")
        UI.place(cover,page,Rect2(0,0,1600,900))
        UI.paper_leaf(page,Rect2(231,112,1138,676))
        var lines:=[]
        if detail=="deck":
            for s in 4:
                var ranks:=[]
                for id:int in d.deck:
                    if Rules.suit(id)==s:ranks.append(Rules.rank_of(id))
                ranks.sort()
                var names:=[]
                for n in ranks:names.append({1:"A",11:"J",12:"Q",13:"K"}.get(n,str(n)))
                lines.append((["Spades","Hearts","Clubs","Diamonds"] if en else ["黑桃","红桃","梅花","方块"])[s]+"    "+"  ".join(names))
        else:
            for key in d.rules:lines.append(NAMES[key][lang]+"   "+EFFECTS[key][lang])
        label("\n\n".join(lines),Rect2(306,167,965,456),27)
        action("BackToBoard",tr2("收好","Back"),Rect2(659,656,280,64),toggle.bind(detail)).grab_focus()
    var close:=UI.paper_close(page,Rect2(1449,111,69,69),game._dismiss_modal.bind(true))
    close.name="LeaveSquares"

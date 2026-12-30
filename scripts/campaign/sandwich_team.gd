extends Control
## Optional Day 2 visit. The sheet and all three signatures share the chapter save.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Hand=preload("res://scripts/rebuild/character_handwriting.gd")
const P=preload("res://scripts/ui/town_stationery.gd")
const Puzzle=preload("res://data/campaign/killer_sudoku.json")
const ORIGIN:=Vector2(157,137)
const CELL:=104
const INK:=Color("4e4036")
const PENCIL:=Color("286981")
const RED:=Color("994134")
var host
var page:Control
var board:Control
var sheet:Dictionary
var fixed:Dictionary={}
var cages:Array=[]
var selected:=0
var pencil:=false
var confirm_reset:=false
var hints:=0
var note:Label
var status:=""
var en:=false
var replay:=false
var committed:Dictionary
var focus_cells:Array=[]

var edition:=0
var reviewing:=false
var quiet:=false
var read_only:=false
var echo:Label

static func view_invitation(game,back:Callable)->void:
    if not game.campaign.journey.state.get("team_invited",false):return
    var overlay:Control=game._overlay(true,.32,false)
    overlay.name="InvitationInBag"
    overlay.set_meta("on_dismiss",back)
    var visit:=new()
    visit.name="SandwichTeam"
    visit.host=game
    visit.read_only=true
    visit.reviewing=true
    UI.place(visit,overlay,Rect2(0,0,1600,900))
    game.sound.play("paper",-7)


static func eligible(game)->bool:
    if not game.campaign.active():return false
    var state:Dictionary=game.campaign.journey.state
    return int(state.day)==2 and state.events.food_application.done

static func show_visit(game)->void:
    if game.busy:return
    var posted:bool=game.campaign.journey.state.get("sandwich_team",{}).get("stage","")=="posted"
    if not game.campaign.at("chess_stall" if posted else "community_center"):return
    var overlay:Control=game._overlay(true,.36,false)
    overlay.name="TeamChallenge"
    var visit:=new()
    visit.name="SandwichTeam"
    visit.host=game
    UI.place(visit,overlay,Rect2(0,0,1600,900))
    game.sound.play("flip",-4)

func resend()->void:
    if reviewing:
        reviewing=false
        rebuild()
    elif sheet.stage in ["club","won"]:
        set_edition(1+(edition%7))
        sheet=fresh("play")
        pencil=false
        selected=0
        stage("play")
    else:
        stage("play")

func invitation()->void:
    var back:=P.paper(page,Rect2(334,101,936,689),-.073,Color("f2c3a0"))
    back.name="FoldedChallenge"
    var paper:=P.paper(page,Rect2(321,80,958,721),.013)
    paper.name="InvitationLetter"
    if not quiet:P.arrive(paper,Vector2(0,79))
    var rule:=Color("588480")
    var ribbon:=P.quiet(Control.new(),paper,Rect2(0,0,958,30))
    ribbon.draw.connect(func():
        for k in 31:
            var x:=21+k*30
            var mark:=PackedVector2Array([Vector2(x+5,12),Vector2(x+21,12),Vector2(x+16,23),Vector2(x,23)])
            ribbon.draw_colored_polygon(mark,P.VERMILION if k%2 else P.TEAL))
    P.text(paper,"S O L M E R E     •     0 2",Rect2(71,60,600,43),23,P.TEAL)
    P.text(paper,words("组队邀请函","A Team Invitation"),Rect2(67,106,690,96),62,P.INK)
    P.picture(paper,P.emblem(1),Rect2(717,49,176,161))
    P.paint(paper,Rect2(70,217,812,3),rule,0)
    P.text(paper,words("致  Anne","For Anne"),Rect2(74,242,616,69),41,P.INK,false,Hand.font_for("Anne",en))
    P.text(paper,words("Solmere 三人杀手数独赛","Solmere Killer Sudoku • Teams of Three"),Rect2(76,328,823,53),33,P.VERMILION)
    P.text(paper,words("参赛队伍须有三位成员，其中一位为新居民。\n三人共同作答，签名后寄回题页。","Each team needs three members, including one newcomer. Solve the enclosed puzzle together. Sign and return one sheet."),Rect2(76,386,812,105),27)
    P.text(paper,words("优胜奖　餐车三明治兑换券十张","Prize   Ten sandwich vouchers from the food truck"),Rect2(76,496,809,49),24,P.TEAL)
    for x in 3:
        P.paint(paper,Rect2(76+x*281,634,232,2),rule,0)
        var inscription:String=[words("咸蛋黄","Salted Egg Yolk"),words("小浣熊","Siri"),"Anne" if sheet.stage!="invite" else ""][x]
        P.text(paper,inscription,Rect2(76+x*281,555,232,77),34,Color("334e70"),true,Hand.font_for(["Anne","Siri","Anne"][x],en))
    if sheet.stage=="invite" and not reviewing:
        P.text(paper,words("新居民","Newcomer"),Rect2(657,642,198,44),21,Color("937b61"),true)
    if read_only:
        P.ink_button(page,"PutInvitationBack",words("放回邮袋","Back to my bag"),Rect2(644,793,314,75),host._dismiss_modal.bind(true),true)
        return
    var next:=words("回到题页","Back to our sheet") if reviewing else words("一起参赛","Join the team")
    if sheet.stage in ["club","won"]:next=words("再做一次","Play again")
    P.ink_button(page,"TeamAccept",next,Rect2(996,791,275,74),resend,true)
    if not reviewing:
        action("TeamLater",words("待会儿再来","Maybe later"),Rect2(336,791,231,70),host._dismiss_modal.bind(true))

func visit()->void:
    if sheet.stage in ["club","won"] and not reviewing:
        var cover:=P.paper(page,Rect2(430,125,740,602),-.017)
        P.picture(cover,P.emblem(3),Rect2(267,47,208,202))
        P.text(cover,words("棋摊练习册","The chess stall puzzle book"),Rect2(43,261,652,84),41,P.INK,true)
        P.text(cover,words("上张填完了。下一张换个排法。","All filled in. A different arrangement next.") if sheet.stage=="won" else words("同样的规则，换个排法。","Same rules, different arrangement."),Rect2(57,357,626,86),29,P.TEAL,true)
        P.ink_button(cover,"TeamAccept",words("翻到下一张","Turn the page"),Rect2(174,474,388,74),resend,true)
        return
    if reviewing or sheet.stage=="invite":
        invitation()
        return
    var is_signing:bool=sheet.stage in ["sign","fold"]
    var paper:=P.paper(page,Rect2(390,88,820,650),-.016)
    if not quiet:P.arrive(paper)
    P.picture(paper,P.emblem(0),Rect2(335,30,150,150))
    P.text(paper,words("三人组队赛　·　回函","Team Challenge  •  Entry"),Rect2(53,192,714,76),38,P.TEAL,true)
    if is_signing:
        # The last signature is written on the sheet, not on an extra form.
        P.text(paper,words("三十六格都填好了。","All thirty-six squares filled."),Rect2(80,279,660,57),28,P.INK,true)
        for i in 3:
            var y:=359+i*79
            P.paint(paper,Rect2(166,y+61,489,2),Color("927855"),0)
            var inscription:String=[words("咸蛋黄","Salted Egg Yolk"),words("小浣熊","Siri"),"Anne"][i]
            if i<2 or sheet.stage=="fold":
                var pen:=P.text(paper,inscription,Rect2(166,y,489,64),39,P.INK,true,Hand.font_for(["Anne","Siri","Anne"][i],en))
                if i==2:
                    pen.visible_ratio=0
                    pen.create_tween().tween_property(pen,"visible_ratio",1.0,.35)
            else:P.ink_button(paper,"TeamAccept",words("Anne 签名","Sign as Anne"),Rect2(209,y,401,59),stage.bind("fold"),true)
    elif sheet.stage=="posted":
        P.text(paper,words("回函已寄出","Entry posted"),Rect2(58,288,704,60),35,P.VERMILION,true)
        P.text(paper,words("小浣熊把十张券画成了三摞，每摞三张。\n余下那一张，画了个切成三份的三明治。","Siri sketched three piles of three vouchers. On the tenth, a sandwich cut three ways."),Rect2(94,366,632,126),29,P.INK,true)
        P.text(paper,words("咸蛋黄去树下棋摊等你了。","Yolk will be at the chess stall."),Rect2(86,513,648,83),24,P.TEAL,true)
    else:
        var reply:=Mail.place(page,"ordinary_closed" if sheet.stage=="send" else "thanks_open",Rect2(537,348,526,343))
        if sheet.stage=="seal":
            var folded:=P.paper(page,Rect2(646,375,308,159),-.04)
            P.paint(folded,Rect2(9,85,288,2),Color("af9571"),0)
            P.text(folded,"Anne",Rect2(23,22,271,62),30,PENCIL,true,Hand.font_for("Anne",en))
            if not quiet:P.arrive(folded,Vector2(-118,-48))
        elif not quiet:P.arrive(reply,Vector2(0,-35))
    match sheet.stage:
        "fold":P.ink_button(page,"TeamAccept",words("折好题页","Fold the sheet"),Rect2(631,756,338,75),stage.bind("seal"),true)
        "seal":P.ink_button(page,"TeamAccept",words("装入信封并封口","Insert and seal"),Rect2(631,756,338,75),stage.bind("send"),true)
        "send":P.ink_button(page,"TeamAccept",words("寄出回函","Post entry"),Rect2(631,756,338,75),stage.bind("posted"),true)
        "posted":P.ink_button(page,"TeamDone",words("收好","Put away"),Rect2(631,756,338,75),host._dismiss_modal.bind(true),true)
    note=_label(status,Rect2(365,838,870,52),22,P.IVORY)

func reread()->void:
    reviewing=true
    host.sound.play("flip",-4)
    rebuild()

func pencil_key(digit:int)->void:
    var b:=Button.new()
    b.name="Digit"+str(digit)
    b.accessibility_name=str(digit)
    b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    b.pivot_offset=Vector2(38,58)
    for kind in ["normal","focus","pressed","hover"]:b.add_theme_stylebox_override(kind,StyleBoxEmpty.new())
    UI.place(b,page,Rect2(933+(digit-1)*87,417,78,122))
    var paint:Color=[Color("b74e40"),Color("337770"),Color("385f80"),Color("995972"),Color("a36636"),Color("586a3b")][digit-1]
    b.draw.connect(func():
        var hot:=b.is_hovered() or b.has_focus()
        var c:=paint.lightened(.12) if hot else paint
        var y:float=3 if b.button_pressed else (-6 if hot else 0)
        b.draw_set_transform(Vector2(0,y))
        var tip:=PackedVector2Array([Vector2(10,35),Vector2(39,1),Vector2(68,35)])
        b.draw_rect(Rect2(10,35,58,79),c.darkened(.22))
        b.draw_rect(Rect2(17,35,40,79),c)
        b.draw_rect(Rect2(10,35,7,79),c.lightened(.21))
        b.draw_colored_polygon(tip,Color("deb886"))
        b.draw_colored_polygon(PackedVector2Array([Vector2(28,14),Vector2(39,1),Vector2(50,14)]),P.INK)
        b.draw_rect(Rect2(10,100,58,5),Color("efc889"))
        b.draw_string(UI.ACTION_FONT,Vector2(0,86),str(digit),HORIZONTAL_ALIGNMENT_CENTER,78,39,P.IVORY))
    b.mouse_entered.connect(b.queue_redraw)
    b.mouse_exited.connect(b.queue_redraw)
    b.focus_entered.connect(b.queue_redraw)
    b.focus_exited.connect(b.queue_redraw)
    b.pressed.connect(write.bind(digit))
    b.button_down.connect(b.queue_redraw)
    b.button_up.connect(b.queue_redraw)

func play()->void:
    var paper:=P.paper(page,Rect2(106,37,727,823))
    P.paint(paper,Rect2(28,20,665,5),P.TEAL,1)
    P.text(paper,words("三人组队赛   /   6×6 杀手数独","Team Challenge   /   6×6 Killer Sudoku") if not replay else words("棋摊练习册   /   第 %d 张","Puzzle book   /   Sheet %d")%edition,Rect2(52,30,623,67),33,P.INK)
    P.text(paper,words("咸蛋黄　　 小浣熊　　 Anne","Salted Egg Yolk      Siri      Anne"),Rect2(56,740,605,71),29,PENCIL,true,Hand.font_for("Anne",en))
    P.picture(paper,P.emblem(1),Rect2(597,733,84,77))
    var rules:=P.paper(page,Rect2(900,84,598,301),.022,Color("fff9eb"))
    P.text(rules,words("题页背面  /  规则","On the back   /   Rules"),Rect2(38,22,514,53),29,P.VERMILION)
    P.text(rules,words("每行、每列、每个 2×3 粗框内，1 到 6 各用一次。虚线框里的数不能重复，加起来等于角标。","Use 1–6 once in each row, column and bold 2×3 box. Digits in a dashed cage must differ and add up to its small total."),Rect2(39,78,521,118),24)
    P.paint(rules,Rect2(43,212,99,56),Color("e2cfad"),3)
    P.text(rules,"1   3",Rect2(40,213,105,53),26,PENCIL,true)
    P.text(rules,words("两格和为 4，只能是 1 和 3。","Two cells totalling 4 must be 1 and 3."),Rect2(167,201,395,77),22,P.TEAL)
    action("TeamInvitation",words("翻看邀请函","Invitation"),Rect2(912,14,218,57),reread)
    echo=P.text(page,"",Rect2(1149,8,286,60),23,P.IVORY,true)
    P.paint(page,Rect2(896,400,604,168),Color("4b2620"),17,9)
    P.paint(page,Rect2(906,411,583,146),Color("6b3926"),12)
    for digit in range(1,7):pencil_key(digit)
    P.paint(page,Rect2(898,530,598,28),Color("b97d4f"),5)
    P.paint(page,Rect2(897,530,598,5),Color("e4b581"),2)
    var pad:=P.paper(page,Rect2(900,575,598,205),-.008)
    P.paint(pad,Rect2(16,71,566,2),Color("bba681"),1)
    P.ink_button(page,"Pencil",words("候选笔记","Pencil"),Rect2(908,582,157,59),toggle_pencil)
    P.ink_button(page,"Erase",words("擦除","Erase"),Rect2(1070,582,124,59),write.bind(0))
    P.ink_button(page,"StepBack",words("撤销","Undo"),Rect2(1196,582,108,59),undo)
    P.ink_button(page,"ResetGrid",words("重置","Reset"),Rect2(1306,582,186,59),reset)
    note=_label("",Rect2(938,649,523,117),24,P.TEAL)
    action("Hint",words("问咸蛋黄","Ask Yolk"),Rect2(903,796,209,65),hint)
    P.ink_button(page,"CheckGrid",words("检查并交卷","Check and submit"),Rect2(1134,796,365,65),check,true)
    board=Control.new()
    board.name="ChallengeGrid"
    UI.place(board,page,Rect2(ORIGIN,Vector2.ONE*CELL*6))
    board.draw.connect(draw_board)
    for i in 36:
        var b:=Button.new()
        b.name="Square"+str(i)
        b.flat=true
        b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        for style in ["normal","hover","pressed","focus"]:b.add_theme_stylebox_override(style,StyleBoxEmpty.new())
        UI.place(b,board,Rect2(pos(i),Vector2.ONE*CELL))
        b.focus_entered.connect(select.bind(i))
        b.pressed.connect(select.bind(i))
        focus_cells.append(b)
    sync()

func words(zh:String,english:String)->String:
    return english if en else zh

func _ready()->void:
    quiet=host.preferences.values.get("reduced_motion",false)
    en=host.preferences.values.language=="en"
    set_edition(0)
    sheet=host.campaign.journey.state.get("sandwich_team",{}).duplicate(true)
    if sheet.is_empty():sheet=fresh("invite")
    replay=sheet.stage=="posted"
    if replay and not read_only:sheet=sheet.get("practice",fresh("club")).duplicate(true)
    if replay:set_edition(int(sheet.get("edition",0)))
    selected=clampi(int(sheet.get("selected",0)),0,35)
    committed=sheet.duplicate(true)
    pencil=sheet.get("pencil",false)
    rebuild()

# Reflecting a 2 by 3 box grid preserves every row, column and region.
# Complementing digits also preserves uniqueness when sums are transformed.
func mirror(i:int)->int:
    var x:=i%6
    var y:=i/6
    return (5-y if edition&2 else y)*6+(5-x if edition&1 else x)

func reflected(n:int)->int:
    return 7-n if edition&4 else n

func solution(i:int)->int:
    var k:=mirror(i)
    return reflected(int(Puzzle.data.solution[k/6][k%6]))

func set_edition(n:int)->void:
    edition=clampi(n,0,7)
    fixed.clear()
    cages.clear()
    for given:Array in Puzzle.data.givens:fixed[mirror(index_of(given))]=reflected(int(given[2]))
    for cage:Dictionary in Puzzle.data.cages:
        var cells:Array=[]
        for rc:Array in cage.cells:cells.append(mirror(index_of(rc)))
        cells.sort()
        var total:=int(cage.sum)
        if edition&4:total=7*cells.size()-total
        cages.append({"cells":cells,"sum":total})

static func index_of(rc:Array)->int:
    return (int(rc[0])-1)*6+int(rc[1])-1

func fresh(stage:String)->Dictionary:
    var values:=range(36)
    values.fill(0)
    var marks:=values.duplicate()
    for i:int in fixed:values[i]=fixed[i]
    return {"stage":stage,"edition":edition,"values":values,"marks":marks,"undo":[],"selected":0}

func store()->bool:
    var journey=host.campaign.journey
    var before:Dictionary=journey.state.get("sandwich_team",{})
    var next:=sheet.duplicate(true)
    if replay:
        next=before.duplicate(true)
        next.practice=sheet.duplicate(true)
    journey.state.sandwich_team=next
    if journey.save():
        committed=sheet.duplicate(true)
        return true
    journey.state.sandwich_team=before
    sheet=committed.duplicate(true)
    set_edition(int(sheet.get("edition",0)))
    status=words("没能保存，请重试。","Couldn’t save. Please retry.")
    if is_instance_valid(note):note.text=status
    return false

func _label(copy:String,box:Rect2,pt:int,ink:=INK)->Label:
    var label:=UI.label(page,"",box,pt,ink)
    label.clip_text=true
    label.size=box.size
    label.text=copy
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    for candidate in range(pt,17,-1):
        label.add_theme_font_size_override("font_size",candidate)
        if label.get_line_count()<=label.get_visible_line_count():break
    return label

func action(id:String,copy:String,box:Rect2,callback:Callable,primary:=false)->Button:
    var button:=UI.paper_action(page,copy,box,callback,primary)
    button.name=id
    UI.fit_action(button,24,18)
    return button

func stage(next:String, feedback := "flip")->void:
    if sheet.stage=="posted":return
    sheet.stage=next
    if store():
        status=""
        host.sound.play(feedback)
        rebuild()
        if next=="posted":host.campaign.refresh_street_residents.call_deferred()

func rebuild()->void:
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    page=Control.new()
    UI.place(page,self,Rect2(0,0,1600,900))
    focus_cells.clear()
    P.tabletop(page)
    if sheet.stage=="play" and not reviewing:play()
    else:visit()
    var close:=P.close_tab(page,Rect2(1495,20,70,70),host._dismiss_modal.bind(true))
    close.name="LeaveTeam"
    close.accessibility_name=words("收好题页","Put the sheet away")

static func gomoku(game,casual:=false)->void:
    if not game.campaign.at("chess_stall"):return
    var journey=game.campaign.journey
    var root:Control=game._overlay(true,.39,false)
    root.name="ChessTable"
    var table:=preload("res://scripts/chess_corner/table.gd").new()
    table.english=game.preferences.values.language=="en"
    table.opponent=game._tr("咸蛋黄","Yolk")
    table.skill=0 if casual else 2
    table.mode="gomoku"
    var id:="yolk/casual" if casual else "yolk/gomoku"
    table.saved=journey.state.get("chess_corner",{}).get(id,{})
    table.persist=save_match.bind(journey,id)
    table.cue.connect(game.sound.play)
    table.leave.connect(game._dismiss_modal.bind(true))
    UI.place(table,root,Rect2(0,0,1600,900))

static func save_match(next:Dictionary,journey,id:String)->bool:
    var old:Dictionary=journey.state.get("chess_corner",{})
    var updated:=old.duplicate()
    updated[id]=next
    journey.state.chess_corner=updated
    if journey.save():return true
    journey.state.chess_corner=old
    return false

func pos(i:int)->Vector2:
    return Vector2(i%6,floori(i/6.0))*CELL

func cage_for(i:int)->Dictionary:
    for c in cages:
        if i in c.cells:return c
    return {}

func draw_board()->void:
    var face:=UI.ACTION_FONT
    for i in 36:
        var p:=pos(i)
        if i in cage_for(selected).cells:board.draw_rect(Rect2(p,Vector2.ONE*CELL),Color("f0d9ae"))
        if i==selected:board.draw_rect(Rect2(p,Vector2.ONE*CELL),Color("a7d3c6"))
        var digit:=int(sheet.values[i])
        if digit:
            board.draw_string(face,p+Vector2(0,78),str(digit),HORIZONTAL_ALIGNMENT_CENTER,CELL,48,INK if fixed.has(i) else PENCIL)
        else:
            for n in 6:
                if int(sheet.marks[i])&(1<<n):
                    board.draw_string(face,p+Vector2(15+(n%3)*25,54+floori(n/3.0)*26),str(n+1),HORIZONTAL_ALIGNMENT_CENTER,24,21,PENCIL)
    for i in 7:
        var offset:=i*CELL
        board.draw_line(Vector2(offset,0),Vector2(offset,624),INK,4 if i%3==0 else 1)
        board.draw_line(Vector2(0,offset),Vector2(624,offset),INK,4 if i%2==0 else 1)
    for c in cages:
        for i:int in c.cells:
            var p:=pos(i)
            var left:bool=i%6==0 or i-1 not in c.cells
            var right:bool=i%6==5 or i+1 not in c.cells
            var top:bool=i-6 not in c.cells
            var bottom:bool=i+6 not in c.cells
            var box:=Rect2(p,Vector2.ONE*CELL).grow_individual(-7 if left else 0,-7 if top else 0,-7 if right else 0,-7 if bottom else 0)
            for edge in [[top,box.position,Vector2(box.end.x,box.position.y)],[bottom,Vector2(box.position.x,box.end.y),box.end],[left,box.position,Vector2(box.position.x,box.end.y)],[right,Vector2(box.end.x,box.position.y),box.end]]:
                if edge[0]:board.draw_dashed_line(edge[1],edge[2],RED,2,6)
        board.draw_string(face,pos(c.cells[0])+Vector2(13,29),str(int(c.sum)),HORIZONTAL_ALIGNMENT_LEFT,-1,19,RED)

func sync()->void:
    board.queue_redraw()
    var group:=cage_for(selected)
    var subtotal:=0
    var blanks:=0
    for slot in group.cells:
        if int(sheet.values[slot])==0:blanks+=1
        subtotal+=int(sheet.values[slot])
    var count:=0
    for n in sheet.values:
        if int(n):count+=1
    echo.text=words("已填  %d / 36","Filled  %d / 36")%count
    note.text=status if status else words("虚线内  %d / %d　　还空 %d 格","Cage   %d / %d     ·     %d left")%[subtotal,group.sum,blanks]
    note.add_theme_color_override("font_color",P.TEAL)
    P.fit(note,24)
    page.get_node("Pencil").text=words("候选 ✓","Pencil ✓") if pencil else words("候选笔记","Pencil")
    page.get_node("ResetGrid").text=words("确认重置？","Confirm reset?") if confirm_reset else words("重置","Reset")
    page.get_node("StepBack").disabled=sheet.undo.is_empty()
    for i in 36:
        var caption:=words("第 %d 行，第 %d 列，和 %d","Row %d, column %d, sum %d")%[i/6+1,i%6+1,cage_for(i).sum]
        if int(sheet.values[i]):caption+=" · "+str(int(sheet.values[i]))
        focus_cells[i].accessibility_name=caption

func select(i:int)->void:
    selected=i
    sheet.selected=i
    hints=0
    status=""
    confirm_reset=false
    sync()

func toggle_pencil()->void:
    pencil=not pencil
    sheet.pencil=pencil
    select(selected)
    if store():host.sound.play("paper",-9)
    else:pencil=sheet.get("pencil",false)
    sync()

func push()->void:
    sheet.undo.append([sheet.values.duplicate(),sheet.marks.duplicate(),selected])
    if sheet.undo.size()>48:sheet.undo.pop_front()

func changed()->void:
    select(selected)
    if store():
        host.sound.play("ui_select" if pencil else "paper",-8.0)
        if not quiet and is_instance_valid(board):
            var puff:=P.paint(board,Rect2(pos(selected)+Vector2(8,8),Vector2.ONE*(CELL-16)),Color("ffe8a964"),5)
            var fade:=puff.create_tween()
            fade.tween_property(puff,"modulate:a",0.0,.24)
            fade.tween_callback(puff.queue_free)
    sync()

func write(digit:int)->void:
    if fixed.has(selected):
        status=words("印好的数字不能改。","Printed digits stay in place.")
        sync()
        return
    if pencil and digit and int(sheet.values[selected]):
        status=words("先擦去答案，再做笔记。","Erase the answer before pencilling notes.")
        sync()
        return
    push()
    if pencil and digit:
        sheet.marks[selected]=int(sheet.marks[selected])^(1<<(digit-1))
    else:
        sheet.values[selected]=digit
        sheet.marks[selected]=0
    changed()

func undo()->void:
    if sheet.undo.is_empty():return
    var snap:Array=sheet.undo.pop_back()
    sheet.values=snap[0]
    sheet.marks=snap[1]
    selected=int(snap[2])
    changed()

func reset()->void:
    if not confirm_reset:
        confirm_reset=true
        status=words("再按一次清空手写数字和笔记。","Press again to clear answers and notes.")
        sync()
        return
    push()
    var clean:=fresh("play")
    sheet.values=clean.values
    sheet.marks=clean.marks
    changed()

func reason(values:Array)->String:
    var missing:=0
    for i in 36:
        if int(values[i])==0:missing+=1
        elif int(values[i])<1 or int(values[i])>6 or (fixed.has(i) and int(values[i])!=fixed[i]):return "digit"
    for kind in 3:
        for k in 6:
            var used:={}
            for j in 6:
                var i:int=[k*6+j,j*6+k,(k/2)*12+(k%2)*3+(j/3)*6+j%3][kind]
                var n:=int(values[i])
                if n==0:continue
                if used.has(n):return ["row","column","box"][kind]
                used[n]=true
    for c in cages:
        var used:={}
        var total:=0
        var full:=true
        for i in c.cells:
            var n:=int(values[i])
            if n==0:
                full=false
                continue
            if used.has(n):return "repeat"
            used[n]=true
            total+=n
        if total>int(c.sum) or (full and total!=int(c.sum)):return "sum"
    return "missing" if missing else ""

func check()->void:
    confirm_reset=false
    var problem:=reason(sheet.values)
    if problem.is_empty():
        stage("won" if replay else "sign", "commit")
        return
    status={
        "digit":words("只填 1 到 6。","Use digits 1 through 6."),
        "row":words("有一行出现了重复数字。","A row has a repeated digit."),
        "column":words("有一列出现了重复数字。","A column has a repeated digit."),
        "box":words("一个粗框里有重复数字。","A bold box has a repeated digit."),
        "repeat":words("同一个虚线框里，数字不能重复。","A dashed cage has a repeated digit."),
        "sum":words("有一处的和跟角标对不上。","A cage doesn’t match its total."),
        "missing":words("还有空格。候选笔记不算答案。","Some cells are blank. Pencil notes don’t count.")
    }[problem]
    sync()

func combinations(c:Dictionary)->PackedStringArray:
    var possible:=PackedStringArray()
    for mask in range(1,64):
        var digits:=PackedStringArray()
        var sum:=0
        for n in range(1,7):
            if mask&(1<<(n-1)):
                digits.append(str(n))
                sum+=n
        if sum!=c.sum or digits.size()!=c.cells.size():continue
        possible.append(" + ".join(digits))
    return possible

func hint()->void:
    confirm_reset=false
    var c:=cage_for(selected)
    var total:=0
    var blanks:=0
    for i in c.cells:
        total+=int(sheet.values[i])
        if int(sheet.values[i])==0:blanks+=1
    hints=mini(hints+1,4)
    if hints==1:status=words("看看这 %d 格。合起来是 %d，不能重复。","These %d cells add to %d. No repeats.")%[c.cells.size(),c.sum]
    elif hints==2:
        var options:=combinations(c)
        status=words("不看顺序，只有这些凑法。\n","Ignoring order, the only sums are\n")+"    /    ".join(options)
        if not blanks and total!=c.sum:status=words("填了 %d，角标是 %d。","You have %d. The target is %d.")%[total,c.sum]
    elif hints==3:status=words("再问一次，我会告诉你所选格的数字。","Ask again to see the digit for this cell.")
    else:status=words("这一格填 %d。","This square takes %d.")%solution(selected)
    sync()

func _input(event:InputEvent)->void:
    if reviewing or sheet.stage!="play" or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:return
    var code:int=event.keycode
    if code>=KEY_1 and code<=KEY_6:write(code-KEY_1+1)
    elif code>=KEY_KP_1 and code<=KEY_KP_6:write(code-KEY_KP_1+1)
    elif code in [KEY_BACKSPACE,KEY_DELETE]:write(0)
    elif code==KEY_P:toggle_pencil()
    elif code==KEY_Z and event.ctrl_pressed:undo()
    elif code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
        var x:=selected%6+int(code==KEY_RIGHT)-int(code==KEY_LEFT)
        var y:=selected/6+int(code==KEY_DOWN)-int(code==KEY_UP)
        var i:=clampi(y,0,5)*6+clampi(x,0,5)
        select(i)
        focus_cells[i].grab_focus()
    else:return
    get_viewport().set_input_as_handled()

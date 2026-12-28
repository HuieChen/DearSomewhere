extends Control
## Optional Day 2 visit. The sheet and all three signatures share the chapter save.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Hand=preload("res://scripts/rebuild/character_handwriting.gd")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const Gull=preload("res://scripts/campaign/saturday_comic.gd")
const Raccoon=preload("res://scripts/campaign/music_card_ink.gd")
const Puzzle=preload("res://data/campaign/killer_sudoku.json")
const ORIGIN:=Vector2(192,131)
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

static func eligible(game)->bool:
    if not game.campaign.active():return false
    var state:Dictionary=game.campaign.journey.state
    return int(state.day)==2 and state.events.food_application.done

static func mount(game,room)->void:
    if not eligible(game):return
    var tab:=UI.paper_action(game.stage,"",Rect2(550,757,306,62),show_visit.bind(game,room))
    tab.name="TeamVisit"
    var refresh:=func():
        var data:Dictionary=game.campaign.journey.state.get("sandwich_team",{})
        tab.text=game._tr("咸蛋黄 · 数独","Yolk · Sudoku") if data.get("stage","")=="posted" else game._tr("咸蛋黄的邀请","Yolk’s invitation")
        UI.fit_action(tab,25,19)
    refresh.call()
    tab.set_meta("refresh",refresh)
    tab.visible=game.post_office_room_index==1
    room.room_changed.connect(func(index:int):tab.visible=index==1)

static func show_visit(game,room)->void:
    if not eligible(game) or game.busy or room.transitioning or is_instance_valid(game.modal):return
    var overlay:Control=game._overlay(true,.36,false)
    overlay.name="TeamChallenge"
    overlay.set_meta("on_dismiss",game.stage.get_node("TeamVisit").get_meta("refresh"))
    var visit:=new()
    visit.name="SandwichTeam"
    visit.host=game
    UI.place(visit,overlay,Rect2(0,0,1600,900))

func words(zh:String,english:String)->String:
    return english if en else zh

func _ready()->void:
    en=host.preferences.values.language=="en"
    for given:Array in Puzzle.data.givens:fixed[index_of(given)]=int(given[2])
    for cage:Dictionary in Puzzle.data.cages:
        var cells:Array=[]
        for rc:Array in cage.cells:cells.append(index_of(rc))
        cages.append({"cells":cells,"sum":int(cage.sum)})
    sheet=host.campaign.journey.state.get("sandwich_team",{}).duplicate(true)
    if sheet.is_empty():sheet=fresh("invite")
    replay=sheet.stage=="posted"
    if replay:sheet=sheet.get("practice",fresh("club")).duplicate(true)
    selected=clampi(int(sheet.get("selected",0)),0,35)
    committed=sheet.duplicate(true)
    rebuild()

static func index_of(rc:Array)->int:
    return (int(rc[0])-1)*6+int(rc[1])-1

func fresh(stage:String)->Dictionary:
    var values:=range(36)
    values.fill(0)
    var marks:=values.duplicate()
    for i:int in fixed:values[i]=fixed[i]
    return {"stage":stage,"values":values,"marks":marks,"undo":[],"selected":0}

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

func stage(next:String)->void:
    if sheet.stage=="posted":return
    sheet.stage=next
    if store():
        status=""
        host.sound.play("flip")
        rebuild()

func rebuild()->void:
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    page=Control.new()
    UI.place(page,self,Rect2(0,0,1600,900))
    focus_cells.clear()
    if sheet.stage=="play":play()
    else:visit()
    var close:=UI.paper_close(page,Rect2(1388,62,70,70),host._dismiss_modal.bind(true))
    close.name="LeaveTeam"
    close.accessibility_name=words("收好题页","Put the sheet away")

func portrait(tex:Texture2D,box:Rect2,flip:=false)->void:
    var face:=TextureRect.new()
    face.texture=tex
    face.flip_h=flip
    face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,page,box)

func visit()->void:
    UI.paper_leaf(page,Rect2(231,105,1138,690))
    var bird:=Gull._cut(Bitmap.texture(Gull.GULL),Rect2(144,154,958,992))
    portrait(bird,Rect2(292,252,251,260),true)
    portrait(Raccoon.raccoon(),Rect2(414,373,185,200))
    var heading:=words("三人组队赛","Team of three")
    var story:=""
    var button:=""
    var next:=""
    match sheet.stage:
        "invite":
            story=words("咸蛋黄　Anne，就差你了！三个人一队，得有一个刚来镇上的。\n\n小浣熊　赢了有十张三明治券。\n\n咸蛋黄　你先把报名表看完。\n\n小浣熊　看完了。十张。","Salted Egg Yolk   Anne! We need three on a team, and one has to be new in town.\n\nRaccoon   Ten sandwich vouchers if we win.\n\nYolk   Read the whole form first.\n\nRaccoon   I did. Ten.")
            button=words("一起试试","Join the team")
            next="play"
        "sign":
            story=words("咸蛋黄　最后一格也对上了。我们仨签个名吧！\n\n小浣熊　三个人，十张。这个题是不是也得解一下？","Yolk   That last square fits! Let’s all sign.\n\nRaccoon   Three of us. Ten vouchers. Is that another puzzle?")
            button=words("Anne 签名","Sign as Anne")
            next="fold"
        "fold","seal","send":
            heading=words("参赛回函","Competition entry")
            story=words("咸蛋黄　　小浣熊　　Anne","Salted Egg Yolk     Raccoon     Anne")
            var names:=_label(story,Rect2(610,230,680,98),32,PENCIL)
            names.add_theme_font_override("font",Hand.font_for("Anne",en))
            story=""
            if sheet.stage=="fold":
                button=words("折好题页","Fold the sheet")
                next="seal"
            else:
                Mail.place(page,"ordinary_closed" if sheet.stage=="send" else "thanks_open",Rect2(709,332,379,220))
                button=words("投进发信格","Post entry") if sheet.stage=="send" else words("装入信封并封口","Insert and seal")
                next="posted" if sheet.stage=="send" else "send"
        "posted":
            heading=words("回函已寄出","Entry posted")
            story=words("小浣熊　我想好了。每人三张，最后一张换个三明治，切成三份。","Raccoon   I’ve got it. Three each. We’ll trade the last one for a sandwich and cut it into thirds.")
        "club","won":
            heading=words("再来一局","Another round")
            story=words("咸蛋黄　我以前写生物，辞职以后倒迷上了解题。Arthur 说我下棋也一样，盯着棋盘，薯条凉了都不知道。","Yolk   I used to write about biology. Since I quit, I’ve fallen for puzzles. Arthur says I do the same thing at the board. I never notice my fries going cold.")
            button=words("再做一次数独","Play Sudoku again")
            next="practice"
            action("YolkChess",words("和咸蛋黄下五子棋","Gomoku with Yolk"),Rect2(612,551,353,63),gomoku)
    _label(heading,Rect2(610,156,660,69),40,RED)
    _label(story,Rect2(612,222,672,326 if replay else 379),26)
    note=_label(status,Rect2(295,605,990,49),21,RED)
    if next.is_empty():
        action("TeamDone",words("收好","Put away"),Rect2(858,659,359,70),host._dismiss_modal.bind(true),true)
    else:
        action("TeamAccept",button,Rect2(885,659,364,70),func():
            if next=="practice":
                sheet=fresh("play")
                stage("play")
            else:stage(next),true)
        if sheet.stage=="invite":action("TeamLater",words("稍后再来","Maybe later"),Rect2(606,659,245,70),host._dismiss_modal.bind(true))

func gomoku()->void:
    var game=host
    var journey=game.campaign.journey
    var root:Control=game._overlay(true,.39,false)
    root.name="ChessTable"
    var table:=preload("res://scripts/chess_corner/table.gd").new()
    table.english=en
    table.opponent=words("咸蛋黄","Yolk")
    table.skill=2
    table.mode="gomoku"
    table.saved=journey.state.get("chess_corner",{}).get("yolk/gomoku",{})
    table.persist=save_match.bind(journey)
    table.cue.connect(game.sound.play)
    table.leave.connect(game._dismiss_modal.bind(true))
    UI.place(table,root,Rect2(0,0,1600,900))

static func save_match(next:Dictionary,journey)->bool:
    var old:Dictionary=journey.state.get("chess_corner",{})
    var updated:=old.duplicate()
    updated["yolk/gomoku"]=next
    journey.state.chess_corner=updated
    if journey.save():return true
    journey.state.chess_corner=old
    return false

func play()->void:
    UI.paper_leaf(page,Rect2(111,43,1378,811))
    _label(words("三人组队赛  /  杀手数独","Team challenge  /  Killer Sudoku"),Rect2(190,60,780,63),34,RED)
    _label(words("每行、每列、每个 2×3 粗框内，1 到 6 各出现一次。虚线内不能重复，数字相加等于左上角的数。","Use 1–6 once in each row, column and bold 2×3 box. Inside each dashed cage, digits must be distinct and add up to the small total."),Rect2(862,132,518,160),24)
    _label(words("例　两格和为 4，只能填 1 和 3。","Example   Two cells totalling 4 must be 1 and 3."),Rect2(862,290,520,75),24,PENCIL)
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
    for digit in range(1,7):
        action("Digit"+str(digit),str(digit),Rect2(856+(digit-1)*88,382,79,70),write.bind(digit))
    action("Pencil",words("候选笔记","Pencil"),Rect2(855,474,167,62),toggle_pencil)
    action("Erase",words("擦除","Erase"),Rect2(1033,474,165,62),write.bind(0))
    action("StepBack",words("撤销","Undo"),Rect2(1209,474,165,62),undo)
    action("ResetGrid",words("重置","Reset"),Rect2(855,557,248,59),reset)
    action("Hint",words("问咸蛋黄","Ask Yolk"),Rect2(1114,557,262,59),hint)
    note=_label("",Rect2(856,619,536,106),22,RED)
    action("CheckGrid",words("检查并交卷","Check and submit"),Rect2(932,732,383,72),check,true)
    if replay:action("YolkChess",words("五子棋","Gomoku"),Rect2(1115,65,222,56),gomoku)
    sync()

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
    note.text=status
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
    select(selected)

func push()->void:
    sheet.undo.append([sheet.values.duplicate(),sheet.marks.duplicate(),selected])
    if sheet.undo.size()>48:sheet.undo.pop_front()

func changed()->void:
    select(selected)
    if store():host.sound.play("paper",-8.0)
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
        stage("won" if replay else "sign")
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
        if blanks:status=words("已填的和是 %d，还剩 %d 格。再看横行和竖列。","You have %d so far, with %d blank. Check the rows and columns.")%[total,blanks]
        else:status=words("填了 %d，角标是 %d。","You have %d. The target is %d.")%[total,c.sum]
    elif hints==3:status=words("再问一次，我会告诉你所选格的数字。","Ask again to see the digit for this cell.")
    else:status=words("这一格填 %d。","This square takes %d.")%int(Puzzle.data.solution[selected/6][selected%6])
    sync()

func _input(event:InputEvent)->void:
    if sheet.stage!="play" or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:return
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

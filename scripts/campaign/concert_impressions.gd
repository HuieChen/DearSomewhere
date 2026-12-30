extends Control
## A stamp crosses the edge of Xanni's print. Its shape indexes the
## recording sleeves, but several days share that shape.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Stock = preload("res://scripts/campaign/postal_reconciliation.gd")
const PHOTO = preload("res://assets/authoring/bag_keepsakes_20261206/xanni_photo.png")
const TEAL := Color("205859")
const RUST := Color("914631")
const TAUPE := Color("846247")
const INK := Color("453831")
const GUIDE := Color("80533888")
const EVENING := 1
const THURSDAY := 1
const ORDER := [2,EVENING]
const INDEX_HOME := Vector2(32,270)
const SEAM := Vector2(300,161)
const CELL := Vector2(170,74)
const START := Vector2(365,112)
const MARK_PHOTO := Rect2(15,127,238,62)
const MARK_LOAN := Rect2(368,220,272,52)

signal joined
signal moved(kind:String)
signal feedback(words:String)
var en:bool
var archive:bool
var prepared:bool
var turned:bool
var moving:Control
var home:Vector2
var offset:Vector2
var down:Vector2
var dragging:=false
var held:Button
var cancelled:Button
var papers:Array[Button]=[]
var front:Button
var copy:Dictionary
var settle:Tween
var turn_motion:Tween
var caption:Label

func t(zh:String,eng:String)->String:
    return eng if en else zh

func lettering(on:Control,words:String,box:Rect2,px:int,color:=INK)->Label:
    var line:=Stock.ink(on,words,box,px,color)
    line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    return line

func paper(on:Control,box:Rect2,tint:Color)->Control:
    var back:=Stock.sheet(on,Rect2(box.position+Vector2(2,5),box.size),Color("45271851"),true)
    back.name="Shadow"
    return Stock.sheet(on,box,tint,true)

func hit(on:Control,id:String,words:String,box:Rect2)->Button:
    var b:=Button.new()
    b.name=id
    b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    b.accessibility_name=words
    for key in ["normal","pressed","disabled"]:
        b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
    for key in ["focus","hover"]:b.add_theme_stylebox_override(key,UI.ink_focus())
    UI.place(b,on,box)
    var guide:=Control.new()
    guide.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(guide,b,Rect2(Vector2.ZERO,box.size))
    guide.z_index=2
    guide.draw.connect(func():
        if b.has_focus():
            guide.draw_line(Vector2(10,box.size.y-6),Vector2(box.size.x-10,box.size.y-6),RUST,3,true))
    b.focus_entered.connect(guide.queue_redraw)
    b.focus_exited.connect(guide.queue_redraw)
    return b

# Draw two impressions from a single die. The upper and lower strokes
# independently vary; every wrong pair lines up on one of the two.
static func stamp(on:Control,at:Vector2,design:int,side:=0,r:=44.0,cut_print:=false)->void:
    var print:=Control.new()
    print.name="IndexStamp"
    print.mouse_filter=MOUSE_FILTER_IGNORE
    # A rectangular scissor stays screen-aligned on rotated photos.
    # Draw just the ink on the sheet when it can be turned or tilted.
    print.clip_contents=not cut_print
    var width:=r+3
    var origin:=Vector2(width if side<=0 else 0.0,width)
    UI.place(print,on,Rect2(at-origin,Vector2(width*(2 if side==0 else 1),width*2)))
    print.draw.connect(func():
        for radius:float in [r,r*.86]:
            if cut_print:print.draw_arc(origin,radius,PI*.5,PI*1.5,37,TEAL,r*.048,true)
            else:print.draw_arc(origin,radius,0,TAU,72,TEAL,r*.048,true)
        var top:float=-.42 if design!=0 else -.14
        var foot:float=.39 if design!=2 else .12
        for line:float in [top,foot]:
            var s:=r*.53
            print.draw_line(origin+Vector2(-s,line*r),origin+Vector2(0 if cut_print else s,line*r),TEAL,r*.087,true)
            for d in [-1,1]:
                if cut_print and d==1:continue
                print.draw_circle(origin+Vector2(d*s,line*r),r*.081,TEAL)
        var centre:=origin+Vector2(0,(foot+top)*.5*r)
        if cut_print:print.draw_arc(centre,r*.095,PI*.5,PI*1.5,18,TEAL,2,true)
        else:print.draw_circle(centre,r*.095,TEAL,false,2,true))

func describe(design:int)->String:
    return [t("上边的线靠中间","upper line near centre"),t("两条线分得远","two lines far apart"),t("下边的线靠中间","lower line near centre")][design]

func configure(record:Dictionary,english:bool,solved:bool)->Rect2:
    mouse_filter=MOUSE_FILTER_IGNORE
    copy=record
    en=english
    archive=record.has("listening_log")
    prepared=solved
    name="ConcertImpressions"
    if archive:_register()
    else:_album()
    if prepared:_reveal(false)
    return MARK_LOAN if archive else MARK_PHOTO

func prompt()->String:
    if prepared:return ""
    if archive:return t("找找看，哪只袋子里放着那晚的借听单？","Which pocket holds the loan slip for that show?")
    return t("哪张存根能把照片背面的章接上？","Which stub completes the stamp on the back?") if turned else t("照片背面的章只剩半个了。","There’s only half a stamp on the back.")

func _album()->void:
    var photo_back:=paper(self,Rect2(0,50,300,222),Color("fff9ef"))
    photo_back.name="ImpressionSide"
    lettering(photo_back,t("唱片店相册","Record shop album"),Rect2(18,22,244,50),24,RUST)
    caption=lettering(photo_back,copy.ink[int(en)],Rect2(MARK_PHOTO.position-photo_back.position,MARK_PHOTO.size),21 if en else 25,TEAL)
    caption.name="PhotoHand"
    caption.hide()
    lettering(photo_back,"SOLMERE",Rect2(26,150,224,37),17,TAUPE)
    photo_back.draw.connect(func():photo_back.draw_line(Vector2(32,145),Vector2(240,145),GUIDE,1.5))
    stamp(photo_back,Vector2(300,111),EVENING,-1)
    front=hit(self,"TurnConcertPhoto",t("翻看合照背面","Turn the photo over"),Rect2(0,50,300,222))
    var photo:=TextureRect.new()
    photo.texture=PHOTO
    photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    photo.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(photo,front,Rect2(0,0,300,222))
    var label:=lettering(self,t("翻到背面","Turn over"),Rect2(30,283,240,47),23,TEAL)
    label.add_theme_stylebox_override("normal",UI.label_stock(Color("f0e3c6"),Vector2(7,4)))
    front.pressed.connect(_flip)
    front.mouse_entered.connect(func():photo.modulate=Color(1.08,1.06,1.02))
    front.mouse_exited.connect(func():photo.modulate=Color.WHITE)
    var also:=hit(self,"PhotoTab",front.accessibility_name,Rect2(label.position,label.size))
    also.pressed.connect(func():
        if held!=null:return
        if turned:
            turned=false
            _show_side(front)
            front.grab_focus()
            moved.emit("book_flip")
            feedback.emit(prompt())
        else:_flip())
    front.visibility_changed.connect(func():
        caption.visible=not front.visible
        label.text=t("翻到背面","Turn over") if front.visible else t("看合照","See photo")
        also.accessibility_name=label.text
        also.focus_mode=FOCUS_NONE if front.visible else FOCUS_ALL)
    if prepared:return
    photo_back.hide()
    also.focus_mode=FOCUS_NONE
    for i in 3:
        var piece:=hit(self,"ConcertStub"+str(i),t("存根","Stub")+" %d · "%(i+1)+describe(i),Rect2(392,4+120*i,319,111))
        var face:=_ticket(piece,i)
        piece.mouse_entered.connect(func():face.modulate=Color(1.075,1.065,1.04))
        piece.mouse_exited.connect(func():face.modulate=Color.WHITE)
        _draggable(piece)
        papers.append(piece)
        piece.pressed.connect(_try.bind(i))
    front.grab_focus()

func _ticket(parent:Control,index:int)->Control:
    var face:=paper(parent,Rect2(Vector2.ZERO,Vector2(319,111)),Color("fff0d5"))
    stamp(face,Vector2(0,55),index,1)
    lettering(face,t("索引存根","Index stub"),Rect2(53,30,158,48),23)
    lettering(face,"0%d"%(index+1),Rect2(231,28,68,50),25,RUST)
    face.draw.connect(func():
        for y in range(13,99,10):
            face.draw_line(Vector2(222,y),Vector2(222,y+5),GUIDE,2))
    return face

func _show_side(side:Control)->void:
    if turn_motion and turn_motion.is_valid():turn_motion.kill()
    front.visible=side==front
    $ImpressionSide.visible=side!=front
    side.pivot_offset=side.size*.5
    side.scale.x=.1
    turn_motion=create_tween()
    turn_motion.tween_property(side,"scale:x",1.0,.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _flip()->void:
    if turned:return
    turned=true
    _show_side($ImpressionSide)
    if not papers.is_empty() and not prepared:papers[0].grab_focus()
    else:$PhotoTab.grab_focus()
    moved.emit("book_flip")
    feedback.emit(prompt())

func _register()->void:
    var journal:=paper(self,Rect2(1,5,236,103),Color("fffefa"))
    journal.name="GrandmaNote"
    journal.rotation=-.028
    lettering(journal,t("外婆的手记","Grandma’s note"),Rect2(8,8,220,36),20,RUST)
    lettering(journal,copy.notebook_line,Rect2(4,43,228,44),19 if en else 23)
    # Maya kept her programme in the shop. Anne has the photo and its
    # matching index stub, not a second copy of Maya's programme.
    var photo:=paper(self,Rect2(1,123,236,123),Color("fff9ef"))
    photo.name="AlbumNote"
    lettering(photo,t("合照背面","Photo, reverse"),Rect2(7,11,222,38),21,RUST)
    lettering(photo,t("〔周四晚场〕","[Thursday, late show]"),Rect2(4,57,228,44),20 if en else 23,TEAL)
    var stock:=paper(self,Rect2(259,1,468,354),Color("fff9e7"))
    stock.name="SleeveFile"
    lettering(stock,t("借听登记","Loans"),Rect2(13,16,93,52),20,RUST)
    # Two performances each night. No numbers to guess or colour code.
    for col in ORDER.size():
        stamp(stock,Vector2(START.x-259+(col+.5)*CELL.x,59),ORDER[col],0,37)
    for row in 3:
        var weekday:String=[t("周三","Wed"),t("周四","Thu"),t("周五","Fri")][row]
        lettering(stock,weekday,Rect2(13,START.y+row*CELL.y,92,CELL.y),22)
        for col in ORDER.size():
            var pocket:=START+Vector2(col,row)*CELL
            var at:=pocket-stock.position
            Stock.sheet(stock,Rect2(at+Vector2(14,1),CELL-Vector2(28,19)),Color("fffcf0"),true)
            var leaf:=Stock.sheet(stock,Rect2(at+Vector2(6,14),CELL-Vector2(12,19)),Color("edce9d"),true)
            leaf.draw.connect(func():
                var edge:=leaf.size.x
                leaf.draw_line(Vector2(4,5),Vector2(edge/2-15,5),GUIDE,2)
                leaf.draw_arc(Vector2(edge/2,5),15,0,PI,20,TAUPE,2,true)
                leaf.draw_line(Vector2(edge/2+15,5),Vector2(edge-4,5),GUIDE,2)
                for x in range(7,int(edge)-6,9):
                    leaf.draw_line(Vector2(x,leaf.size.y-7),Vector2(x+4,leaf.size.y-7),GUIDE,1.3))
            if prepared:continue
            var i:=row*ORDER.size()+col
            var cell:=hit(self,"LoanPocket"+str(i),weekday+" · "+describe(ORDER[col]),Rect2(pocket,CELL))
            cell.pressed.connect(_try.bind(i))
            papers.append(cell)
    var frame:Control
    if prepared:
        frame=Control.new()
        frame.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(frame,self,Rect2(INDEX_HOME,CELL))
    else:
        var tag:=hit(self,"AlbumStub",t("拖动合照的存根","Move the photo stub")+" · "+describe(EVENING),Rect2(INDEX_HOME,CELL))
        tag.pressed.connect(func():
            if dragging or cancelled==tag:return
            papers[0].grab_focus()
            feedback.emit(prompt()))
        _draggable(tag)
        frame=tag
        papers[0].grab_focus()
    var face:=paper(frame,Rect2(Vector2.ZERO,CELL),Color("fff0d5"))
    stamp(face,Vector2(43,37),EVENING,0,31)
    lettering(face,"0%d"%(EVENING+1),Rect2(88,14,65,46),25,RUST)
    face.draw.connect(func():
        for y in range(8,69,9):
            face.draw_line(Vector2(82,y),Vector2(82,y+4),GUIDE,2))

func _draggable(piece:Button)->void:
    piece.mouse_default_cursor_shape=CURSOR_DRAG
    piece.gui_input.connect(_drag.bind(piece))

func _drag(event:InputEvent,piece:Button)->void:
    if prepared:return
    if event.is_action_pressed("ui_accept"):cancelled=null
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.canceled:
            cancel_drag()
            return
        if event.pressed:
            cancelled=null
            if not archive and not turned:return
            if settle and settle.is_valid():
                settle.kill()
                _reset_papers()
            held=piece
            down=piece.position+event.position
            home=piece.position
            offset=down-home
        elif held==piece:
            held=null
            if dragging:
                dragging=false
                piece.z_index=0
                var at:=piece.position+piece.size*.5
                piece.position=home
                piece.set_pressed_no_signal(false)
                piece.accept_event()
                if archive:
                    for i in papers.size():
                        if papers[i].get_rect().has_point(at):_try(i);return
                elif at.distance_to(SEAM+Vector2(piece.size.x*.5,0))<156 or (at+offset-piece.size*.5).distance_to(SEAM)<122:
                    _try(papers.find(piece),at-piece.size*.5)
    elif event is InputEventMouseMotion and held==piece and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        var target:Vector2=piece.position+event.position
        if not dragging and down.distance_to(target)<6:return
        dragging=true
        piece.z_index=4
        piece.position=(target-offset).clamp(Vector2(-35,-20),size-piece.size+Vector2(35,20))
        piece.accept_event()

func _notification(what:int)->void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
        cancel_drag()

func cancel_drag()->bool:
    if held==null:return false
    # BaseButton can still emit pressed on a later release over its old
    # bounds. Only a fresh press may commit the cancelled piece.
    cancelled=held
    held.disabled=true
    held.disabled=false
    held.position=home
    held.z_index=0
    held.set_pressed_no_signal(false)
    held=null
    dragging=false
    return true

func _reset_papers()->void:
    if archive:
        $AlbumStub.position=INDEX_HOME
        return
    for i in papers.size():
        papers[i].position=Vector2(392,4+120*i)
        papers[i].z_index=0

func _try(i:int,release_at:=Vector2.INF)->void:
    if prepared or dragging or i<0 or papers[i]==cancelled:return
    if not archive and not turned:
        _flip()
        return
    if settle and settle.is_valid():settle.kill()
    var from:Vector2=papers[i].position if not archive else INDEX_HOME
    if release_at.is_finite():from=release_at
    if not archive:
        _reset_papers()
        moving=papers[i]
        moving.position=from
        moving.z_index=1
    else:
        moving=$AlbumStub
        moving.position=papers[i].position
    moved.emit("paper")
    var fits:bool=(floori(i/float(ORDER.size()))==THURSDAY and ORDER[i%ORDER.size()]==EVENING) if archive else i==EVENING
    if fits:
        prepared=true
        _reveal(true,from)
        joined.emit()
        return
    var reason:=t("上面那条线断开了。","The top line breaks at the join.") if i==0 else t("下面那条线接不上。","The bottom line doesn’t meet.")
    if archive:
        reason=t("这一栏的章跟存根对不上。","That column has a different stamp.") if floori(i/float(ORDER.size()))==THURSDAY else t("我得找外婆记下的那天。","I need the day Grandma wrote down.")
    feedback.emit(reason)
    settle=create_tween()
    if not archive:
        settle.tween_property(moving,"position",SEAM-Vector2(0,55),.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    settle.tween_interval(.72)
    var back:=INDEX_HOME if archive else Vector2(392,4+120*i)
    settle.tween_property(moving,"position",back,.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _reveal(animate:bool,from:=Vector2.ZERO)->void:
    if is_instance_valid(front):
        turned=true
        front.hide()
        $ImpressionSide.show()
    if has_node("AlbumStub"):
        $AlbumStub.position=INDEX_HOME
        $AlbumStub.disabled=true
        $AlbumStub.mouse_filter=MOUSE_FILTER_IGNORE
    for p in papers:p.hide()
    var slip:Control
    var words:String=copy.ink[int(en)]
    if archive:
        slip=paper(self,Rect2(270,85,449,222),Color("fff0d4"))
        slip.name="RaeLoan"
        lettering(slip,copy.header[int(en)],Rect2(20,14,409,45),21,RUST)
        var title:=lettering(slip,words.get_slice("\n",0),Rect2(12,62,425,53),21 if en else 25,TEAL)
        title.name="ShowTitle"
        slip.draw.connect(func():slip.draw_line(Vector2(31,124),Vector2(414,124),GUIDE,1.8))
        caption=lettering(slip,words.get_slice("\n",1),Rect2(MARK_LOAN.position-slip.position,MARK_LOAN.size),26)
    else:
        slip=Control.new()
        slip.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(slip,self,Rect2(SEAM-Vector2(0,55),Vector2(319,111)))
        _ticket(slip,EVENING)
        caption.show()
    caption.name="DocumentInk"
    if animate:
        var dest:=slip.position
        slip.position=dest+Vector2(0,66) if archive else from
        var twn:=create_tween().set_parallel()
        twn.tween_property(slip,"position",dest,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        if archive:moved.emit("flip")

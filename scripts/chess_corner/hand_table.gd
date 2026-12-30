extends Control
## The score slip and the cards are independent objects on Arthur's table.
const UI=preload("res://scripts/ui/paper_ui.gd")
const P=preload("res://scripts/ui/town_stationery.gd")
const Cards=preload("res://scripts/chess_corner/printed_deck.gd")
const Rules=preload("res://scripts/chess_corner/postal_hand.gd")
const SAND:=Color("ffeec6")
const GOLD:=Color("ffcd7f")
const DARK:=Color("354840")
const RED:=Color("ae422e")
const TEAL:=Color("1c655c")
var game
var model:=Rules.new()
var selected:Array=[]
var sheet:Control
var cards:Dictionary={}
var order:Array=[]
var by_suit:=false
var help:=false
var en:=false
var quiet:=false
var status:Label
var how:Label
var play:Button
var discard:Button
var edit:Button
var error:=""
var pressed:=-1
var origin:=Vector2.ZERO
var grip:=Vector2.ZERO
var dragging:=false
var pre_drag:Array=[]
var motions:Dictionary={}
var locked:=false
var kept_at:Dictionary={}
var dealt:=false
var chosen:=-1
var double:=false

static func open(host)->void:
    if not host.campaign.active() or not host.campaign.at("chess_stall"):return
    if not host.campaign.in_town_visit() and not host.campaign.journey.state.events.radio.done:return
    var root:Control=host._overlay(true,.42,false)
    root.name="BetweenTheSquares"
    var table:=new()
    table.game=host
    table.name="PostmarkTable"
    UI.place(table,root,Rect2(0,0,1600,900))

func say(zh:String,english:String)->String:return english if en else zh

func _ready()->void:
    en=game.preferences.values.language=="en"
    quiet=game.preferences.values.get("reduced_motion",false)
    var saved:Dictionary=game.campaign.journey.state.get("stamp_run",{})
    if not model.restore(saved):
        if not saved.is_empty():
            error=say("上次的牌局没能读出来。","Couldn’t read the last deal.")
        model.start(0,true)
    var table:=AtlasTexture.new()
    table.atlas=preload("res://scripts/campaign/desk_props.gd").table()
    table.region=Rect2(308,144,1574,428)
    table.filter_clip=true
    P.picture(self,table,Rect2(-4,-4,1608,908)).name="StallWood"
    build(true)

func _exit_tree()->void:
    for motion in motions.values():
        if motion and motion.is_valid():motion.kill()

func _label(parent:Control,copy:String,rect:Rect2,pt:int,color:Color=SAND,center:=true)->Label:
    var result:=P.text(parent,copy,rect,pt,color,center,UI.ACTION_FONT)
    if parent==sheet:
        result.add_theme_color_override("font_shadow_color",Color("35221497"))
        result.add_theme_constant_override("shadow_offset_y",2)
    return result

func _action(parent:Control,id:String,copy:String,rect:Rect2,call:Callable,dark:=false)->Button:
    var b:=P.ink_button(parent,id,copy,rect,call,dark)
    if parent==sheet:
        for state in ["normal","hover","pressed","disabled","focus"]:
            var skin=b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
            if skin==null:continue
            skin.set_corner_radius_all(8)
            skin.bg_color=(RED if id=="Discard" else TEAL) if dark else Color("f6e3bb")
            if state in ["hover","pressed"]:skin.bg_color=skin.bg_color.lightened(.12)
            if state=="disabled":skin.bg_color=Color("6e5844")
            skin.shadow_size=3
            skin.shadow_offset=Vector2(0,4)
            skin.shadow_color=Color("27140966")
            b.add_theme_stylebox_override(state,skin)
            b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",SAND if dark or state=="disabled" else DARK)
        UI.fit_action(b,29,18)
    return b

func build(deal:=false,played:=false)->void:
    if sheet:
        remove_child(sheet)
        sheet.queue_free()
    sheet=P.quiet(Control.new(),self,Rect2(0,0,1600,900))
    for motion in motions.values():
        if motion.is_valid():motion.kill()
    motions.clear()
    cards.clear()
    pressed=-1
    dragging=false
    _score_slip()
    var close:=P.close_tab(sheet,Rect2(1500,21,78,76),game._dismiss_modal.bind(true))
    close.name="CloseCards"
    _action(sheet,"Scoring",say("收起","Close") if help else say("牌型","Hands"),Rect2(1339,35,144,55),_guide)
    status=_label(sheet,error,Rect2(359,10,966,64),27,GOLD)
    status.name="TableStatus"
    if help:
        _guide_sheet()
        return
    var r:=model.run
    if r.phase=="play":
        _pack()
        _played(played)
        _hand(deal)
        _controls()
        _update(true)
    elif r.phase=="upgrade":_rewards()
    else:_result()

func _score_slip()->void:
    var r:=model.run
    var memo:=P.paper(sheet,Rect2(42,74,304,680),-.034)
    memo.name="Tally"
    _label(memo,say("方寸之间","Between the Squares"),Rect2(7,23,290,60),35,TEAL)
    _label(memo,(say("第 %d 轮","Round %d")%(r.round+1))+"   /   5",Rect2(15,85,274,39),24,DARK)
    for y in [142,342,487]:P.paint(memo,Rect2(24,y,256,2),Color("ab79585a"),0)
    _label(memo,say("已得","Scored"),Rect2(10,155,284,34),21,DARK)
    _label(memo,str(r.score),Rect2(6,176,292,88),65,RED).name="RoundPoints"
    _label(memo,say("目标  ","Target  ")+str(model.target()),Rect2(12,262,280,41),28,DARK)
    P.paint(memo,Rect2(31,310,242,9),Color("dbbc91"),4)
    if r.score:P.paint(memo,Rect2(31,310,minf(242,242.0*r.score/model.target()),9),TEAL,4)
    for i in 2:
        _label(memo,[say("可出牌","Hands"),say("可换牌","Discards")][i],Rect2(33,357+i*58,149,55),26,DARK,false)
        _label(memo,str([r.hands,r.swaps][i]),Rect2(185,351+i*58,85,64),39,TEAL if not i else RED)
    if r.stamps.is_empty():
        _label(memo,say("每轮达标后\n挑一枚邮票","Beat the target\nto pick a stamp"),Rect2(10,507,284,137),25,TEAL)
    for i in r.stamps.size():
        var k:String=r.stamps[i]
        var slot:=Rect2(35+119*(i%2),502+78*floori(i/2.0),99,70)
        var piece:=Cards.mount_stamp(memo,k,slot)
        piece.pivot_offset=piece.size*.5
        piece.rotation=.07 if i%2 else -.04
        piece.mouse_filter=MOUSE_FILTER_STOP
        piece.tooltip_text=Rules.STAMPS[k][int(en)]+"  "+Rules.STAMPS[k][int(en)+2]
    var saved:Dictionary=game.campaign.journey.state.get("squares",{})
    if not saved.is_empty() and saved.get("phase","") not in ["won","lost"] and (game.campaign.in_town_visit() or game.campaign.journey.state.events.radio.done):
        _action(sheet,"PreviousDeal",say("接着玩旧局","Resume old table"),Rect2(60,779,259,62),_old_game)

func _old_game()->void:
    game._close()
    preload("res://scripts/chess_corner/square_table.gd").open(game)

func _pack()->void:
    for i in 4:
        var back:=Cards.backing(sheet,Rect2(1410-2*i,290-3*i,138,190))
        back.pivot_offset=Vector2(69,95)
        back.rotation=.065
    _label(sheet,"%d / %d"%[model.run.draw.size(),model.run.deck.size()],Rect2(1380,484,182,48),25)
    _action(sheet,"SortCards",say("按点数","Ranks") if by_suit else say("按花色","Suits"),Rect2(1407,658,136,59),_sort)

func _played(animate:bool)->void:
    var r:=model.run
    if r.last.is_empty():
        _label(sheet,say("选一到五张牌","Choose up to five cards"),Rect2(376,168,992,81),46).name="FirstHand"
        _label(sheet,say("往上拖出牌，没出的留在手里","Drag up to play. Keep the rest in hand."),Rect2(379,261,986,58),27,GOLD).name="HandHint"
        return
    _label(sheet,_line(r.last_score),Rect2(386,76,980,60),31,GOLD)
    for i in r.last.size():
        var id:int=r.last[i]
        var p:float=float(i)-.5*(r.last.size()-1)
        var b:=Cards.face(sheet,id,Rect2(793+160*p,147+3*p*p,149,203),"Played"+str(i),en)
        b.rotation=p*.051
        if id not in r.last_score.scoring:b.self_modulate=Color(.75,.71,.63)
        if animate and not quiet:
            var from:Vector2=kept_at.get(id,b.position+Vector2(0,202))
            P.arrive(b,from-b.position,.14+.021*i)

func _line(points:Dictionary)->String:
    return "%s    %d × %d  =  %d"%[Rules.TYPES[int(points.kind)][int(en)],points.points,points.mult,points.score]

func _controls()->void:
    how=_label(sheet,"",Rect2(364,373,1023,74),36)
    how.name="ProspectiveScore"
    play=_action(sheet,"PlayHand",say("出牌","Play"),Rect2(462,782,261,77),_use.bind(false),true)
    _action(sheet,"ClearHand",say("放下","Clear"),Rect2(759,789,222,65),_clear)
    discard=_action(sheet,"Discard",say("换牌","Discard"),Rect2(1017,782,261,77),_use.bind(true),true)
    for i in cards.size():
        var b:Button=cards[order[i]]
        b.focus_neighbor_bottom=b.get_path_to(play if i<4 else discard)
        b.focus_neighbor_left=b.get_path_to(cards[order[maxi(0,i-1)]])
        b.focus_neighbor_right=b.get_path_to(cards[order[mini(cards.size()-1,i+1)]])

func _hand(deal:bool)->void:
    order=model.run.hand.duplicate()
    order.sort_custom(func(a,b):
        var left:=Rules.suit(a)*16+Rules.rank(a) if by_suit else Rules.rank(a)*4+Rules.suit(a)
        var right:=Rules.suit(b)*16+Rules.rank(b) if by_suit else Rules.rank(b)*4+Rules.suit(b)
        return left<right)
    for i in order.size():
        var id:int=order[i]
        var b:=Cards.face(sheet,id,Rect2(0,0,160,220),"Hand"+str(i),en,true,id in selected)
        cards[id]=b
        b.set_meta("silent_control",true)
        b.mouse_entered.connect(_hover.bind(id,true))
        b.mouse_exited.connect(_hover.bind(id,false))
        b.focus_entered.connect(_hover.bind(id,true))
        b.focus_exited.connect(_hover.bind(id,false))
        b.gui_input.connect(_press.bind(id))
        b.pressed.connect(_toggle.bind(id))
        _pose(id,false,true)
        if not quiet and (dealt or deal):
            var dst:=b.position
            if kept_at.has(id):
                b.position=kept_at[id]
                var shift:=b.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
                motions[id]=shift
                shift.tween_property(b,"position",dst,.16)
            else:
                motions[id]=P.arrive(b,Vector2(1420,306)-dst,.14+i*(.023 if deal else .012))
    kept_at.clear()
    dealt=false

func _hover(id:int,enter:bool)->void:
    if pressed!=-1 or dragging or not cards.has(id):return
    _pose(id,enter)

func _pose(id:int,hot:=false,instant:=false)->void:
    var b:Button=cards[id]
    var p:float=order.find(id)-.5*(order.size()-1)
    var raised:=id in selected
    var dst:=Vector2(791+p*minf(124,858.0/maxi(1,order.size()-1)),495+p*p*3.05-50*int(raised)-14*int(hot))
    b.rotation=p*.052
    if motions.has(id) and motions[id].is_valid():motions[id].kill()
    b.modulate.a=1.0
    if instant or quiet:b.position=dst
    else:
        var t:=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        motions[id]=t
        t.tween_property(b,"position",dst,.102)

func _press(event:InputEvent,id:int)->void:
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        pressed=id
        origin=cards[id].get_transform()*event.position
        grip=event.position-cards[id].pivot_offset
        if motions.has(id) and motions[id].is_valid():motions[id].kill()

func _input(event:InputEvent)->void:
    if not is_inside_tree() or game.modal!=get_parent() or locked or game._modal_dismissing_id!=0:return
    if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and not event.alt_pressed:
        if event.keycode==KEY_ESCAPE and help:_guide()
        elif help or model.run.phase!="play":return
        elif event.keycode>=KEY_1 and event.keycode<=KEY_9 and event.keycode-KEY_1<order.size():_toggle(order[event.keycode-KEY_1])
        elif event.keycode==KEY_P:_use(false)
        elif event.keycode==KEY_D:_use(true)
        elif event.keycode==KEY_S:_sort()
        elif event.keycode==KEY_BACKSPACE:_clear()
        else:return
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and not help and model.run.phase=="play":
        _clear()
        get_viewport().set_input_as_handled()
        return
    if pressed<0 or not cards.has(pressed):return
    var card:Button=cards[pressed]
    if not event is InputEventMouse:return
    # Use the pointer sample from this event, including batched pen or
    # emulated touch motion, rather than a poll of the desktop cursor.
    var mouse:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
    if event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
        if not dragging and mouse.distance_to(origin)>14:
            dragging=true
            pre_drag=selected.duplicate()
            if motions.has(pressed) and motions[pressed].is_valid():motions[pressed].kill()
            card.z_index=8
            card.modulate.a=1.0
            card.set_pressed_no_signal(false)
            if pressed not in selected and selected.size()<5:_toggle(pressed)
        if dragging:
            var lean:=clampf(event.relative.x*.002,-.12,.12) if not quiet else 0.0
            card.rotation=lerpf(card.rotation,lean,.36)
            card.position=mouse-card.pivot_offset-(grip*card.scale).rotated(card.rotation)
            status.text=say("松手出牌","Release to play") if mouse.y<428 and mouse.y>=0 and mouse.x>345 and mouse.x<1570 and pressed in selected else ""
    if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        var drop:=dragging
        var id:=pressed
        pressed=-1
        dragging=false
        if drop:
            get_viewport().set_input_as_handled()
            card.z_index=0
            card.set_pressed_no_signal(false)
            var commits:bool=not event.is_canceled() and mouse.y<428 and mouse.y>=0 and mouse.x>345 and mouse.x<1570 and id in selected
            if not commits:selected=pre_drag.duplicate()
            _pose(id)
            _update()
            if commits:_use(false)

func _toggle(id:int)->void:
    if locked or not cards.has(id):return
    error=""
    if id in selected:selected.erase(id)
    elif selected.size()<5:selected.append(id)
    else:
        status.text=say("最多出五张","Choose up to five cards")
        return
    game.sound.play("paper_touch",-8)
    _update()

func _update(skip_lift:=false)->void:
    var r:=model.run
    var result:=model.preview(selected)
    for id in cards:
        Cards.skins(cards[id],false,id in selected)
        if not skip_lift and (not dragging or id!=pressed):_pose(id)
    play.disabled=result.is_empty()
    discard.disabled=result.is_empty() or r.swaps==0
    if result.is_empty():
        how.text=say("还差 %d 分","%d to go")%maxi(0,model.target()-int(r.score))
    else:
        how.text=_line(result)
        if result.link:how.text+="   "+say("连邮","Linked")
    if r.last.is_empty():
        var title:=sheet.get_node("FirstHand") as Label
        var tip:=sheet.get_node("HandHint") as Label
        if result.is_empty():
            title.text=say("选一到五张牌","Choose up to five cards")
            tip.text=say("往上拖出牌，没出的留在手里","Drag up to play. Keep the rest in hand.")
        else:
            var left:int=model.target()-r.score-result.score
            title.text=say("还差 %d 分","%d points short")%left if left>0 else say("这一手能过关","This hand clears the round")
            tip.text=say("上拖或按 P 出牌","Drag up or press P to play") if left<=0 else say("没选中的牌留给下一手","Unselected cards stay in your hand")
    P.fit(how,36)
    status.text=error
    if status.text.is_empty() and r.last_suit>=0:
        var suit_name:String=Cards.caption(int(r.last_suit)*13,en).get_slice(" ",0)
        status.text=say("首张出%s，连邮加倍率","Lead with %s for a linked hand")%suit_name
    if status.text.is_empty() and r.stamps.size()>0:
        var key:String=r.stamps.back()
        status.text=Rules.STAMPS[key][int(en)]+"   "+Rules.STAMPS[key][int(en)+2]

func _remember_positions()->void:
    kept_at.clear()
    for id in cards:
        if is_instance_valid(cards[id]):kept_at[id]=cards[id].position
    dealt=true

func _sort()->void:
    _remember_positions()
    by_suit=not by_suit
    build()

func _clear()->void:
    error=""
    selected.clear()
    _update()

func _save(action:Callable,cue:String)->bool:
    var j=game.campaign.journey
    var before:=model.run.duplicate(true)
    var old:Variant=j.state.get("stamp_run")
    if not action.call():return false
    j.state.stamp_run=model.run.duplicate(true)
    if not j.save():
        if old==null:j.state.erase("stamp_run")
        else:j.state.stamp_run=old
        model.restore(before)
        error=say("没能保存，手牌还在。","Couldn’t save. Your hand is unchanged.")
        status.text=error
        return false
    game.sound.play(cue,-6)
    error=""
    selected.clear()
    chosen=-1
    double=false
    return true

func _use(swap:bool)->void:
    if selected.is_empty() or locked:return
    var held:=selected.duplicate()
    if not _save(model.use.bind(held,swap),"letter_slide" if swap else "letter_postage"):return
    _remember_positions()
    if model.run.phase!="play":
        kept_at.clear()
        dealt=false
    build(false,not swap)
    if not swap and not quiet:
        var number:=sheet.find_child("RoundPoints",true,false) as Label
        if number:
            number.pivot_offset=number.size*.5
            var pop:=number.create_tween().set_trans(Tween.TRANS_SINE)
            pop.tween_property(number,"scale",Vector2.ONE*1.13,.12)
            pop.tween_property(number,"scale",Vector2.ONE,.16)

func _guide()->void:
    help=not help
    build()

func _guide_sheet()->void:
    var page:=P.paper(sheet,Rect2(395,98,1087,713),.012)
    _label(page,say("牌型","Hands"),Rect2(46,22,381,60),38,TEAL,false)
    _label(page,say("底分 × 倍率","Base × mult."),Rect2(376,27,185,48),23,DARK)
    for i in Rules.TYPES.size():
        var kind:=8-i
        var item:Array=Rules.TYPES[kind]
        var line:=float(85+55*i)
        _label(page,item[int(en)],Rect2(47,line,280,53),26,DARK,false)
        _label(page,"%d × %d"%[item[2],item[3]],Rect2(367,line,197,52),25,RED)
        P.paint(page,Rect2(46,line+52,501,1),Color("93623d3d"))
    _label(page,say("每手最多五张，只算最高牌型。\n成牌的点数加进底分，再乘倍率。\nA 算 11 点，J、Q、K 算 10 点。\nA 可接 2，也可接 K。","Play up to five. Only the best hand scores. Add its cards to the base, then multiply. Aces score 11 and can be high or low. Face cards score 10."),Rect2(598,51,439,240),24,DARK,false)
    _label(page,say("连邮","Linked hands"),Rect2(598,289,439,52),30,TEAL,false)
    _label(page,say("首张和上一手末张花色相同，加 1 倍率。按照点牌的顺序出牌。","Start with the suit you ended on for +1 mult. Cards play in the order you pick them."),Rect2(598,346,439,148),24,DARK,false)
    _label(page,say("1–9 选牌    P 出牌    D 换牌    S 排序","1–9 Pick    P Play    D Discard    S Sort"),Rect2(35,602,1014,62),25,TEAL)

func _rewards()->void:
    var r:=model.run
    if error.is_empty():status.text=_line(r.last_score)
    _label(sheet,say("邮票挑一枚，带到下一轮","Pick a stamp for the rounds ahead"),Rect2(373,74,1130,70),36)
    for i in r.offers.size():
        var k:String=r.offers[i]
        var offer:=P.paper(sheet,Rect2(395+380*i,176,324,344),[-.04,.014,.048][i])
        Cards.mount_stamp(offer,k,Rect2(82,22,161,119))
        _label(offer,Rules.STAMPS[k][int(en)+2],Rect2(14,137,296,110),24,DARK)
        _action(offer,"PickStamp"+str(i),Rules.STAMPS[k][int(en)],Rect2(27,249,270,67),_next.bind(k),true)
    _label(sheet,say("还可以挑一张余牌，换掉或加印","Optional · remove or copy a remaining card"),Rect2(361,546,1156,61),26)
    for i in r.hand.size():
        var id:int=r.hand[i]
        var b:=Cards.face(sheet,id,Rect2(412+97*i,653-int(chosen==id)*33,112,152),"Change"+str(i),en,true,chosen==id)
        b.pressed.connect(_edit_card.bind(id))
    if chosen>=0:
        _action(sheet,"RemoveCard",say("移出牌组","Remove"),Rect2(1316,616,199,72),_edit_mode.bind(false),not double)
        _action(sheet,"CopyCard",say("加印一张","Copy"),Rect2(1316,714,199,72),_edit_mode.bind(true),double)
    else:_label(sheet,say("原样保留","Keep deck"),Rect2(1294,662,248,62),26)

func _edit_card(id:int)->void:
    chosen=-1 if chosen==id else id
    build()

func _edit_mode(duplicate_it:bool)->void:
    double=duplicate_it
    build()

func _next(stamp:String)->void:
    if _save(model.choose.bind(stamp,chosen,double),"letter_postage"):build(true)

func _result()->void:
    if error.is_empty():status.text=_line(model.run.last_score)
    _label(sheet,say("五轮都送到了","All five rounds delivered") if model.run.phase=="won" else say("还差 %d 分","%d points short")%(model.target()-int(model.run.score)),Rect2(416,161,1040,112),52)
    _label(sheet,say("累计 %d 分","%d total points")%int(model.run.total),Rect2(416,305,1040,66),31,GOLD)
    _action(sheet,"DealAgain",say("洗牌再来","Shuffle and deal"),Rect2(750,512,347,87),_again,true)
    _action(sheet,"LeaveCards",say("回棋摊","Back to the stall"),Rect2(760,638,327,62),game._dismiss_modal.bind(true))

func _fresh()->bool:
    model.start()
    return true

func _again()->void:
    if _save(_fresh,"letter_slide"):build(true)

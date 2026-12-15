extends Control
## A little memory game in the clear margin of the folded map. Each print
## belongs to a completed stop, not to a proposed address or an unopened letter.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Trail = preload("res://scripts/campaign/letter_trail.gd")
const Motif = preload("res://scripts/campaign/postal_motif.gd")
const RUST := Color("a44d37")
const INK := Color("345d57")
const LABELS := {
    "mayor:1":["值班台","Duty desk"],"offer:1":["红传单","Red flyer"],
    "returned_mayor:1":["退信","Returned"],"cat_letter:1":["猫毛","Cat fur"],
    "food_application:1":["菜单角","Menu"],
    "war_letter:2":["旧门牌","Old door"],"cici_forward:2":["新门牌","New door"],
    "blank:1":["环镇线","Town Loop"],"anonymous:1":["望远镜","Spyglass"],
    "anonymous:2":["预留餐","Takeout"],"anonymous:3":["蓝桌布","Blue cloth"],
    "old_quarrel:1":["旧邮戳","Old ink"],"visible:1":["申请表","Sign-up"],
    "solmere:1":["第一站","First stop"],"rae:1":["节目单","Playbill"],
    "music_home:2":["音乐卡","Song card"]
}
# A second, visual clue follows a miss. The location sound is never required.
const HINT := {
    "community_center":["南星值班的地方","Star South’s desk"],
    "residential":["海边那排房子","Homes by the sea"],
    "market":["一排小摊","Rows of stalls"],
    "chess_stall":["树下的棋盘","A board in the shade"],
    "bus_stop":["等车的长椅","A bench by the road"],
    "lookout":["栏杆边看星星","Stars by the railing"],
    "food_truck":["有轮子的厨房","Kitchen on wheels"],
    "record_store":["一排唱片","Rows of records"],
    "tarot_shop":["洗牌的声音","Shuffling cards"]
}

# Anne's recollections, available only after reaching the corresponding stop.
const MEMORY := {
    "mayor:1":["收信的居然是条狗！","A letter for a dog!"],
    "offer:1":["那张传单垫了桌脚。","The flyer fixed a wobbly table."],
    "returned_mayor:1":["南星又把信叼回来了。","Back it came in his mouth."],
    "cat_letter:1":["年糕的爪印。","A paw in the wax."],
    "food_application:1":["Siri，等等我！","Wait up, Siri!"],
    "war_letter:2":["Arthur 接过了信。","Arthur took it."],
    "cici_forward:2":["这回门牌对了。","Right door at last."],
    "blank:1":["是给尘缘的。","For Chenyuan."],
    "anonymous:1":["电池盖掉在缝里了。","A battery cap in the crack."],
    "anonymous:2":["饭在最下面一层。","A meal on the bottom shelf."],
    "anonymous:3":["我认得那块蓝布。","I recognised the blue cloth."],
    "old_quarrel:1":["那封信，闹闹还记得。","Naonao remembered."],
    "visible:1":["报的是音乐交流。","Music exchange."],
    "solmere:1":["这封信，全镇一起读。","One letter for the whole town."],
    "rae:1":["是给 Rae 的。","This one’s for Rae."],
    "music_home:2":["怪兽吼完还得歇口气。","One roar, then a breather."]
}
const SHORT := {"residential":"the flats","community_center":"the center","chess_stall":"the chess stall",
    "record_store":"the record shop","market":"the market","tarot_shop":"the tarot shop",
    "lookout":"the lookout","statue":"the fountain","food_truck":"the truck","grocery":"the grocer",
    "bus_stop":"the bus stop","post_office":"the post office","bookstore":"the bookshop"}

var map:Control
var host
var pages:Dictionary={}
var day:int
var en:int
var slip:Control
var clue:Label
var title:Button
var picked:=""
var solved:Dictionary={}
var dragging:=false
var retrying:=false
var result:String
var press:Tween
var amount:=0.0
var failed:Dictionary={}
var voice:Trail.LandmarkVoice
var backing:Control

static func earned(journey)->Dictionary:
    var book:={}
    var dates:Dictionary={}
    # A carried letter may be delivered later than its chapter, even in free play.
    for day_key:String in journey.state.get("task_marks",{}):
        for mark:String in journey.state.task_marks[day_key]:
            if mark.begins_with("step:"):dates[mark.trim_prefix("step:")]=int(day_key)
    for token:String in LABELS:
        var id:=token.get_slice(":",0)
        var index:=token.get_slice(":",1)
        var progress:Dictionary=journey.state.events.get(id,{})
        if not progress.get("choices",{}).has(index):continue
        var event:Dictionary=journey.event(id)
        var day_number:int=dates.get(token,int(event.day))
        if day_number>int(journey.state.day) or day_number<int(event.day):continue
        var step:Dictionary=event.steps[int(index)]
        var answer:Dictionary=progress.choices[index]
        if step.kind=="sort" and answer.get("choice","")!=step.correct:continue
        if step.kind=="talk" and not answer.get("heard",false):continue
        var place:String=step.place
        if token=="anonymous:3" and day_number!=3:place="tarot_shop"
        if not Trail.SOUNDS.has(place):continue
        if not book.has(day_number):book[day_number]={}
        book[day_number][token]={"place":place,"guess":progress.get("work",{}).get(index,{}).get("hypothesis",""),
            "undated":token=="anonymous:3" and not dates.has(token) and int(journey.state.day)>3}
    book.sort()
    return book

func install(chart:Control)->void:
    map=chart
    host=map._host()
    pages=earned(host.campaign.journey)
    if pages.is_empty():
        queue_free()
        return
    name="RoundImprints"
    en=int(host.preferences.values.language=="en")
    mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(self,map.get_parent(),Rect2(0,0,1600,900))
    map.connect("draw_route_ink",_draw_impressions)
    voice=Trail.LandmarkVoice.new()
    add_child(voice)
    voice.bus=host.sound.SFX_BUS
    day=pages.keys().back()
    _turn()
    # The name labels are created by the map after the buildings.
    _bind_drops.call_deferred()

func _bind_drops()->void:
    if not is_inside_tree():return
    for target in map.get_children():
        if target is Button:
            target.set_drag_forwarding(Callable(),_can_drop,_drop.bind(target))

func _can_drop(_pos:Vector2,data:Variant)->bool:
    return dragging and data==self and not picked.is_empty()

func _destination(target:Button)->String:
    if target==map._name_hit:target=map._caption_target
    if target!=null and str(target.name).begins_with("Pet_"):target=map._hotspot_at(target.get_global_rect().get_center())
    if target==map._postal_hit:return "post_office"
    if target==null:return ""
    return String(target.name).trim_prefix("Map_")

func _drop(_pos:Vector2,_data:Variant,target:Button)->void:
    dragging=false
    choose(_destination(target))

func _turn()->void:
    if slip!=null:
        day=pages.keys()[(pages.keys().find(day)+1)%pages.size()]
        _reset()
        remove_child(backing)
        backing.queue_free()
        host.sound.play("sheet_turn")
    var stamps:Dictionary=pages[day]
    var height:=227+ceilf(stamps.size()/2.0)*104
    backing=UI.paper_leaf(self,Rect2(22,415-height*.5,244,height+4),Color("c69e71"))
    backing.name="PostmarkStack"
    slip=UI.paper_leaf(backing,Rect2(2,-7,240,height))
    var rule:=Control.new()
    UI.place(rule,slip,Rect2(Vector2.ZERO,slip.size))
    rule.mouse_filter=MOUSE_FILTER_IGNORE
    rule.draw.connect(func():
        for y:float in [72.0,height-137.0]:
            rule.draw_dashed_line(Vector2(18,y),Vector2(222,y),Color("aa80559c"),1.5,6)
        )
    slip.name="StampBook"
    var heading:String=host._tr("第 %d 天","Day %d")%day
    if pages.size()>1:
        title=UI.ink_action(slip,heading+"  ›",Rect2(18,14,204,58),_turn)
        title.name="TurnPostmarks"
        title.accessibility_name=heading+host._tr("，翻页",", turn page")
        title.add_theme_font_size_override("font_size",25)
        if is_node_ready() and not map._focused_destination:title.grab_focus()
    else:_label(heading,Rect2(8,14,224,58),25)
    var i:=0
    for key:String in stamps:
        var button:=UI.ink_action(slip,"",Rect2(14+106*(i%2),80+104*floori(i/2.0),106,100),_pick.bind(key))
        if stamps.size()%2==1 and i==stamps.size()-1:button.position.x=67
        button.name="Print_"+key.replace(":","_")
        button.accessibility_name=LABELS[key][en]
        button.mouse_default_cursor_shape=CURSOR_DRAG
        button.set_drag_forwarding(_drag.bind(key),Callable(),Callable())
        button.draw.connect(_draw_stamp.bind(button,key))
        button.mouse_entered.connect(button.queue_redraw)
        button.mouse_exited.connect(button.queue_redraw)
        var word:=UI.label(button,"",Rect2(1,65,104,33),19,INK)
        word.name=button.name+"_Name"
        word.autowrap_mode=TextServer.AUTOWRAP_OFF
        word.add_theme_font_override("font",UI.ACTION_FONT)
        word.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        word.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        word.text=LABELS[key][en]
        word.size=Vector2(104,33)
        i+=1
    clue=_label("",Rect2(12,height-132,216,115),21)
    clue.name="StampClue"
    clue.add_theme_constant_override("line_spacing",-4)
    clue.add_theme_font_size_override("font_size",20 if en else 21)
    _prompt()

func _label(words:String,rect:Rect2,points:int)->Label:
    var label:=UI.label(slip,"",rect,points,INK)
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font",UI.ACTION_FONT)
    label.text=words
    label.size=rect.size
    return label

func _prompt()->void:
    clue.text=host._tr("记得是哪儿吗？\n把戳盖上去。","Stamp the place\nyou visited.")

func _draw_stamp(button:Button,key:String)->void:
    var center:=Vector2(53,34)
    var color:=RUST if key==picked or solved.has(key) else INK
    var radius:=1.06 if button.is_hovered() or key==picked else .94
    Motif.print_mark(button,center,Trail.TRACE[key],color,radius,-.11 if button.position.x<70 else .08)
    if key==picked:button.draw_arc(center,33,0,TAU,56,color,2.0,true)
    if solved.has(key):
        for i in 3:
            var pos:=Vector2(65,45+i*5)
            button.draw_line(pos,pos+Vector2(28,-6),color,2.2,true)

func _pick(key:String)->void:
    if host.busy or dragging:return
    if picked==key and not retrying:
        _reset()
        return
    result=""
    retrying=false
    picked=key
    _redraw()
    var place:String=pages[day][key].place
    # A place can feature twice in succession. Let players hear its clue
    # again without waiting out the street's ambient bark/tram cooldown.
    voice.finish()
    voice.sample(host.sound,place,0.0)
    voice.sample(host.sound,place,.2)
    clue.text=host._tr("「%s」\n那天去了哪儿？","%s\nWhere did we go?")%LABELS[key][en]
    if failed.has(key):clue.text=_hint(place)
    _fit_ink()

func _drag(_at:Vector2,key:String)->Variant:
    if host.busy:return null
    if picked!=key or retrying:_pick(key)
    dragging=true
    var preview:=Control.new()
    preview.mouse_filter=MOUSE_FILTER_IGNORE
    preview.draw.connect(func():
        preview.draw_circle(Vector2.ZERO,32,Color("f3e4c8db"),true,-1,true)
        Motif.print_mark(preview,Vector2.ZERO,Trail.TRACE[key],RUST,1.03,-.11))
    set_drag_preview(preview)
    return self

func _hint(place:String)->String:
    return HINT[place][en] if HINT.has(place) else map.DESTINATION_NAMES[place][en]

func choose(place:String)->bool:
    if picked.is_empty():return false
    var key:=picked
    voice.finish()
    var stop:Dictionary=pages[day][key]
    # Very old saves omit the weekday. Either of her two tables is fair.
    var possible:bool=stop.undated and place=="tarot_shop"
    if place!=stop.place and not possible:
        # The next press still belongs to this stamp. A second try must
        # never walk Anne out of the map. Re-lifting replays the sound.
        retrying=true
        failed[key]=true
        host.sound.play("letter_return",-4.0)
        clue.text=host._tr("再想想……\n","Try again…\n")+_hint(stop.place)
    else:
        picked=""
        retrying=false
        solved[key]=place
        result=key
        host.sound.play("stamp")
        var where:String=map.DESTINATION_NAMES[place][en]
        var guess:String=stop.guess
        clue.text=MEMORY[key][en]
        if guess==place:
            clue.text=host._tr("圈对了！","Right on the mark!")+"\n"+clue.text
        elif map.DESTINATION_NAMES.has(guess):
            if en:clue.text="I guessed %s.\nIt was %s."%[SHORT[guess],SHORT[place]]
            else:clue.text="先圈了%s\n后来去了%s"%[map.DESTINATION_NAMES[guess][0],where]
        if press:press.kill()
        amount=0
        press=create_tween()
        press.tween_method(_press,0.0,1.0,.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    _fit_ink()
    _redraw()
    return true

func _fit_ink()->void:
    for size_pt in range(20 if en else 21,16,-1):
        clue.add_theme_font_size_override("font_size",size_pt)
        if clue.get_minimum_size().y<=108:break
    clue.size=Vector2(216,115)

func _press(t:float)->void:
    amount=t
    map.queue_redraw()

# Keep an impression on each place in the order the player recalled it.
# Two letters can visit the same desk. Fan their marks instead of covering one.
func _draw_impressions()->void:
    if pages.is_empty() or not pages.has(day):return
    var groups:Dictionary={}
    for key:String in solved:
        if not pages[day].has(key):continue
        var place:String=solved[key]
        if not groups.has(place):groups[place]=[]
        groups[place].append(key)
    var last:=Vector2.ZERO
    var anchors:Dictionary={}
    for place:String in groups:
        var roof:=map.get_node("Map_"+place) as Button
        var center:=roof.position+roof.size*Vector2(.65,.82)
        if place=="lookout":center.x-=roof.size.x*.38
        anchors[place]=center
        if last!=Vector2.ZERO:
            _draw_trail(last,center)
        last=center
    for place:String in groups:
        var center:Vector2=anchors[place]
        var count:int=groups[place].size()
        for i in count:
            var point:=center+Vector2((i-(count-1)*.5)*40,4*(i%2))
            var key:String=groups[place][i]
            var scale_mark:=.82 if count>1 else .94
            if key==result:scale_mark*=1.0+.32*(1.0-amount)
            map.draw_circle(point+Vector2(1,3),32*scale_mark,Color("58351755"),true,-1,true)
            map.draw_circle(point,32*scale_mark,Color("f6e5c4"),true,-1,true)
            Motif.print_mark(map,point,Trail.TRACE[key],RUST,scale_mark,-.16+.24*(i%2))

func _draw_trail(a:Vector2,b:Vector2)->void:
    var middle:=(a+b)*.5+Vector2(0,minf(76,a.distance_to(b)*.18))
    var n:=maxi(1,roundi(a.distance_to(b)/16.0))
    for i in range(1,n):
        var t:=float(i)/n
        var dot:=a.lerp(middle,t).lerp(middle.lerp(b,t),t)
        map.draw_circle(dot,3.6,Color("f8e5bdc4"),true,-1,true)
        map.draw_circle(dot,2.3,RUST,true,-1,true)

func _redraw()->void:
    for child in slip.get_children():
        if child is Button:child.queue_redraw()
    map.queue_redraw()

func _reset()->void:
    voice.finish()
    picked=""
    dragging=false
    retrying=false
    result=""
    _redraw()
    _prompt()

func _input(event:InputEvent)->void:
    if picked.is_empty():return
    if not dragging and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        if not slip.get_global_rect().has_point(event.position) and not map._hotspot_at(event.position):
            _reset()
            return
    if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
        if dragging and get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
        _reset()
        get_viewport().set_input_as_handled()

func _notification(what:int)->void:
    if what==NOTIFICATION_DRAG_END and dragging:
        _reset()
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and not picked.is_empty():
        if dragging and get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
        _reset()

extends Control
## The forwarding stub and the inventory slip stay on the table
## so that a player can check a decision against the evidence before filing it.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const HAND = preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const Props = preload("res://scripts/campaign/desk_props.gd")
const INK := Color("4f413c")
const PENCIL := Color("885645")
const Transfer = preload("res://scripts/campaign/postal_object_transfer.gd")
const Rules = preload("res://scripts/campaign/postal_reconciliation_rules.gd")
signal revised(changes: Dictionary, cue: String, focus_name: String)
signal forwarding_label_applied
var en: bool
var draft: Dictionary

func tr2(zh: String, english: String) -> String:
    return english if en else zh

func configure(job: String, state: Dictionary, english: bool) -> void:
    draft = state
    en = english
    if job == "forward":_forward()
    else:_inventory()

static func ink(parent: Control, words: String, box: Rect2, px := 21, tint := INK) -> Label:
    var line := Label.new()
    line.mouse_filter = MOUSE_FILTER_IGNORE
    line.clip_text = true
    line.add_theme_color_override("font_color",tint)
    line.add_theme_font_size_override("font_size",px)
    line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    line.add_theme_font_override("font",HAND)
    line.add_theme_constant_override("line_spacing",0)
    UI.place(line,parent,box)
    line.text = words
    line.size = box.size
    return line

static func sheet(parent: Control, box: Rect2, tint := Color.WHITE, trimmed := false) -> Control:
    var stock := NinePatchRect.new()
    stock.texture = Art.texture("grandmother_sheet")
    stock.region_rect = Rect2(448,235,513,710) if trimmed else Rect2(317,93,880,1138)
    stock.set_patch_margin(SIDE_LEFT,11)
    stock.set_patch_margin(SIDE_RIGHT,11)
    stock.set_patch_margin(SIDE_TOP,12)
    stock.set_patch_margin(SIDE_BOTTOM,12)
    stock.self_modulate = UI.STOCK_TINT if tint==Color.WHITE else tint
    stock.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(stock,parent,box)
    return stock

func rule(parent: Control, points: PackedVector2Array, tint := Color("ad927c"), width := 1.5) -> void:
    var line := Line2D.new()
    line.points = points
    line.width = width
    line.default_color = tint
    line.antialiased = true
    parent.add_child(line)

func hit(parent: Control, id: String, label: String, box: Rect2, action: Callable, b: Button = null) -> Button:
    if b == null:b = Button.new()
    b.name = id
    b.flat = true
    b.accessibility_name = label
    b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    var hover := UI.ink_focus()
    for state in ["normal","pressed"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    for state in ["focus","hover"]:b.add_theme_stylebox_override(state,hover)
    UI.place(b,parent,box)
    b.pressed.connect(action)
    return b

# The original application stays alongside the routing register. Both
# questions on its last page are real, but neither is a booking or an enclosure.
func exchange_application(letter:Dictionary,step:Dictionary,english:bool,accept:Callable)->void:
    en=english
    var book:=sheet(self,Rect2(536,86,560,540))
    ink(book,tr2("社区中心　/　来信分送","Community Center   /   Incoming mail"),Rect2(40,27,478,45),22,PENCIL)
    ink(book,tr2("受理项目","Programme"),Rect2(40,82,465,32),19)
    rule(book,[Vector2(36,119),Vector2(520,119)],Color("ad927c"))
    var descriptions:=[
        tr2("登记录音日期","Recording date"),
        tr2("参加者报名 · 寄回通知","Applications · Reply by post"),
        tr2("随信附稿 · 转 Xanni","Enclosed lyrics · Forward to Xanni")]
    for i in step.options.size():
        var entry:Dictionary=step.options[i]
        var label:String=entry.label_en if en else entry.label
        var target:=Transfer.Destination.new()
        target.station=self
        var submit:=accept.bind(entry.id)
        hit(book,"Choice_"+entry.id,label+"   "+descriptions[i],Rect2(32,125+i*106,495,100),submit,target)
        target.received.connect(func(_source):submit.call())
        ink(target,"%02d"%(i+1),Rect2(13,11,46,36),22,PENCIL)
        ink(target,label,Rect2(70,10,417,39),26)
        ink(target,descriptions[i],Rect2(70,52,417,35),20,PENCIL)
        rule(target,[Vector2(4,102),Vector2(486,102)],Color("ad927c88"))

    var source:=Transfer.Source.new()
    source.station=self
    var face:=Control.new()
    face.name="Face"
    face.mouse_filter=MOUSE_FILTER_IGNORE
    var rect:=Mail.place_reading_sheet(face,letter.pull_sheet,Rect2(0,0,484,716))
    var pages:Array=letter.pages_en if en else letter.pages
    var words:=ink(face,"",rect.grow_individual(-33,-44,-33,-88),22)
    words.name="ApplicantText"
    words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    var turn:=ink(face,"",Rect2(rect.position.x+30,rect.end.y-75,rect.size.x-60,44),22,PENCIL)
    turn.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var show_page:=func(page:int):
        source.set_meta("page",page)
        words.text=pages[page]
        for px in range(24,17,-1):
            words.add_theme_font_size_override("font_size",px)
            if words.get_line_count()*words.get_line_height()<=words.size.y-8:break
        turn.text="‹    2 / 2" if page==1 else "1 / 2    ›"
        source.accessibility_name=tr2("翻页","Turn page")+"   "+turn.text+"   "+words.text
    hit(self,"ExchangeApplication","",rect,func():
        show_page.call(1-int(source.get_meta("page")))
        accept.call("turn"),source)
    UI.place(face,source,Rect2(-rect.position,Vector2(484,716)))
    show_page.call(1)


# The two check columns remain independent buttons. Only the printed part of
# each row accepts a pencil stroke. Its row numbers are display positions,
# not the stable register IDs used in saves.
class ForwardDates extends Control:
    signal marked(first: int, last: int)
    const STEP := 33
    const HEIGHT := 32
    var first := -1
    var last := -1
    var origin := Vector2.ZERO
    var dragging := false
    var hover := -1
    var filed_from := -1
    var filed_until := -1

    func _ready() -> void:
        mouse_default_cursor_shape = CURSOR_POINTING_HAND
        mouse_exited.connect(func():
            hover = -1
            queue_redraw())
        set_process_input(false)

    func _row(pos: Vector2) -> int:
        if not Rect2(Vector2.ZERO,size).has_point(pos) or fmod(pos.y,STEP) >= HEIGHT:
            return -1
        return floori(pos.y / STEP)

    func _cancel() -> void:
        first = -1
        last = -1
        dragging = false
        hover = -1
        set_process_input(false)
        queue_redraw()

    func _notification(what: int) -> void:
        if first >= 0 and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_MOUSE_EXIT]:
            _cancel()

    func _input(event: InputEvent) -> void:
        if first < 0:return
        if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed):
            _cancel()
            get_viewport().set_input_as_handled()

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseMotion:
            hover = _row(event.position)
            if first >= 0:
                # Crossing a thin ruled line is fine. Leaving the register is
                # a cancellation, even if the pointer comes back before release.
                if not Rect2(Vector2.ZERO,size).has_point(event.position):
                    _cancel()
                    return
                dragging = dragging or event.position.distance_to(origin) > 6.0
                last = hover
            queue_redraw()
            return
        if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:return
        accept_event()
        if event.canceled:
            _cancel()
            return
        var row := _row(event.position)
        if event.pressed:
            _cancel()
            if row < 0:return
            first = row
            last = row
            origin = event.position
            set_process_input(true)
            return
        if first < 0:return
        var start := first
        var moved:bool = dragging or event.position.distance_to(origin) > 6.0
        _cancel()
        if row < 0:return
        # Emit at most once. The owner saves both dates as a pair.
        if row != start and moved:marked.emit(start,row)
        elif row == start and not moved:marked.emit(start,-1)

    func _draw() -> void:
        var begin := first if first >= 0 else filed_from
        var end := last if first >= 0 else filed_until
        if hover >= 0:
            draw_rect(Rect2(0,hover*STEP,size.x,HEIGHT),Color("87573016"))
        if begin < 0 or end < 0 or begin == end:return
        var y1 := float(begin*STEP)+HEIGHT*.5
        var y2 := float(end*STEP)+HEIGHT*.5
        var pencil := Color("195647") if first >= 0 else Color("255749")
        draw_polyline(PackedVector2Array([Vector2(11,y1),Vector2(2,y1),Vector2(1,y2),Vector2(11,y2)]),pencil,2.5,true)
        draw_circle(Vector2(11,y1),2.0,pencil)

const POST_PENCIL := Color("653521")
const POST_INK := Color("35261e")

# Keep the page and its hit areas in place when moving either pencil mark.
var _date_ticks:Array[Label]=[]
var _dates:ForwardDates
var _ordered_rows:Array=[]

func refresh_dates()->void:
    var entry:=int(draft.get("entry",-1))
    var boundary:=int(draft.get("boundary",-1))
    _dates.filed_from=_ordered_rows.find(entry)
    _dates.filed_until=_ordered_rows.find(boundary)
    for row in _ordered_rows.size():
        for col in 2:
            var field:=_date_ticks[2*row+col]
            var tick:=row==(_dates.filed_from if col==0 else _dates.filed_until)
            var mark:=tr2("√","✓") if tick else "·"
            if field.text==mark:continue
            field.text=mark
            field.add_theme_color_override("font_color",Color("164b40") if tick else POST_PENCIL)
            field.add_theme_font_size_override("font_size",22 if tick else 20)
    _dates.queue_redraw()

func _forward() -> void:
    var peeled := bool(draft.get("peeled",false))
    var entry := int(draft.get("entry",-1))
    var door := int(draft.get("door",-1))
    var boundary := int(draft.get("boundary",-1))
    Mail.place(self,"ordinary_closed",Rect2(-16,27,550,330))
    var under := sheet(self,Rect2(60,182,323,134),Color("e2cbbd"),true)
    under.rotation = .026
    ink(under,tr2("地址欠详   /   门牌后补","Number missing   /   Number added"),Rect2(10,95,310,30),17)
    var stub := sheet(self,Rect2(61,165 if not peeled else 141,308,123),Color.WHITE,true)
    stub.rotation = -.082 if peeled else -.035
    rule(stub,[Vector2(285,1),Vector2(285,21),Vector2(306,21)],POST_PENCIL)
    ink(stub,tr2("平信   6 月 12 日重投","LETTER   ·   12 JUNE"),Rect2(17,7,276,35),19)
    ink(stub,tr2("迁址凭号   47","Move notice   ·   Ref. 47") if peeled else tr2("退回   住户迁出","RETURNED   ·   MOVED"),Rect2(17,45,270,30),22)
    ink(stub,tr2("折回标签角 ↶","Fold corner back ↶") if peeled else tr2("揭起退件签的一角 ↗","Lift the return label ↗"),Rect2(17,80,270,30),17,POST_PENCIL)
    hit(stub,"PeelStub",tr2("翻看标签背面","Turn the label"),Rect2(0,0,302,121),func():revised.emit({"peeled":not peeled,"stub_seen":true},"flip","PeelStub"))
    var book := UI.paper_leaf(self,Rect2(536,2,492,325))
    ink(book,tr2("迁址簿   ·   六月","Forwarding register   ·   June"),Rect2(24,10,444,36),25)
    var columns := [Rect2(10,49,55,30),Rect2(65,49,54,30),Rect2(119,49,91,30),Rect2(210,49,141,30),Rect2(351,49,65,30),Rect2(416,49,65,30)]
    var headings := [tr2("日期","Day"),tr2("凭号","Ref."),tr2("类别","Class"),tr2("河西路","Hexi Rd"),tr2("生效","From"),tr2("接替","Until")]
    for col in columns.size():
        ink(book,headings[col],columns[col],19,POST_PENCIL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rule(book,[Vector2(15,83),Vector2(477,83)],Color("ad927c99"))
    var chronological := range(Rules.REGISTER.size())
    chronological.sort_custom(func(a:int,b:int):return Rules.REGISTER[a][0]<Rules.REGISTER[b][0])
    for index in chronological.size():
        var i:int = chronological[index]
        var row: Array = Rules.REGISTER[i]
        var note := tr2("临河门","riverside") if row[3] == "river" else tr2("临巷门","lane side")
        var y := 84 + ForwardDates.STEP*index
        var scope := tr2("信函","Letters")
        if row[4]=="parcel":scope=tr2("包裹","Parcels")
        elif row[4]=="void":scope=tr2("已撤销","Void")
        var fields := ["%02d"%row[0],"%02d"%row[1],scope,"%d · %s"%[row[2],note]]
        var words := "  ".join(fields)
        var mark := tr2("√","✓")
        fields.append(mark if i==entry else "·")
        fields.append(mark if i==boundary else "·")
        for col in columns.size():
            var cell:Rect2=columns[col]
            cell.position.y=y
            cell.size.y=32
            var tick:bool=col>3 and fields[col]!="·"
            var tint:=Color("164b40") if tick else (POST_PENCIL if col>3 or row[4]=="void" else POST_INK)
            var field:=ink(book,fields[col],cell,22 if tick else 20,tint)
            if col>=4:_date_ticks.append(field)
            field.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            if not tick:
                var points:=20
                while points>17 and HAND.get_string_size(fields[col],HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>cell.size.x-4:
                    points-=1
                field.add_theme_font_size_override("font_size",points)
        if index<chronological.size()-1:
            rule(book,[Vector2(15,y+32),Vector2(477,y+32)],Color("ad927c55"),1)
        var row_name := "Register_"+str(i)
        var next_name := "Boundary_"+str(i)
        hit(book,row_name,tr2("选为投递时有效的记录：","Mark in effect at dispatch: ")+words,Rect2(351,y,65,32),func():revised.emit({"entry":i},"paper",row_name))
        hit(book,next_name,tr2("选为接替记录：","Mark the next change: ")+words,Rect2(416,y,65,32),func():revised.emit({"boundary":i},"paper",next_name))
    var dates := ForwardDates.new()
    _dates=dates
    _ordered_rows=chronological
    dates.name = "ForwardDates"
    dates.filed_from = chronological.find(entry)
    dates.filed_until = chronological.find(boundary)
    UI.place(dates,book,Rect2(9,84,342,chronological.size()*ForwardDates.STEP-1))
    dates.marked.connect(func(start:int,stop:int):
        var from_id := int(chronological[start])
        if stop >= 0:
            var until_id := int(chronological[stop])
            revised.emit({"entry":from_id,"boundary":until_id},"paper","Boundary_"+str(until_id))
        elif dates.filed_from >= 0 and dates.filed_until < 0:
            if start != dates.filed_from:revised.emit({"boundary":from_id},"paper","Boundary_"+str(from_id))
        elif start != dates.filed_from:
            revised.emit({"entry":from_id},"paper","Register_"+str(from_id)))
    var slip := UI.paper_leaf(self,Rect2(536,334,492,143))
    ink(slip,tr2("河西路门牌图","Hexi Road   ·   entrances"),Rect2(20,5,455,33),21)
    ink(slip,tr2("窄巷","Lane"),Rect2(18,56,66,43),17,POST_PENCIL)
    ink(slip,tr2("河岸","River"),Rect2(413,55,73,43),17,POST_PENCIL)
    for i in 2:
        var unit := i+1
        var x := 95 + 155*i
        rule(slip,[Vector2(x,104),Vector2(x,51),Vector2(x+111,51),Vector2(x+111,104)],POST_INK,2)
        var words := tr2("%d 单元","Unit %d") % unit
        if unit == door:
            var selected:=Panel.new()
            selected.mouse_filter=MOUSE_FILTER_IGNORE
            selected.add_theme_stylebox_override("panel",UI.ink_focus(Color("ad835033")))
            UI.place(selected,slip,Rect2(x+2,52,108,48))
        ink(slip,words,Rect2(x+18,58,98,42),20)
        var id := "Door_"+str(unit)
        hit(slip,id,words,Rect2(x-4,42,124,72),func():revised.emit({"door":unit},"paper",id))
    if draft.get("stub_seen",false) and entry >= 0 and boundary >= 0 and door in [1,2]:
        _label_transfer(slip)

func _label_transfer(slip: Control) -> void:
    var label := Transfer.Source.new()
    label.name = "ForwardingLabel"
    label.station = self
    label.flat = true
    label.accessibility_name = tr2("拿起拟贴的转寄签","Pick up the forwarding label")
    label.mouse_default_cursor_shape = Control.CURSOR_DRAG
    UI.place(label,slip,Rect2(141,105,220,33))
    var face := sheet(label,Rect2(Vector2.ZERO,label.size),Color("f0d8ac"),true)
    face.name = "Face"
    ink(face,tr2("转寄签","Forwarding label"),Rect2(14,0,184,32),17,PENCIL)
    var place := Transfer.Destination.new()
    place.name = "ForwardingLabelSeat"
    place.station = self
    place.focus_mode = Control.FOCUS_NONE
    place.flat = true
    place.mouse_filter = MOUSE_FILTER_PASS
    UI.place(place,self,Rect2(370,136,132,119))
    place.received.connect(func(_item:Transfer.Source):forwarding_label_applied.emit())
    place.draw.connect(func():
        if not place.get_viewport().gui_is_dragging():return
        var alpha := .83 if place.is_hovered() else .5
        place.draw_dashed_line(Vector2(6,108),Vector2(126,108),Color(1,.88,.65,alpha),2.0,9.0))
    label.picked.connect(place.queue_redraw)
    label.returned.connect(place.queue_redraw)
    place.mouse_entered.connect(place.queue_redraw)
    place.mouse_exited.connect(place.queue_redraw)

func forwarding_docket(title: String) -> void:
    var docket := UI.paper_leaf(self,Rect2(21,322,484,152),Color("ffedce"))
    ink(docket,title,Rect2(21,10,446,32),23)
    var instructions:=tr2("同号信函，从重投时生效的那行拖到下一条。\n也可分两次点选，再按门牌图选单元。","For the same ref., drag from the active letter\nentry to the next, or tap both. Pick a unit.")
    ink(docket,instructions,Rect2(21,47,450,64),19,Color("492f25")).name="ForwardingInstructions"
    rule(docket,[Vector2(21,114),Vector2(462,114)],Color("af8c6f62"))

static func carry_forwarding_label(face:Control,offset:Vector2,native_size:Vector2,ratio:float,decision:Dictionary,english:bool)->void:
    # Old submitted answers can precede the reconciliation board.
    var entry := int(decision.get("entry",2))
    if entry < 0 or entry >= Rules.REGISTER.size():return
    var door := int(decision.get("door",Rules.ENTRANCES[Rules.REGISTER[entry][3]]))
    var note := sheet(face,Rect2(offset+native_size*Vector2(.46,.49)*ratio,Vector2(205,62)),Color("f0d8ac"),true)
    note.name = "FiledForwardingLabel"
    note.rotation = -.026
    note.scale = Vector2.ONE*ratio
    ink(note,"转寄" if not english else "FORWARD",Rect2(9,2,183,23),15,PENCIL)
    var address := "%d Hexi Rd, Unit %d" if english else "河西路 %d 号，%d 单元"
    ink(note,address % [Rules.REGISTER[entry][2],door],Rect2(9,23,187,29),17)

func docket_return(state: Dictionary, english: bool) -> void:
    en = english
    draft = state
    var header:=UI.paper_leaf(self,Rect2(0,0,250,38),Color("edd8b5"))
    var title:=UI.paper_heading(header,tr2("退件归档签","Return docket"),Rect2(9,0,232,38),22)
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var selected := str(draft.get("return_disposition",""))
    var i := 0
    for key:String in Rules.RETURN_DISPOSITIONS:
        var words:String=Rules.RETURN_DISPOSITIONS[key][int(en)]
        var tag:=UI.paper_leaf(self,Rect2(0,45+i*50,250,43),Color("dce9d8") if key==selected else UI.STOCK_TINT)
        var id := "ReturnDisposition_"+key
        var label:=ink(tag,words,Rect2(29,1,215,41),22,Color("273e37"))
        label.name="FilingText_"+key
        var points:=22
        while points>18 and HAND.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>label.size.x:
            points-=1
        label.add_theme_font_size_override("font_size",points)
        if key==selected:
            rule(tag,[Vector2(7,23),Vector2(13,28),Vector2(23,15)],UI.ACTION_INK,3.0)
        hit(tag,id,words,Rect2(Vector2.ZERO,tag.size),func():revised.emit({"return_disposition":key},"paper",id))
        i += 1

# A card can land on either an empty space or another card. Only a
# completed drop changes the draft, so an outside release needs no undo.
class CardPlace extends Button:
    signal exchanged(source: int, destination: int)
    var board: Control
    var index: int
    var face: Control
    var moving := false
    var raised := false
    var lift: Tween

    func fit_card() -> void:
        # Move only the card. The two click targets retain their full size
        # even during a quick pass, a change of focus, or an aborted drag.
        for state in ["hover","focus"]:
            add_theme_stylebox_override(state,StyleBoxEmpty.new())
        mouse_entered.connect(_lift.bind(true))
        mouse_exited.connect(_lift.bind(false))
        focus_entered.connect(func():
            if get_viewport().gui_get_focus_owner()==self:_lift(true))
        focus_exited.connect(_lift.bind(false))

    func _lift(value:bool) -> void:
        if moving or value==raised or not is_instance_valid(face):return
        raised=value
        if lift:lift.kill()
        lift=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        var factor:=1.09 if raised else 1.0
        lift.tween_property(face,"scale",Vector2.ONE*factor,.10)

    func _get_drag_data(at: Vector2) -> Variant:
        if not is_instance_valid(face):return null
        if lift:lift.kill()
        face.scale=Vector2.ONE
        raised=false
        var preview := Control.new()
        preview.mouse_filter = MOUSE_FILTER_IGNORE
        var copy := face.duplicate(0) as Control
        preview.add_child(copy)
        copy.position -= at
        set_drag_preview(preview)
        moving = true
        face.visible = false
        return self

    func _can_drop_data(_at: Vector2, data: Variant) -> bool:
        return data is CardPlace and data != self and data.board == board and data.moving

    func _drop_data(at: Vector2, data: Variant) -> void:
        if _can_drop_data(at,data):
            exchanged.emit(data.index,index)

    func _notification(what: int) -> void:
        if what == NOTIFICATION_DRAG_END and moving:
            moving = false
            if is_instance_valid(face):face.visible = true

func _inventory() -> void:
    var art := TextureRect.new()
    art.texture = preload("res://assets/ui/inspection/bent_case.png")
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.mouse_filter = MOUSE_FILTER_IGNORE
    art.name="CrescentCase"
    UI.place(art,self,Rect2(-12,8,254,285))
    var band := sheet(self,Rect2(0,266,238,173),Color("efdbc7"))
    band.rotation = -.025
    ink(band,tr2("盒内清单","Packing slip"),Rect2(24,14,194,34),23)
    ink(band,tr2("圣杯、星币\n四至七各一张\n另 70 张已核。","Cups and coins\nOne each, 4 to 7\n70 others checked."),Rect2(24,49,194,98),19)
    var cards: Array = draft.cards
    var held := int(draft.get("held",-1))
    var gap := int(draft.get("gap",-1))
    for suit in 2:
        var paper := sheet(self,Rect2(249,8+suit*193,777,190),Color("ecdcbf"),true)
        ink(paper,tr2("杯","Cups") if suit == 0 else tr2("币","Coins"),Rect2(22,71,75,63),22)
        for col in 4:
            var index := suit*4+col
            var card := str(cards[index])
            var x := 102+col*166
            ink(paper,str(col+4),Rect2(x,10,126,28),20,INK).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            var box := Rect2(x,37,126,145)
            var place := CardPlace.new()
            place.board = self
            place.index = index
            place.exchanged.connect(_exchange)
            if card.is_empty():
                var corner:=box.position+Vector2(24,4)
                var opposite:=box.end-Vector2(24,4)
                rule(paper,[corner+Vector2(0,11),corner,corner+Vector2(10,0)])
                rule(paper,[opposite-Vector2(0,11),opposite,opposite-Vector2(10,0)])
                var indication:=ink(paper,tr2("缺件","Missing") if gap == index else "·",box,20,PENCIL)
                indication.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            else:
                var leaf := TextureRect.new()
                leaf.texture = Props.card(card)
                leaf.mouse_filter = MOUSE_FILTER_IGNORE
                leaf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                leaf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                leaf.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
                UI.place(leaf,paper,box)
                leaf.pivot_offset=box.size*.5
                leaf.rotation = -.045 if index == held else .011*(index%3-1)
                if index == held:leaf.position.y -= 7
                place.face = leaf
            var id := "CardSlot_"+str(index)
            var what := tr2("空位","empty") if card.is_empty() else (tr2("杯","Cups") if card.begins_with("c") else tr2("币","Coins"))+" "+card.substr(1)
            var slot_label := (tr2("杯","Cups") if suit==0 else tr2("币","Coins"))+" "+str(col+4)+" · "+what
            hit(paper,id,slot_label,box,func():_move_card(index),place)
            if place.face:
                place.face.reparent(place,false)
                place.face.position -= box.position
                place.fit_card()
                place.mouse_default_cursor_shape = CURSOR_DRAG
    var record := sheet(self,DOCKET,Color("f4e7cb"),true)
    record.name="CardDocket"
    var marked:=held<0 and gap>=0 and gap<cards.size() and str(cards[gap]).is_empty()
    var missing:=_card_prompt(held)
    if marked:
        missing=(tr2("杯","Cups") if gap<4 else tr2("币","Coins"))+"  "+str(gap%4+4)
    ink(record,tr2("缺牌","Missing card"),Rect2(21,9,150,48),22)
    ink(record,missing,Rect2(174,7,106 if marked else 410,45),21,PENCIL).name="MissingCardRecord"
    rule(record,[Vector2(168,54),Vector2(579,54)],Color("ad927c99"))
    rule(record,[Vector2(597,11),Vector2(597,59)],Color("ad927cb0"))

# The controller owns these controls across rebuilds. Reserve room beside
# the written rank so the action and the clerk's correction stay on the slip.
const DOCKET:=Rect2(251,402,772,70)
const SIGN:=Rect2(608,7,151,56)
const CORRECTION:=Rect2(283,7,298,46)
func place_docket_controls(surface:Control,notice:Label,finish:Button)->void:
    var ratio:=surface.scale
    var edge:=surface.position+DOCKET.position*ratio
    finish.position=edge+SIGN.position*ratio
    finish.size=SIGN.size*ratio
    finish.pivot_offset=finish.size*.5
    finish.add_theme_constant_override("outline_size",0)
    for state in ["font_color","font_focus_color"]:
        finish.add_theme_color_override(state,Color("265548"))
    for state in ["font_hover_color","font_hover_pressed_color","font_pressed_color"]:
        finish.add_theme_color_override(state,Color("8b402c"))
    finish.add_theme_color_override("font_disabled_color",Color("90795e"))
    finish.add_theme_stylebox_override("focus",UI.ink_focus(Color("86563638")))
    notice.position=edge+CORRECTION.position*ratio
    notice.size=CORRECTION.size*ratio
    notice.add_theme_font_override("font",HAND)
    notice.add_theme_font_size_override("font_size",22)
    notice.add_theme_color_override("font_color",Color("843624"))
    notice.add_theme_constant_override("outline_size",0)
    notice.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _card_prompt(held: int) -> String:
    if held>=0:return tr2("再点一格换位，点原牌放下。","Tap a slot, or tap again to cancel.")
    return tr2("按花色和点数排好，点空位。","Sort by suit and rank. Tap the gap.")

func show_selection(previous: int) -> void:
    var held := int(draft.get("held",-1))
    for i in [previous, held]:
        if i < 0:continue
        var place := find_child("CardSlot_"+str(i),true,false) as CardPlace
        if place == null or not is_instance_valid(place.face):continue
        place.face.position.y = -7 if i == held else 0
        place.face.rotation = -.045 if i == held else .011*(int(i)%3-1)
    var entry := find_child("MissingCardRecord",true,false) as Label
    entry.text = _card_prompt(held)

func _exchange(source: int, destination: int) -> void:
    var cards: Array = draft.cards.duplicate()
    if source==destination or str(cards[source]).is_empty():return
    var previous: String = cards[destination]
    cards[destination] = cards[source]
    cards[source] = previous
    revised.emit({"cards":cards,"gap":-1,"held":-1},"flip","CardSlot_"+str(destination))

func _move_card(slot: int) -> void:
    var cards: Array = draft.cards
    var held := int(draft.get("held",-1))
    var changes := {}
    if held >= 0 and held < cards.size() and not str(cards[held]).is_empty():
        if slot != held:
            _exchange(held,slot)
            return
        changes.held = -1
    elif str(cards[slot]).is_empty():
        changes.gap = -1 if int(draft.get("gap",-1)) == slot else slot
    else:
        changes.held = slot
        if int(draft.get("gap",-1)) >= 0:changes.gap = -1
    revised.emit(changes,"paper","CardSlot_"+str(slot))


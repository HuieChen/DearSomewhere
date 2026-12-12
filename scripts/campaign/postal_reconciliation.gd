extends Control
## Two work surfaces. The forwarding stub and the inventory slip stay on the table
## so that a player can check a decision against the evidence before filing it.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const HAND = preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const CASE_ART = preload("res://assets/ui/inspection/bent_case.png")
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
    stock.self_modulate = tint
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

func hit(parent: Control, id: String, label: String, box: Rect2, action: Callable) -> Button:
    var b := Button.new()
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
    rule(stub,[Vector2(285,1),Vector2(285,21),Vector2(306,21)],PENCIL)
    ink(stub,tr2("转递件   6 月 12 日重投","FORWARD   ·   12 JUNE"),Rect2(17,7,276,35),19)
    ink(stub,tr2("迁出登记   票尾 47","Move notice   ·   Ref. 47") if peeled else tr2("退回   住户迁出","RETURNED   ·   MOVED"),Rect2(17,45,270,30),22)
    ink(stub,tr2("折回标签角 ↶","Fold corner back ↶") if peeled else tr2("揭起退件签的一角 ↗","Lift the return label ↗"),Rect2(17,80,270,30),17,PENCIL)
    hit(stub,"PeelStub",tr2("翻看标签背面","Turn the label"),Rect2(0,0,302,121),func():revised.emit({"peeled":not peeled,"stub_seen":true},"flip","PeelStub"))
    var book := sheet(self,Rect2(536,2,492,325))
    ink(book,tr2("迁址簿   ·   六月","Forwarding register   ·   June"),Rect2(24,10,444,36),25)
    ink(book,tr2("从该日起生效       凭号        河西路投递口","Effective       Ref.       Hexi Road entrance"),Rect2(24,51,330,30),17,PENCIL)
    ink(book,tr2("生效","From"),Rect2(365,52,50,30),16,PENCIL)
    ink(book,tr2("接替","Until"),Rect2(424,52,54,30),16,PENCIL)
    var chronological := range(Rules.REGISTER.size())
    chronological.sort_custom(func(a:int,b:int):return Rules.REGISTER[a][0]<Rules.REGISTER[b][0])
    for index in chronological.size():
        var i:int = chronological[index]
        var row: Array = Rules.REGISTER[i]
        var note := tr2("临河门","riverside") if row[3] == "river" else tr2("临巷门","lane side")
        var y := 90 + 45*index
        var words := "%02d         %02d          %d  ·  %s" % [row[0],row[1],row[2],note]
        ink(book,words,Rect2(19,y,340,37),19)
        var row_name := "Register_"+str(i)
        var next_name := "Boundary_"+str(i)
        var mark := tr2("√","✓")
        ink(book,mark if i==entry else "·",Rect2(379,y,34,36),20,PENCIL)
        ink(book,mark if i==boundary else "·",Rect2(437,y,34,36),20,PENCIL)
        hit(book,row_name,tr2("选为投递时有效的记录：","Mark in effect at dispatch: ")+words,Rect2(9,y,406,42),func():revised.emit({"entry":i},"paper",row_name))
        hit(book,next_name,tr2("选为接替记录：","Mark the next change: ")+words,Rect2(418,y,65,42),func():revised.emit({"boundary":i},"paper",next_name))
    var slip := sheet(self,Rect2(536,334,492,143))
    ink(slip,tr2("河西路门牌图","Hexi Road   ·   entrances"),Rect2(20,5,455,33),21)
    ink(slip,tr2("窄巷","Lane"),Rect2(18,56,66,43),17,PENCIL)
    ink(slip,tr2("河岸","River"),Rect2(413,55,73,43),17,PENCIL)
    for i in 2:
        var unit := i+1
        var x := 95 + 155*i
        rule(slip,[Vector2(x,104),Vector2(x,51),Vector2(x+111,51),Vector2(x+111,104)],INK,2)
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
    var docket := sheet(self,Rect2(21,322,484,152),Color("ebd7bc"),true)
    ink(docket,title,Rect2(21,10,446,32),23)
    ink(docket,tr2("同一凭号，看重投那天的地址。\n把下一次改址的日期也圈出来。","Use the entry in effect on the dispatch date.\nMark the next change for the same reference."),Rect2(21,47,450,64),17,PENCIL)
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

func _inventory() -> void:
    var art := TextureRect.new()
    art.texture = CASE_ART
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(art,self,Rect2(-24,15,264,281))
    var band := sheet(self,Rect2(3,276,235,160),Color("efdbc7"))
    band.rotation = -.025
    ink(band,tr2("盒内清单","Packing slip"),Rect2(15,7,212,35),24)
    ink(band,tr2("杯、币各一套。\n4 至 7 各一张。\n其余已点齐。","Cups and coins.\nOne each, 4 to 7.\nRest checked."),Rect2(15,43,208,108),19)
    var cards: Array = draft.cards
    var held := int(draft.get("held",-1))
    var gap := int(draft.get("gap",-1))
    for suit in 2:
        var paper := sheet(self,Rect2(249,15+suit*188,777,176),Color("e6d4ae"))
        ink(paper,tr2("杯","Cups") if suit == 0 else tr2("币","Coins"),Rect2(15,51,77,63),23)
        for col in 4:
            var index := suit*4+col
            var card := str(cards[index])
            var x := 102+col*166
            ink(paper,str(col+4),Rect2(x+56,1,60,28),18,PENCIL)
            var box := Rect2(x,34,126,127)
            if card.is_empty():
                for offset: Vector2 in [Vector2(0,9),Vector2(115,118)]:
                    var a := box.position+offset
                    rule(paper,[a+Vector2(0,9),a,a+Vector2(10,0)])
                ink(paper,tr2("缺件","Missing") if gap == index else "·",Rect2(x+21,71,100,49),21,PENCIL)
            else:
                var leaf := sheet(paper,box,Color.WHITE,true)
                leaf.rotation = -.025 if index == held else .008*(index%3-1)
                if index == held:leaf.position.y -= 9
                rule(leaf,[Vector2(5,7),Vector2(121,7),Vector2(121,122),Vector2(5,122),Vector2(5,7)],Color("b6a486"),1.1)
                var numeral := int(card.substr(1))
                var copper := card.begins_with("m")
                ink(leaf,str(numeral),Rect2(12,2,41,33),23)
                ink(leaf,tr2("币","Coins") if copper else tr2("杯","Cups"),Rect2(66,3,58,28),16)
                for p in numeral:
                    var center := Vector2(40+(p%2)*45,46+floori(p/2.0)*17)
                    if copper:
                        var circle := PackedVector2Array()
                        for point in 17:circle.append(center+Vector2.from_angle(point*TAU/16)*6.5)
                        rule(leaf,circle,PENCIL,2)
                    else:
                        rule(leaf,[center+Vector2(-8,-4),center+Vector2(-5,3),center+Vector2(0,5),center+Vector2(5,3),center+Vector2(8,-4),center+Vector2(-8,-4)],INK,1.8)
                        rule(leaf,[center+Vector2(0,5),center+Vector2(0,9)],INK,1.8)
            var id := "CardSlot_"+str(index)
            var what := tr2("空位","empty") if card.is_empty() else (tr2("杯","Cups") if card.begins_with("c") else tr2("币","Coins"))+" "+card.substr(1)
            var slot_label := (tr2("杯","Cups") if suit==0 else tr2("币","Coins"))+" "+str(col+4)+" · "+what
            hit(paper,id,slot_label,box,func():_move_card(index))
    ink(self,tr2("点一张牌，再点它的位置。理好后，在缺牌的位置点一下。","Pick a card, then its place. When sorted, mark the empty space."),Rect2(257,393,752,78),21,Desk.INK)

func _move_card(slot: int) -> void:
    var cards: Array = draft.cards.duplicate()
    var held := int(draft.get("held",-1))
    var changes := {}
    if held >= 0 and held < cards.size() and not str(cards[held]).is_empty():
        if slot != held:
            var previous: String = cards[slot]
            cards[slot] = cards[held]
            cards[held] = previous
            changes.cards = cards
            changes.gap = -1
        changes.held = -1
    elif str(cards[slot]).is_empty():
        changes.gap = -1 if int(draft.get("gap",-1)) == slot else slot
    else:
        changes.held = slot
    revised.emit(changes,"flip" if changes.has("cards") else "paper","CardSlot_"+str(slot))


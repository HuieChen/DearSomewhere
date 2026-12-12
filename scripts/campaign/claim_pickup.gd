extends Control
## Reunite the three tags with the actual pieces. Only the bag commits the pickup.
const Book=preload("res://scripts/campaign/claim_book.gd")
const Carton=preload("res://scripts/campaign/claim_carton.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const OpenBag=preload("res://assets/authoring/backpack_20261205/mailbag_clear.png")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Shelves=[Rect2(1375,475,142,132),Rect2(1264,64,153,107),Rect2(1351,707,152,132)]
var paper:Control
var chosen:Transfer.Source
var bag:Transfer.Destination
var caption:Label
var entries:Array
var locale:int
var envelopes:bool

var register:Control
var order:Dictionary
var pieces:Array[Transfer.Source]=[]
var highlighted:int=-1
var pair:Array=[]
var lanes:Array=[]
var active_tag:=-1
var tabs:Array[Button]=[]
var face_tags:Array[Label]=[]
var clue_tags:Array[Label]=[]

func configure(owner_paper:Control,ledger:Control=null)->void:
    paper=owner_paper
    register=ledger
    envelopes=paper.event_id=="theo"
    order=paper.controller.journey.event(paper.event_id).steps[2]
    locale=1 if paper.controller.host.preferences.values.language=="en" else 0
    var index:Dictionary=paper.InspectionPages.data[("theo:1" if envelopes else "radio:1")].pages[0]
    entries=index.rows
    if register!=null and not envelopes:
        # A fourth carton belongs to another customer. Keep it out of the
        # authored :2 options, which are still needed by interrupted saves.
        order=order.duplicate(true)
        order.options.append({"id":"ea17"})
        entries=entries.duplicate(true)
        entries.append(["东 A–17　唱片","East A–17    Records","唱片该留在东区，等人来取。","The records stay in the east wing for collection."])
    mouse_filter=MOUSE_FILTER_IGNORE
    if register!=null:
        caption=register.ledger_margin
        caption.name="ClaimFeedback"
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.add_theme_font_size_override("font_size",20)
        var saved:Variant=paper.answer.get("ties",[])
        pair.resize(order.options.size())
        pair.fill("")
        lanes=range(pair.size())
        var previous:Variant=paper.answer.get("slots",[])
        if previous is Array:previous=previous.map(func(i):return int(i))
        if previous is Array and previous.size()==pair.size() and lanes.all(func(i):return i in previous):
            lanes=previous.duplicate()
        else:
            lanes.shuffle()
            paper.answer.slots=lanes.duplicate()
        if saved is Array and saved.size()==pair.size():
            for i in pair.size():
                if saved[i] in Book.LINK[paper.event_id] and saved[i] not in pair:pair[i]=saved[i]
        register.reading_row.connect(_locate_tag)
        register.comparison_tab.text=paper._tr("收起取件条","Fold slip")
        register.comparison_tab.pressed.connect(func():
            register.comparison_tab.text=paper._tr("收起取件条","Fold slip") if register.showing_reference else index.reference[locale])
    else:_legacy_slip(index)
    for i in order.options.size():_item(i)
    bag=Transfer.Destination.new()
    bag.name="PickupBag";bag.station=self
    _object_button(bag)
    bag.accessibility_name=paper._tr("把选中的邮件装进邮袋","Put the selected mail in the bag")
    var slot:=Rect2(778,581,236,249) if not envelopes else Rect2(1114,528,278,293)
    if register!=null:slot=Rect2(1135,572,263,276)
    UI.place(bag,self,slot)
    var art:=UI.texture(bag,"",Rect2(Vector2.ZERO,bag.size))
    art.texture=OpenBag
    art.mouse_filter=MOUSE_FILTER_IGNORE
    _lift_on_focus(bag,art)
    bag.pressed.connect(func():_put_away(chosen))
    bag.received.connect(_put_away)
    if register!=null:
        for index_row in pair.size():_row(index_row)
        _refresh()
        _idle_caption()

func _reveal(row:int)->void:
    if row==highlighted:return
    highlighted=row
    for piece in pieces:
        var active:bool=piece.get_meta("row")==row
        var face:Control=piece.get_node("Face")
        var prior:Tween=face.get_meta("sliding") if face.has_meta("sliding") else null
        if prior and prior.is_valid():prior.kill()
        var tween:=face.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        tween.tween_property(face,"position:y",-14.0 if active else 0.0,.13)
        face.set_meta("sliding",tween)

func _legacy_slip(index:Dictionary)->void:
    var note:=Mail.place_reading_sheet(self,Mail.COMMON_SHEET,Rect2(54,64,444,494))
    var origin:=note.position+Vector2(35,40)
    var width:=note.size.x-70
    _ink(self,index.reference[locale],Rect2(origin,Vector2(width,55)),25)
    _ink(self,index.reference[2+locale],Rect2(origin+Vector2(0,72),Vector2(width,155)),22)
    caption=_ink(self,"",Rect2(origin+Vector2(0,233),Vector2(width,130)),20)
    caption.name="ClaimFeedback"

func _ink(parent:Control,words:String,box:Rect2,points:int)->Label:
    var label:=UI.label(parent,words,box,points,Color("503d32"))
    label.mouse_filter=MOUSE_FILTER_IGNORE
    label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    return label

func _object_button(button:Button)->void:
    Desk.bare(button)
    button.set_meta("owns_interaction_feedback",true)
    button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func _lift_on_focus(button:Button,art:Control)->void:
    var rest:=art.position
    button.focus_entered.connect(func():art.position=rest+Vector2(0,-6);art.self_modulate=Color(1.12,1.12,1.12))
    button.focus_exited.connect(func():art.position=rest;art.self_modulate=Color.WHITE)

func _item(i:int)->void:
    var option:Dictionary=order.options[i]
    var source:=Transfer.Source.new();source.station=self
    source.name="Choice_"+str(option.id)
    source.set_meta("claim",option.id)
    var row:int=i if envelopes else [1,0,2,3][i]
    source.set_meta("row",row)
    source.accessibility_name=entries[row][locale]
    source.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    _object_button(source)
    var box:Rect2
    if register!=null:
        var slot:int=lanes[i]
        source.set_meta("slot",slot)
        var center:=Vector2(250+335*slot if envelopes else 179+262*slot,704)
        var extent:=Vector2(304,174) if envelopes else Vector2(230,189)
        box=Rect2(center-extent*.5,extent)
    else:
        box=[Rect2(562,122,365,212),Rect2(824,368,320,185),Rect2(460,525,348,196)][i] if envelopes else Shelves[i]
    pieces.append(source)
    UI.place(source,self,box)
    var face:=Control.new();face.name="Face";face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,source,Rect2(Vector2.ZERO,box.size))
    if register==null:_lift_on_focus(source,face)
    else:
        source.focus_entered.connect(_reveal.bind(row))
        source.mouse_entered.connect(_reveal.bind(row))
        source.mouse_exited.connect(func():
            if chosen==null and not source.has_focus() and highlighted==row:_reveal(-1))
    if envelopes:
        var art:=Mail.place(face,"ordinary_closed",Rect2(Vector2.ZERO,box.size))
        # The colour and name belong to the index. Preserve the original seal and creases.
        var ink:=ShaderMaterial.new()
        ink.shader=preload("res://scripts/campaign/claim_envelope.gdshader")
        ink.set_shader_parameter("paper_colour",Color("bbb9bb") if i==1 else Color("f2d99c"))
        art.get_child(0).material=ink
        if register!=null:
            _postmark(face,source,i)
        else:
            var stamp:=_ink(face,["Theo","↩","Théo"][i],Rect2(38,box.size.y*.68,box.size.x-76,42),21 if locale==0 else 19)
            stamp.add_theme_font_override("font",preload("res://scripts/campaign/envelope_trace.gd").HAND)
            stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    else:
        var parcel:=Carton.new()
        var wing:String=paper._tr("东区","East") if str(option.id).begins_with("e") else paper._tr("西区","West")
        var shelf:String=Book.RACK[option.id] if register!=null else ("A–17" if option.id=="wa17" else "B–17")
        var turned:bool=register==null or option.id in paper.answer.get("turned",[])
        parcel.setup(face,shelf,wing,Book.BANDS[option.id],turned)
        source.accessibility_description=paper._tr("横封条 %d 条","Tape bands · %d")%Book.BANDS[option.id]
        source.set_meta("wing",wing)
        source.set_meta("shelf",shelf)
        source.accessibility_name=shelf+" · "+(wing if turned else paper._tr("转过来","Turn the box"))
    if register!=null:
        var tag:=_ink(face,"",Rect2(69,-14,box.size.x-138,36),18)
        tag.name="ClaimTag"
        tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        tag.add_theme_stylebox_override("normal",UI.label_stock(Color("f9e6bf"),Vector2(3,1)))
        face_tags.append(tag)
    source.pressed.connect(func():
        if register!=null and active_tag>=0:
            _tie(active_tag,source)
            return
        if register!=null and not envelopes:
            var parcel=face.get_node("Parcel")
            parcel.turn()
            source.accessibility_name=str(source.get_meta("shelf"))+" · "+str(source.get_meta("wing"))
            var turned:Array=paper.answer.get("turned",[]).duplicate()
            if parcel.turned:
                if option.id not in turned:turned.append(option.id)
            else:turned.erase(option.id)
            paper.answer.turned=turned
        _select(source)
        if source.has_focus():
            if register!=null and "" in pair:tabs[pair.find("")].grab_focus()
            else:bag.grab_focus())
    source.picked.connect(_select.bind(source))
    source.returned.connect(func():
        chosen=null
        caption.text=""
        if register!=null:
            _reveal(-1)
            _idle_caption())

# Use scene nodes for the cancellation so the print travels with a drag preview.
func _postmark(face:Control,source:Transfer.Source,index:int)->void:
    var ring:=Node2D.new()
    ring.name="Postmark"
    ring.position=Vector2(86,119)
    ring.rotation=-.09
    face.add_child(ring)
    var colour:=Color("51342da8")
    var edge:=PackedVector2Array()
    for i in 49:edge.append(Vector2.from_angle(i*TAU/48)*38)
    _stroke(ring,edge,colour,2.0)
    for offset in ([0] if index==1 else [-5,5]):
        _stroke(ring,PackedVector2Array([Vector2(38,offset),Vector2(104,offset)]),colour,2.5)
    var port:String=[["···","···"],["北岸","North"],["南港","South"]][index][locale]
    var date:String=[["上周","last week"],["月初","early mo."],["···","···"]][index][locale]
    for i in 2:
        var text:=Label.new()
        text.mouse_filter=MOUSE_FILTER_IGNORE
        text.position=Vector2(-39,-26+23*i)
        text.size=Vector2(78,27)
        text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        text.add_theme_color_override("font_color",Color("41291f"))
        text.add_theme_font_override("font",preload("res://scripts/campaign/envelope_trace.gd").HAND)
        text.add_theme_font_size_override("font_size",18 if locale==0 else 15)
        text.text=port if i==0 else date
        ring.add_child(text)
    source.accessibility_name=port+" · "+date+paper._tr(" · 横线 %d 条"," · bars %d")%(1 if index==1 else 2)

func _stroke(parent:Node2D,path:PackedVector2Array,ink:Color,width:float)->void:
    var line:=Line2D.new()
    line.points=path
    line.default_color=ink
    line.width=width
    line.antialiased=true
    parent.add_child(line)

func _select(item:Transfer.Source)->void:
    chosen=item
    if register!=null:
        _reveal(int(item.get_meta("row")))
        _idle_caption()
    else:caption.text=entries[int(item.get_meta("row"))][locale]
    paper.notice.text=""
    paper.sound.play("paper")

func _put_away(item:Transfer.Source)->void:
    if not is_instance_valid(item) or paper.locked:return
    if register!=null:active_tag=-1
    var id:String=str(item.get_meta("claim"))
    if register!=null:
        var conflict:=Book.conflict(paper.event_id,pair,locale)
        if not conflict.is_empty():
            caption.text=conflict
            chosen=null
            return
    if id!=str(order.correct):
        caption.text=entries[int(item.get_meta("row"))][2+locale]
        chosen=null
        item.grab_focus()
        return
    if register!=null:
        var prior:Dictionary=paper.answer.duplicate(true)
        paper.answer.claim_piece=id
        paper.answer.seen=[0]
        paper._submit()
        if is_instance_valid(paper) and not paper.locked:
            paper.answer=prior
            caption.text=paper.notice.text
            paper.notice.text=""
    else:
        paper.answer.choice=id
        paper._submit()

func _row(i:int)->void:
    var row:=Transfer.Destination.new()
    row.station=self
    row.name="LedgerMatch%d"%i
    _object_button(row)
    var ink:Label=register.find_child("LedgerInk%d"%i,true,false)
    var r:=Rect2(ink.global_position-global_position,Vector2(620,56 if envelopes else 49))
    var base:=r.size.y-2.0
    UI.place(row,self,r)
    row.accessibility_name=ink.text
    row.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    row.draw.connect(func():
        var active:bool=row.is_hovered() or row.has_focus() or active_tag==i
        row.draw_line(Vector2(0,base),Vector2(615,base),Color("a06c41") if active else Color("cfad8266"),2 if active else 1,true))
    for sig:Signal in [row.focus_entered,row.focus_exited,row.mouse_entered,row.mouse_exited]:
        sig.connect(row.queue_redraw)
    row.received.connect(func(source):_tie(i,source))
    row.pressed.connect(func():
        if register.lens.visible:register._return_lens()
        if is_instance_valid(chosen):_tie(i,chosen)
        else:
            active_tag=i if active_tag!=i else -1
            _refresh()
            _idle_caption()
            if active_tag>=0:pieces[1].grab_focus())
    var mark:=_ink(row,"",Rect2(517,0,99,49),18)
    mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    clue_tags.append(mark)
    tabs.append(row)
    # Escape and L also put the pencil away, without pressing its button.
    register.pencil_mode_changed.connect(func(enabled:bool):
        row.mouse_filter=MOUSE_FILTER_IGNORE if enabled else MOUSE_FILTER_STOP
        row.focus_mode=FOCUS_NONE if enabled else FOCUS_ALL)

func _idle_caption()->void:
    if active_tag>=0:caption.text=paper._tr("哪一件？","Which piece?")
    elif "" not in pair:caption.text=paper._tr("替谁取的？把那件装进邮袋。","Which one did you come for? Put it in the mailbag.")
    elif envelopes:caption.text=paper._tr("把信拖到对应的登记行。","Drag each letter onto its entry.")
    else:caption.text=paper._tr("点箱子转面，拖到登记行配签。","Tap a box to turn it. Drag it onto its entry.")

func _locate_tag(i:int)->void:
    var id:String=pair[i]
    for piece in pieces:
        if piece.get_meta("claim")==id:
            _reveal(int(piece.get_meta("row")))
            return
    _reveal(-1)

func _tie(i:int,piece:Transfer.Source)->void:
    if paper.locked or piece not in pieces:return
    var next:=Book.move_pair(pair,i,piece.get_meta("claim"))
    if next.count("")==1 and next.count("")<pair.count(""):
        for id:String in Book.LINK[paper.event_id]:
            if id not in next:
                next[next.find("")]=id
                break
    var before:Dictionary=paper.answer.duplicate(true)
    paper.answer.slots=lanes.duplicate()
    paper.answer.ties=next
    if not paper._persist():
        paper.answer=before
        caption.text=paper.notice.text
        paper.notice.text=""
        return
    pair=next
    chosen=null
    active_tag=-1
    paper.sound.play("paper")
    _refresh()
    _idle_caption()
    _reveal(-1)
    piece.grab_focus()

func _refresh()->void:
    for index in pieces.size():
        var selected:int=pair.find(pieces[index].get_meta("claim"))
        var tag:=face_tags[index]
        tag.visible=selected!=-1
        if tag.visible:tag.text=Book.NAMES[paper.event_id][selected][locale]
    for i in tabs.size():
        tabs[i].queue_redraw()
        clue_tags[i].text=""
        for index in pieces.size():
            if pieces[index].get_meta("claim")==pair[i]:
                var col:int=pieces[index].get_meta("slot")
                clue_tags[i].text=[["左","Left"],["中","Middle"],["右","Right"]][col][locale] if envelopes else [["左","Left"],["左中","Mid-L"],["右中","Mid-R"],["右","Right"]][col][locale]
        tabs[i].accessibility_description=clue_tags[i].text

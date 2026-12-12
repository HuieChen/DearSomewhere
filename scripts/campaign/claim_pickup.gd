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
var pair:Array=Book.BLANK.duplicate()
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
    mouse_filter=MOUSE_FILTER_IGNORE
    if register!=null:
        caption=register.ledger_margin
        caption.name="ClaimFeedback"
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.add_theme_font_size_override("font_size",20)
        var saved:Variant=paper.answer.get("ties",[])
        if saved is Array and saved.size()==3:
            for i in 3:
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
        for index_row in 3:_row(index_row)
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
    var row:int=i if envelopes else [1,0,2][i]
    source.set_meta("row",row)
    source.accessibility_name=entries[row][locale]
    source.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    _object_button(source)
    var box:Rect2=[Rect2(562,122,365,212),Rect2(824,368,320,185),Rect2(460,525,348,196)][i] if envelopes else Shelves[i]
    if register!=null:
        var slot:int=([2,0,1] if envelopes else [1,2,0])[i]
        var center:=Vector2(250+335*slot,704)
        var extent:=Vector2(304,174) if envelopes else Vector2(230,189)
        box=Rect2(center-extent*.5,extent)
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
        var name_ink:String=["Theo","↩","Théo"][i]
        if register!=null:
            # A port and week survive on different pieces. The missing half
            # follows from the entries on the page, not from the seal colour.
            name_ink=[["…   上周","…   last week"],["北岸  月初","North · early mo."],["南港  …","South Harbour …"]][i][locale]
            source.accessibility_name=name_ink
        var stamp:=_ink(face,name_ink,Rect2(38,box.size.y*.68,box.size.x-76,42),21 if locale==0 else 19)
        stamp.add_theme_font_override("font",preload("res://scripts/campaign/envelope_trace.gd").HAND)
        stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    else:
        var parcel:=Carton.new()
        var wing:String=paper._tr("东区","East") if option.id=="eb17" else paper._tr("西区","West")
        var shelf:="A–17" if option.id=="wa17" else "B–17"
        var turned:bool=register==null or option.id in paper.answer.get("turned",[])
        parcel.setup(face,shelf,wing,i,turned)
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
    var r:=Rect2(ink.global_position-global_position,Vector2(620,56))
    UI.place(row,self,r)
    row.accessibility_name=ink.text
    row.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    row.draw.connect(func():
        var active:bool=row.is_hovered() or row.has_focus() or active_tag==i
        row.draw_line(Vector2(0,54),Vector2(615,54),Color("a06c41") if active else Color("cfad8266"),2 if active else 1,true))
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
                var col:=roundi((pieces[index].get_rect().get_center().x-250.0)/335.0)
                clue_tags[i].text=[["左","Left"],["中","Middle"],["右","Right"]][col][locale]
        tabs[i].accessibility_description=clue_tags[i].text

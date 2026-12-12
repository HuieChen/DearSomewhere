extends Control
## The previous inspection identifies a register entry. Take its actual item.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const OpenBag=preload("res://assets/authoring/backpack_20261205/mailbag_clear.png")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Office=preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const Shelves=[Rect2(1375,475,142,132),Rect2(1264,64,153,107),Rect2(1351,707,152,132)]
const ParcelOrigin:=Vector2(4733,77)
const ParcelOutline=[Vector2(0,27),Vector2(88,0),Vector2(168,30),Vector2(168,99),Vector2(0,138)]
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
        register.reading_row.connect(_reveal)
        # Bring the corresponding piece forward without an approval colour,
        # sound or correct-row hint. The player can drag straight to the bag.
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

func _reveal(row:int)->void:
    if row==highlighted:return
    highlighted=row
    for piece in pieces:
        var active:bool=piece.get_meta("row")==row
        var face:Control=piece.get_node("Face")
        var prior:Tween=face.get_meta("sliding",null)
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
        if register!=null:name_ink=["A    ","B    ","C    "][i]+name_ink
        _ink(face,name_ink,Rect2(44,box.size.y*.60,box.size.x-76,48),24)
    else:
        # Lift only the authored parcel. The cubby and neighbouring books stay in the room.
        var parcel:=Polygon2D.new()
        parcel.texture=Office
        var pixels:=PackedVector2Array()
        var vertices:=PackedVector2Array()
        for point:Vector2 in ParcelOutline:
            pixels.append(ParcelOrigin+point)
            vertices.append(point*box.size/Vector2(168,138))
        parcel.polygon=vertices
        parcel.uv=pixels
        face.add_child(parcel)
        var shelf_mark:=_ink(face,paper._localized(option,"label"),Rect2(0,box.size.y*.35,box.size.x,52),23 if register!=null else 18)
        shelf_mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        shelf_mark.add_theme_color_override("font_outline_color",Color("fae6c0"))
        shelf_mark.add_theme_constant_override("outline_size",3)
    source.pressed.connect(func():
        _select(source)
        if source.has_focus():bag.grab_focus())
    source.picked.connect(_select.bind(source))
    source.returned.connect(func():
        chosen=null
        caption.text=""
        if register!=null:_reveal(-1))

func _select(item:Transfer.Source)->void:
    chosen=item
    if register!=null:
        _reveal(int(item.get_meta("row")))
        caption.text=paper._tr("放进邮袋？","Into the mailbag?")
    else:caption.text=entries[int(item.get_meta("row"))][locale]
    paper.notice.text=""
    paper.sound.play("paper")

func _put_away(item:Transfer.Source)->void:
    if not is_instance_valid(item) or paper.locked:return
    var id:String=str(item.get_meta("claim"))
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

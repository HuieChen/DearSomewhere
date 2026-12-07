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

func configure(owner_paper:Control)->void:
    paper=owner_paper
    envelopes=paper.expected_token=="theo:2"
    locale=1 if paper.controller.host.preferences.values.language=="en" else 0
    var index:Dictionary=paper.InspectionPages.data[("theo:1" if envelopes else "radio:1")].pages[0]
    entries=index.rows
    mouse_filter=MOUSE_FILTER_IGNORE
    var note:=Mail.place_reading_sheet(self,Mail.COMMON_SHEET,Rect2(54,64,444,494))
    var origin:=note.position+Vector2(35,40)
    var width:=note.size.x-70
    _ink(self,index.reference[locale],Rect2(origin,Vector2(width,55)),25)
    _ink(self,index.reference[2+locale],Rect2(origin+Vector2(0,72),Vector2(width,155)),22)
    caption=_ink(self,"",Rect2(origin+Vector2(0,233),Vector2(width,130)),20)
    caption.name="ClaimFeedback"
    for i in paper.step.options.size():_item(i)
    bag=Transfer.Destination.new()
    bag.name="PickupBag";bag.station=self
    _object_button(bag)
    bag.accessibility_name=paper._tr("把选中的邮件装进邮袋","Put the selected mail in the bag")
    bag.tooltip_text=bag.accessibility_name
    UI.place(bag,self,Rect2(778,581,236,249) if not envelopes else Rect2(1114,528,278,293))
    var art:=UI.texture(bag,"",Rect2(Vector2.ZERO,bag.size))
    art.texture=OpenBag
    art.mouse_filter=MOUSE_FILTER_IGNORE
    _lift_on_focus(bag,art)
    bag.pressed.connect(func():_put_away(chosen))
    bag.received.connect(_put_away)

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
    var option:Dictionary=paper.step.options[i]
    var source:=Transfer.Source.new();source.station=self
    source.name="Choice_"+str(option.id)
    source.set_meta("claim",option.id)
    var row:int=i if envelopes else [1,0,2][i]
    source.set_meta("row",row)
    source.accessibility_name=entries[row][locale]
    source.tooltip_text=source.accessibility_name
    source.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    _object_button(source)
    var box:Rect2=[Rect2(562,122,365,212),Rect2(824,368,320,185),Rect2(460,525,348,196)][i] if envelopes else Shelves[i]
    UI.place(source,self,box)
    var face:=Control.new();face.name="Face";face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,source,Rect2(Vector2.ZERO,box.size))
    _lift_on_focus(source,face)
    if envelopes:
        var art:=Mail.place(face,"ordinary_closed",Rect2(Vector2.ZERO,box.size))
        # The colour and name belong to the index. Preserve the original seal and creases.
        var ink:=ShaderMaterial.new()
        ink.shader=preload("res://scripts/campaign/claim_envelope.gdshader")
        ink.set_shader_parameter("paper_colour",Color("bbb9bb") if i==1 else Color("f2d99c"))
        art.get_child(0).material=ink
        _ink(face,["Theo","↩","Théo"][i],Rect2(44,box.size.y*.62,box.size.x-76,48),24)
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
        var shelf_mark:=_ink(face,paper._localized(option,"label"),Rect2(0,box.size.y*.35,box.size.x,52),18)
        shelf_mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        shelf_mark.add_theme_color_override("font_outline_color",Color("fae6c0"))
        shelf_mark.add_theme_constant_override("outline_size",3)
    source.pressed.connect(func():
        _select(source)
        if source.has_focus():bag.grab_focus())
    source.picked.connect(_select.bind(source))
    source.returned.connect(func():chosen=null;caption.text="")

func _select(item:Transfer.Source)->void:
    chosen=item
    caption.text=entries[int(item.get_meta("row"))][locale]
    paper.notice.text=""
    paper.sound.play("paper")

func _put_away(item:Transfer.Source)->void:
    if not is_instance_valid(item) or paper.locked:return
    var id:String=str(item.get_meta("claim"))
    if id!=str(paper.step.correct):
        caption.text=entries[int(item.get_meta("row"))][2+locale]
        chosen=null
        item.grab_focus()
        return
    paper.answer.choice=id
    paper._submit()

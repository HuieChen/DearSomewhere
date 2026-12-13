extends Control
## Reunite loose tags with the actual pieces. Only the bag commits the pickup.
const Book=preload("res://scripts/campaign/claim_book.gd")
const Carton=preload("res://scripts/campaign/claim_carton.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Held=preload("res://scripts/campaign/held_post.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const OpenBag=preload("res://assets/authoring/backpack_20261205/mailbag_clear.png")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Shelves=[Rect2(1375,475,142,132),Rect2(1264,64,153,107),Rect2(1351,707,152,132)]
# The register and the pieces are reciprocal drag targets. Keys and ordinary
# clicks still use the same assignment and persistence path as dragging.
class TagRow extends Transfer.Destination:
    var index:int
    func _get_drag_data(at:Vector2)->Variant:
        return station._lift_tag(self,at)

    func _can_drop_data(at:Vector2,data:Variant)->bool:
        if data is TagRow:
            return data.station==station and not station.pair[data.index].is_empty()
        return super._can_drop_data(at,data)

    func _drop_data(at:Vector2,data:Variant)->void:
        if data is TagRow:
            if _can_drop_data(at,data):station._retag(data.index,index)
        else:super._drop_data(at,data)

class Piece extends Transfer.Source:
    func _has_point(at:Vector2)->bool:
        if Rect2(Vector2.ZERO,size).has_point(at):return true
        var face:=get_node_or_null("Face") as Control
        return is_instance_valid(face) and face.get_rect().has_point(at)

    func _can_drop_data(_point:Vector2,data:Variant)->bool:
        return data is TagRow and station==data.station and not station.paper.locked

    func _drop_data(point:Vector2,data:Variant)->void:
        if _can_drop_data(point,data):
            station._land_tag(data.index,self)

    var tapped_ticket:=-1

    func _ticket_at(at:Vector2)->int:
        if station.register==null:return -1
        var tag:=get_node("Face/ClaimTag") as Control
        if not tag.visible:return -1
        var grip_area:=tag.get_global_rect().grow(3.0)
        grip_area.size.y+=maxf(0.0,-tag.get_parent().position.y)
        if not grip_area.has_point(get_global_transform()*at):return -1
        return station.pair.find(get_meta("claim"))

    func _gui_input(event:InputEvent)->void:
        if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
            tapped_ticket=_ticket_at(event.position)

    func _get_drag_data(at:Vector2)->Variant:
        tapped_ticket=-1
        if station.register!=null:
            if station.register.pencilling:station.register._toggle_pencil()
            if station.register.lens.visible:station.register._return_lens()
            var row:=_ticket_at(at)
            if row>=0:return station._lift_tag(station.tabs[row],at,self)
        grip=at
        Held.lift(self,at,true)
        picked.emit()
        return self

# On a small window a held ticket must stay legible without hiding the address.
# Its paper, ink, punch and contact shadow are children so the preview keeps them.
class Ticket extends Label:
    const Fibre=preload("res://scripts/ui/paper_fibre.gd")
    func _init()->void:
        mouse_filter=Control.MOUSE_FILTER_IGNORE
        horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        add_theme_font_override("font",preload("res://scripts/campaign/envelope_trace.gd").HAND)
        add_theme_color_override("font_color",Color("513625"))
        add_theme_font_size_override("font_size",19)
        var support:=StyleBoxEmpty.new()
        support.content_margin_left=13
        add_theme_stylebox_override("normal",support)
        var leaf:=Polygon2D.new()
        leaf.name="TicketStock"
        leaf.antialiased=true
        leaf.color=Color("ffe2a7")
        leaf.show_behind_parent=true
        add_child(leaf)
        var shadow:=Polygon2D.new()
        shadow.name="Shadow"
        shadow.color=Color("4f291936")
        shadow.position=Vector2(0,2)
        shadow.antialiased=true
        shadow.show_behind_parent=true
        leaf.add_child(shadow)
        var grain:=Polygon2D.new()
        grain.name="Grain"
        grain.texture=Fibre.MASK
        leaf.add_child(grain)
        var hole:=Polygon2D.new()
        hole.name="Punch"
        hole.antialiased=true
        hole.color=Color("aa7847")
        var path:=PackedVector2Array()
        for i in 16:path.append(Vector2.from_angle(TAU*i/16)*3.1)
        hole.polygon=path
        leaf.add_child(hole)
        resized.connect(_shape)
    func _shape()->void:
        if size.x<32 or size.y<16:return
        var cut:=PackedVector2Array([Vector2(0,9),Vector2(10,0),Vector2(size.x,0),size,Vector2(10,size.y),Vector2(0,size.y-9)])
        var leaf:=get_node("TicketStock") as Polygon2D
        leaf.polygon=cut
        leaf.get_node("Shadow").polygon=cut
        leaf.get_node("Grain").polygon=cut
        leaf.get_node("Grain").uv=cut
        leaf.get_node("Punch").position=Vector2(11,size.y*.5)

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
var loose:Array[Label]=[]
var dragging_tag:=-1
var looking:=-1
var holding_piece:=false
var pressed_by_mouse:=false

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
    set_process_input(register!=null)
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
        # On the narrow Chinese slip keep Theo's port/date together and
        # Arthur's full stop with its sentence. Only the typesetting changes.
        if locale==0:
            var slip:=register.reference_paper.get_node("ClaimText") as RichTextLabel
            if envelopes:
                slip.text=slip.text.replace("」","」\n")
            else:
                slip.position.x=15
                slip.size.x=224
                slip.text=slip.text.replace("，","，\n")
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
        _extend_glass()
        _refresh()
        _idle_caption()

# The register and the pieces are siblings. The screen copy must happen
# after the cartons and cancellations draw, including when the glass rests.
func _extend_glass()->void:
    var old_reading:Rect2=register.inspect_rect
    var reachable:=old_reading
    var local:Transform2D=register.get_global_transform().affine_inverse()
    for item in pieces:
        reachable=reachable.merge(local*item.get_global_rect())
    register.move_rect=register.move_rect.merge(reachable)
    register.key_rect=register.key_rect.merge(reachable)
    register.lens.z_index=6
    register.lens.visibility_changed.connect(func():
        if not is_inside_tree() or not is_instance_valid(register):return
        # Restore the home point for a fresh keyboard pickup. No new hit
        # records are installed on the mail, so looking cannot commit a tag.
        register.inspect_rect=reachable if register.lens.visible else old_reading
        if register.lens.visible:_drop_selection())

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
    var source:=Piece.new();source.station=self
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
        var center:=Vector2(250+335*slot if envelopes else 179+262*slot,704 if envelopes else 696)
        var extent:=Vector2(304,174) if envelopes else Vector2(230,189)
        box=Rect2(center-extent*.5,extent)
    else:
        box=[Rect2(562,122,365,212),Rect2(824,368,320,185),Rect2(460,525,348,196)][i] if envelopes else Shelves[i]
    pieces.append(source)
    UI.place(source,self,box)
    # Extend the grab area to the bottom of the loose ticket without
    # changing the carton's own pose or the scale of the tape.
    if register!=null and not envelopes:source.size.y+=20
    var face:=Control.new();face.name="Face";face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,source,Rect2(Vector2.ZERO,box.size))
    if register==null:_lift_on_focus(source,face)
    else:
        source.focus_entered.connect(func():
            if chosen==null and active_tag<0 and not register.lens.visible:_reveal(row))
        source.focus_exited.connect(func():
            if chosen==null and not source.is_hovered() and highlighted==row:_reveal(-1))
        source.mouse_entered.connect(func():
            if register.lens.visible:return
            _reveal(row)
            _look(pair.find(option.id)))
        source.mouse_exited.connect(func():
            _look(-1)
            if highlighted==row:_reveal(int(chosen.get_meta("row")) if is_instance_valid(chosen) else -1))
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
        var tag:=Ticket.new()
        tag.name="ClaimTag"
        UI.place(tag,face,Rect2(149,16,112,38) if envelopes else Rect2(62,165,106,38))
        tag.rotation=-.035 if envelopes else .026
        tag.hide()
        face_tags.append(tag)
    source.pressed.connect(func():
        if register!=null and register.pencilling:register._toggle_pencil()
        if register!=null and register.lens.visible:register._return_lens()
        if register!=null and active_tag>=0:
            _tie(active_tag,source)
            return
        if register!=null and pressed_by_mouse and source.tapped_ticket>=0:
            # Tap the paper tag, then a second piece, to exchange labels.
            # This is the same selection as tapping its ledger line.
            active_tag=source.tapped_ticket
            source.tapped_ticket=-1
            chosen=null
            _refresh()
            _look(active_tag)
            _idle_caption()
            paper.sound.play("paper",-5.0)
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
        if source.has_focus() and not pressed_by_mouse:
            if register!=null and "" in pair:tabs[pair.find("")].grab_focus()
            else:bag.grab_focus())
    source.picked.connect(func():
        holding_piece=true
        _select(source))
    source.returned.connect(func():
        # Godot notifies every source when ANY drag fails.
        if chosen!=source or not holding_piece:return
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
        active_tag=-1
        _refresh()
        _look(pair.find(item.get_meta("claim")))
        _reveal(int(item.get_meta("row")))
        _idle_caption()
    else:caption.text=entries[int(item.get_meta("row"))][locale]
    paper.notice.text=""
    paper.sound.play("paper")

func _put_away(item:Transfer.Source)->void:
    if not is_instance_valid(item) or paper.locked:return
    if register!=null:
        active_tag=-1
        _look(-1)
        _refresh()
    var id:String=str(item.get_meta("claim"))
    if register!=null:
        var conflict:=Book.conflict(paper.event_id,pair,locale)
        if not conflict.is_empty():
            caption.text=conflict
            # The bag rejected the matching, not the post. Give the tickets
            # a small lift without identifying a correct pairing.
            var pending:=pair.has("")
            for ticket in (loose if pending else face_tags):
                if ticket.visible:_settle_ticket(ticket,true)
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
    var row:=TagRow.new()
    row.index=i
    row.station=self
    row.name="LedgerMatch%d"%i
    _object_button(row)
    var ink:Label=register.find_child("LedgerInk%d"%i,true,false)
    var r:=Rect2(get_global_transform().affine_inverse()*ink.global_position,Vector2(620,60 if envelopes else 50))
    var base:=r.size.y-2.0
    UI.place(row,self,r)
    row.accessibility_name=ink.text
    row.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    row.draw.connect(func():
        var active:bool=row.is_hovered() or (row.has_focus() and active_tag<0 and chosen==null) or active_tag==i or looking==i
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
            # Do not lift an arbitrary piece while Anne is still deciding.
            _look(-1)
            _reveal(-1))
    var slip:=Ticket.new()
    slip.name="LooseTag%d"%i
    UI.place(slip,row,Rect2(515,2,102,38))
    slip.text=Book.NAMES[paper.event_id][i][locale]
    loose.append(slip)
    var mark:=_ink(row,"",Rect2(517,0,99,45),18)
    mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    clue_tags.append(mark)
    tabs.append(row)
    # Escape and L also put the pencil away, without pressing its button.
    register.pencil_mode_changed.connect(func(enabled:bool):
        if enabled and i==0:_drop_selection()
        row.mouse_filter=MOUSE_FILTER_IGNORE if enabled else MOUSE_FILTER_STOP
        row.focus_mode=FOCUS_NONE if enabled else FOCUS_ALL)

func _idle_caption()->void:
    if active_tag>=0:caption.text=paper._tr("哪一件？","Which piece?")
    elif "" not in pair:caption.text=paper._tr("替谁取的？把那件装进邮袋。","Which one did you come for? Put it in the mailbag.")
    elif pair.count("")!=pair.size():caption.text=""
    elif envelopes:caption.text=paper._tr("把取件签拖到信上。","Drag a tag onto a letter.")
    else:caption.text=paper._tr("点箱子转面，拖取件签贴上。","Click to turn a box. Drag a tag onto it.")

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
    var old:=pair
    pair=next
    chosen=null
    active_tag=-1
    paper.sound.play("paper")
    _refresh()
    _idle_caption()
    _look(-1)
    _reveal(-1)
    piece.grab_focus()
    for index in pieces.size():
        var key:String=pieces[index].get_meta("claim")
        if pair.find(key)!=old.find(key):
            var label:=face_tags[index] if key in pair else loose[old.find(key)]
            _settle_ticket(label)

func _refresh()->void:
    for index in pieces.size():
        var selected:int=pair.find(pieces[index].get_meta("claim"))
        var tag:=face_tags[index]
        tag.visible=selected!=-1
        tag.modulate.a=.32 if selected>=0 and dragging_tag==selected else 1.0
        if tag.visible:
            tag.text=Book.NAMES[paper.event_id][selected][locale]
            tag.position.x=(149.0 if envelopes else 62.0)-(11.0 if active_tag==selected else 0.0)
    for i in tabs.size():
        tabs[i].queue_redraw()
        loose[i].visible=pair[i]==""
        loose[i].modulate=Color("ffffff47") if dragging_tag==i else Color.WHITE
        loose[i].position.x=501.0 if i==active_tag else 515.0
        clue_tags[i].text=""
        for index in pieces.size():
            if pieces[index].get_meta("claim")==pair[i]:
                var col:int=pieces[index].get_meta("slot")
                clue_tags[i].text=[["左","Left"],["中","Middle"],["右","Right"]][col][locale] if envelopes else [["左","Left"],["左中","Mid-L"],["右中","Mid-R"],["右","Right"]][col][locale]
        tabs[i].accessibility_description=clue_tags[i].text

func _settle_ticket(tag:Control,recheck:=false)->void:
    # A quick second swap must start from the resting position, not the
    # preceding animation's offset.
    var old:Tween=tag.get_meta("fall") if tag.has_meta("fall") else null
    if old and old.is_valid():old.kill()
    if not tag.has_meta("rest_y"):tag.set_meta("rest_y",tag.position.y)
    var rest:float=tag.get_meta("rest_y")
    var motion:=tag.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    # On a carton the tag hangs below the shelf number. Leave the ink clear.
    var hangs:=not envelopes and tag in face_tags
    if recheck:motion.tween_property(tag,"position:y",rest+(5.0 if hangs else -10.0),.12)
    else:tag.position.y=rest+(4.0 if hangs else -8.0)
    motion.tween_property(tag,"position:y",rest,.13)
    tag.set_meta("fall",motion)

func _look(i:int)->void:
    if looking==i:return
    looking=i
    for tab in tabs:tab.queue_redraw()

func _lift_tag(row:TagRow,at:Vector2,from_piece:Control=null)->Variant:
    if paper.locked or register.pencilling or register.lens.visible:return null
    active_tag=-1
    chosen=null
    dragging_tag=row.index
    _look(dragging_tag)
    _reveal(-1)
    _idle_caption()
    var ticket:=Ticket.new()
    var source:Control=from_piece if is_instance_valid(from_piece) else row
    Held.place(self,ticket,source.get_global_transform()*at)
    ticket.size=Vector2(110,39)
    ticket.position=Vector2(-54,-31)
    ticket.rotation=-.055
    ticket.text=loose[dragging_tag].text
    paper.sound.play("paper",-5.0)
    _refresh()
    return row

func _land_tag(i:int,piece:Transfer.Source)->void:
    if pair[i]!=piece.get_meta("claim"):_tie(i,piece)

func _drop_selection()->void:
    active_tag=-1
    chosen=null
    _look(-1)
    _reveal(-1)
    _refresh()
    _idle_caption()

func _notification(what:int)->void:
    if what!=NOTIFICATION_DRAG_END or not is_inside_tree():return
    if dragging_tag>=0:
        dragging_tag=-1
        _look(-1)
        _refresh()
    if holding_piece and is_instance_valid(chosen) and not is_drag_successful():
        if register!=null:_drop_selection()
        else:
            chosen=null
            caption.text=""
    holding_piece=false

func _retag(old:int,replacement:int)->void:
    # Return a detached ticket to its own line or exchange it for another.
    for piece in pieces:
        if piece.get_meta("claim")==pair[old]:
            _tie(replacement,piece)
            break

func _input(event:InputEvent)->void:
    if register==null or not is_visible_in_tree() or paper.locked or register.lens.visible or register.pencilling:return
    if event is InputEventMouseButton:pressed_by_mouse=true
    elif event is InputEventKey:pressed_by_mouse=false
    var right:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed
    var undo:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_BACKSPACE,KEY_DELETE]
    if not right and not undo and not event.is_action_pressed("ui_cancel"):return
    var viewport:=get_viewport()
    if viewport.gui_is_dragging():
        if undo:return
        viewport.gui_cancel_drag()
        viewport.set_input_as_handled()
        return
    if right and (chosen!=null or active_tag>=0):
        _drop_selection()
        viewport.set_input_as_handled()
        return
    if right or undo:
        var target:=viewport.gui_get_focus_owner() if undo else viewport.gui_get_hovered_control()
        for i in pieces.size():
            var row:=pair.find(pieces[i].get_meta("claim"))
            if row>=0 and (target==pieces[i] or target==tabs[row]):
                _tie(row,pieces[i])
                viewport.set_input_as_handled()
                return
    if chosen!=null or active_tag>=0:
        _drop_selection()
        viewport.set_input_as_handled()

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
            # Once checked, the label travels with the mail. Tapping it
            # still supports comparing or swapping two attached tickets.
            if row>=0 and not station._matched():return station._lift_tag(station.tabs[row],at,self)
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
var progress_ink:Label
var conflict_row:=-1
var slots:Array[Control]=[]
var bag_art:Control
var bag_motion:Tween
var cue_motion:Tween
var cue_marks:Array[Node2D]=[]
var grace_hint:Timer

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
        caption.add_theme_font_size_override("font_size",21 if locale else 23)
        caption.position=Vector2(55,294)
        caption.size=Vector2(628,64)
        caption.mouse_filter=MOUSE_FILTER_IGNORE
        progress_ink=_ink(caption.get_parent(),"",Rect2(552,26,121,47),21)
        progress_ink.name="ClaimProgress"
        progress_ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
        progress_ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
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
    var slot:Rect2
    if register!=null:
        # The bag enters below the rest, after the last conflict is fixed.
        slot=Rect2(1258,588,166,174)
        _align_bag.call_deferred()
        bag.hide()
    else:
        slot=Rect2(1080,531,208,220) if envelopes else Rect2(763,597,205,216)
    UI.place(bag,self,slot)
    var art:=UI.texture(bag,"",Rect2(Vector2.ZERO,bag.size))
    bag_art=art
    art.texture=OpenBag
    art.mouse_filter=MOUSE_FILTER_IGNORE
    # A hidden Label first measured at zero width stacks the English
    # letters. Give this single line its place on the cloth before setting ink.
    var bag_label:=Label.new()
    bag_label.name="BagAction"
    bag_label.mouse_filter=MOUSE_FILTER_IGNORE
    bag_label.add_theme_color_override("font_color",Color("503d32"))
    bag_label.add_theme_font_size_override("font_size",24)
    bag_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    UI.place(bag_label,art,Rect2(0,bag.size.y*.54,bag.size.x*.89,39))
    bag_label.text=paper._tr("装袋","Pack")
    bag.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    _lift_on_focus(bag,art)
    bag.pressed.connect(_pack_selection)
    bag.received.connect(_put_away)
    if register!=null:
        for index_row in pair.size():_row(index_row)
        _extend_glass()
        grace_hint=Timer.new()
        grace_hint.one_shot=true
        grace_hint.timeout.connect(_show_comparison)
        add_child(grace_hint)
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
        if register.lens.visible:_drop_selection()
        else:_idle_caption())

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
        var slot_hint:=Control.new()
        slot_hint.name="TicketGuide"
        slot_hint.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(slot_hint,face,tag.get_rect())
        slot_hint.draw.connect(func():
            var border:=Rect2(Vector2.ZERO,slot_hint.size).grow(3)
            for edge in [border.position,Vector2(border.end.x,border.position.y),border.end,Vector2(border.position.x,border.end.y)]:
                var dir:Vector2=(border.get_center()-edge).sign()
                slot_hint.draw_polyline(PackedVector2Array([edge+Vector2(15*dir.x,0),edge,edge+Vector2(0,11*dir.y)]),Color("36685d"),3,true))
        slots.append(slot_hint)
    source.pressed.connect(func():
        if register!=null and register.pencilling:register._toggle_pencil()
        if register!=null and register.lens.visible:register._return_lens()
        if register!=null and active_tag>=0:
            _tie(active_tag,source)
            return
        if register!=null and pressed_by_mouse and source.tapped_ticket>=0:
            _choose_tag(source.tapped_ticket)
            source.tapped_ticket=-1
            paper.sound.play("paper",-5.0)
            return
        if register!=null and not envelopes and not _matched():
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
            if register!=null and not _matched():
                tabs[pair.find("") if "" in pair else conflict_row].grab_focus()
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
    var colour:=Color("633733cf")
    var edge:=PackedVector2Array()
    for i in 49:edge.append(Vector2.from_angle(i*TAU/48)*42)
    _stroke(ring,edge,colour,2.0)
    var cue:=Node2D.new()
    cue.name="CompareBars"
    ring.add_child(cue)
    cue.position=Vector2(43,0)
    cue_marks.append(cue)
    var bars:int=Book.BARS[source.get_meta("claim")]
    for offset in ([0] if bars==1 else [-6,6]):
        _stroke(cue,PackedVector2Array([Vector2(0,offset),Vector2(72,offset)]),colour,3.5)
    var port:String={"":["···","···"],"north":["北岸","North"],"south":["南港","South"]}[Book.PORTS[source.get_meta("claim")]][locale]
    var date:String=[["上周","last week"],["月初","early mo."],["···","···"]][index][locale]
    for i in 2:
        var text:=Label.new()
        text.mouse_filter=MOUSE_FILTER_IGNORE
        text.position=Vector2(-43,-27+25*i)
        text.size=Vector2(86,28)
        text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        text.add_theme_color_override("font_color",Color("41291f"))
        text.add_theme_font_override("font",preload("res://scripts/campaign/envelope_trace.gd").HAND)
        text.add_theme_font_size_override("font_size",21 if locale==0 else 17)
        text.text=port if i==0 else date
        ring.add_child(text)
    source.accessibility_name=port+" · "+date+paper._tr(" · 横线 %d 条"," · bars %d")%bars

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

func _pack_selection()->void:
    if register!=null and _matched() and active_tag>=0:
        for item in pieces:
            if item.get_meta("claim")==pair[active_tag]:
                _put_away(item)
                return
    _put_away(chosen)

func _put_away(item:Transfer.Source)->void:
    if paper.locked:return
    if not is_instance_valid(item):
        if register!=null:_idle_caption()
        else:caption.text=paper._tr("先选一件邮件，再装袋。","Choose a piece of mail first.")
        return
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
        if register!=null:
            caption.text=paper._tr("再对照左边的取件条，看看该带走哪一件。","Check the slip on the left. Which item was requested?")
            if not register.showing_reference:register.comparison_tab.pressed.emit()
            _touch(register.reference_paper)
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
        var review:=conflict_row==i
        var ink_color:=Color("974129") if review else (Color("36685d") if active else Color("b789585e"))
        row.draw_line(Vector2(0,base),Vector2(615,base),ink_color,3 if review or active else 1,true)
        if review or active:
            row.draw_polyline(PackedVector2Array([Vector2(-23,12),Vector2(-13,20),Vector2(-23,28)]),ink_color,3,true))
    for sig:Signal in [row.focus_entered,row.focus_exited,row.mouse_entered,row.mouse_exited]:
        sig.connect(row.queue_redraw)
    row.received.connect(func(source):_tie(i,source))
    row.pressed.connect(func():
        if register.lens.visible:register._return_lens()
        if is_instance_valid(chosen):_tie(i,chosen)
        else:
            _choose_tag(i))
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
        if i==0:
            if enabled:_drop_selection()
            else:_idle_caption()
        row.mouse_filter=MOUSE_FILTER_IGNORE if enabled else MOUSE_FILTER_STOP
        row.focus_mode=FOCUS_NONE if enabled else FOCUS_ALL)

func _choose_tag(i:int)->void:
    chosen=null
    active_tag=i if active_tag!=i else -1
    _look(-1)
    _reveal(-1)
    _refresh()
    _idle_caption()

func _matched()->bool:
    return Book.complete(paper.event_id,pair)

func _idle_caption()->void:
    if register==null:return
    grace_hint.stop()
    caption.add_theme_color_override("font_color",Color("315e55"))
    if register.pencilling:
        caption.text=paper._tr("点一行做记号，再点一次擦掉。","Click a line to mark it. Click again to erase.")
    elif register.lens.visible:
        caption.text=paper._tr("移动镜片看细节。看完按 L 放回。","Move over a detail. Press L to put the lens back.")
    elif active_tag>=0 and _matched():
        caption.text=paper._tr("点邮袋装好这件，或点另一件交换纸签。","Tap the bag to pack this item, or another item to swap tags.")
    elif dragging_tag>=0 or active_tag>=0:
        var tag:=maxi(dragging_tag,active_tag)
        var label:String=Book.NAMES[paper.event_id][tag][locale]
        caption.text=paper._tr("把「%s」贴到信封上。","Place “%s” on a letter.")%label if envelopes else paper._tr("把「%s」贴到箱子上。","Place “%s” on a box.")%label
    elif _matched():
        if holding_piece:
            caption.text=paper._tr("移到右边的邮袋上，松手装袋。","Release over the mailbag on the right.")
        elif chosen!=null:
            caption.text=paper._tr("点右边的邮袋装好这件邮件。","Click the mailbag on the right to pack this item.")
        elif envelopes:
            caption.text=paper._tr("签都对上了。把姑妈的信拖进右边的邮袋。","Tags matched. Drag the aunt’s letter to the mailbag.")
        else:
            caption.text=paper._tr("返修件已核对。把收音机拖进右边的邮袋。","Repair checked. Drag the radio to the mailbag.")
    elif not envelopes and conflict_row<0:
        caption.text=paper._tr("点箱子看侧面区名，数盖上的封带。只给收音机贴「返修」签。","Turn boxes to check the wing. Count the bands. Only the radio needs a Repair tag.")
    elif chosen!=null and conflict_row<0:
        caption.text=paper._tr("点登记纸上的一行，给它贴签。","Tap a line in the ledger to label this item.")
    elif conflict_row>=0:
        caption.add_theme_color_override("font_color",Color("8d4026"))
        var action:String=paper._tr(" 拖动纸签重贴。"," Move the tag.") if chosen==null else paper._tr(" 点一行换签。"," Tap a row to swap.")
        caption.text=Book.conflict(paper.event_id,pair,locale)+action
    elif "" in pair:
        if pair.count("")==1:
            caption.text=paper._tr("还剩一张签，贴到最后一件上。","One tag left. Put it on the unlabelled item.")
        elif envelopes:
            caption.text=paper._tr("比一比邮戳，把右侧的纸签拖到信封上。","Compare the postmarks. Drag each tag onto a letter.")
        else:
            caption.text=paper._tr("点箱子看侧面的区名，把纸签拖到箱子上。","Click a box to see its wing. Drag a tag onto each box.")
    if chosen==null and active_tag<0 and dragging_tag<0 and not register.lens.visible and not register.pencilling and not _matched():
        grace_hint.start(6.0)

func _show_comparison()->void:
    if paper.locked or not is_visible_in_tree() or get_viewport().gui_is_dragging():return
    if conflict_row>=0:
        _touch(tabs[conflict_row])
        return
    if not envelopes:
        caption.text=paper._tr("西区有两个 17 号。查 B 架那行的封带数。","Two boxes are West 17. Check the band count for shelf B.")
        _touch(loose[2] if loose[2].visible else register.reference_paper)
        return
    if pair.count("")==1:
        _touch(loose[pair.find("")])
        return
    if envelopes:
        caption.text=paper._tr("数邮戳横线，找出一样多的两封，再贴签。","Count the postmark bars. Tag the two with equal counts.")
        for mark in cue_marks:
            var pulse:=mark.create_tween().set_loops(2)
            pulse.tween_property(mark,"scale:x",1.18,.32)
            pulse.tween_property(mark,"scale:x",1.0,.32)
    else:
        caption.text=paper._tr("点箱子看区名，数正面封条，再把纸签贴上。","Turn a box, count the front bands and attach its tag.")
    _touch(loose[pair.find("")])

func _touch(item:Control)->void:
    if not item.has_meta("rest_x"):item.set_meta("rest_x",item.position.x)
    var x:float=item.get_meta("rest_x")
    if cue_motion!=null and cue_motion.is_valid():cue_motion.custom_step(1.0)
    cue_motion=item.create_tween().set_trans(Tween.TRANS_SINE)
    cue_motion.tween_property(item,"position:x",x-7,.14)
    cue_motion.tween_property(item,"position:x",x,.18)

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
    var before:Dictionary=paper.answer.duplicate(true)
    paper.answer.slots=lanes.duplicate()
    paper.answer.ties=next
    if not paper._persist():
        paper.answer=before
        caption.text=paper.notice.text
        paper.notice.text=""
        return
    var old:=pair
    var was_matched:=_matched()
    pair=next
    chosen=null
    active_tag=-1
    dragging_tag=-1
    paper.sound.play("paper")
    _refresh()
    _idle_caption()
    _look(-1)
    _reveal(-1)
    if _matched() and not was_matched:
        paper.sound.play("flip",-3.0)
        _show_bag()
    piece.grab_focus()
    for index in pieces.size():
        var key:String=pieces[index].get_meta("claim")
        if pair.find(key)!=old.find(key):
            var label:=face_tags[index] if key in pair else loose[old.find(key)]
            _settle_ticket(label)

func _align_bag()->void:
    if not is_inside_tree() or not is_instance_valid(register):return
    var tab:Control=register.comparison_tab
    var anchor:=get_global_transform().affine_inverse()*(tab.get_global_transform()*Vector2(tab.size.x*.5,tab.size.y))
    bag.position=(anchor+Vector2(-.5*bag.size.x,20)).round()

func _show_bag()->void:
    _align_bag()
    if bag_motion!=null and bag_motion.is_valid():bag_motion.kill()
    bag_art.position=Vector2(34,0)
    bag_art.modulate.a=.35
    bag_motion=bag.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    bag_motion.tween_property(bag_art,"position",Vector2.ZERO,.23)
    bag_motion.tween_property(bag_art,"modulate:a",1.0,.18)

func _refresh()->void:
    conflict_row=Book.mismatch(paper.event_id,pair)
    bag.visible=_matched()
    var placed:=pair.size()-pair.count("")
    progress_ink.text=paper._tr("已贴 %d/%d","%d/%d tags")%[placed,pair.size()]
    if conflict_row>=0:progress_ink.text=paper._tr("待核对","Recheck")
    if not envelopes and conflict_row<0:progress_ink.text=paper._tr("取一件","Collect one")
    if bag.visible:progress_ink.text=paper._tr("已核对","Matched")
    progress_ink.add_theme_color_override("font_color",Color("954228") if conflict_row>=0 else Color("345d54"))
    for index in pieces.size():
        var selected:int=pair.find(pieces[index].get_meta("claim"))
        var tag:=face_tags[index]
        tag.visible=selected!=-1
        slots[index].visible=(active_tag>=0 or dragging_tag>=0) and selected!=maxi(active_tag,dragging_tag)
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
        clue_tags[i].add_theme_color_override("font_color",Color("954228") if i==conflict_row else Color("35594f"))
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
        if not is_drag_successful():_idle_caption()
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

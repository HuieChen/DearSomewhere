extends Control
## Select an entry on the actual receipt, then lift the corresponding envelope.
## The repair delivery is a physical search in a single, already located crate.
const Book=preload("res://scripts/campaign/claim_book.gd")
const Carton=preload("res://scripts/campaign/claim_carton.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Held=preload("res://scripts/campaign/held_post.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const OpenBag=preload("res://assets/authoring/backpack_20261205/mailbag_clear.png")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Hand=preload("res://scripts/campaign/envelope_trace.gd").HAND

class Piece extends Transfer.Source:
    func _has_point(at:Vector2)->bool:
        if Rect2(Vector2.ZERO,size).has_point(at):return true
        var face:=get_node_or_null("Face") as Control
        return is_instance_valid(face) and face.get_rect().has_point(at)

    func _get_drag_data(at:Vector2)->Variant:
        if station.paper.locked:return null
        station._stow_tools()
        grip=at
        Held.lift(self,at,true)
        # The carried copy is the only visible item until DRAG_END.
        get_node("Face").modulate.a=0
        picked.emit()
        return self

var paper:Control
var register:Control
var chosen:Transfer.Source
var bag:Transfer.Destination
var caption:Label
var order:Dictionary
var locale:int
var envelopes:bool
var pieces:Array[Transfer.Source]=[]
var tabs:Array[Button]=[]
var lanes:Array=[]
var active_tag:=-1
var highlighted:=-1
var holding_piece:=false
var pressed_by_mouse:=false

func configure(owner_paper:Control,ledger:Control=null)->void:
    paper=owner_paper
    register=ledger
    envelopes=paper.event_id=="theo"
    order=paper.controller.journey.event(paper.event_id).steps[2]
    locale=int(paper.controller.host.preferences.values.language=="en")
    mouse_filter=MOUSE_FILTER_IGNORE
    set_process_input(true)
    var record:Dictionary=paper.InspectionPages.data[paper.event_id+":1"].pages[0]
    if register!=null:
        caption=register.ledger_margin
        caption.position=Vector2(47,296)
        caption.size=Vector2(646,55)
        caption.add_theme_font_size_override("font_size",21 if locale else 23)
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.mouse_filter=MOUSE_FILTER_IGNORE
        register.comparison_tab.text=paper._tr("收起取件条","Fold slip")
        register.comparison_tab.pressed.connect(func():
            register.comparison_tab.text=paper._tr("收起取件条","Fold slip") if register.showing_reference else record.reference[locale])
        _receipt()
        if not envelopes:Carton.tray(self)
    else:
        # Interrupted saves made before the two stages shared a counter.
        var note:=Mail.place_reading_sheet(self,Mail.COMMON_SHEET,Rect2(54,64,444,494))
        var origin:=note.position+Vector2(35,40)
        var width:=note.size.x-70
        _ink(self,record.reference[locale],Rect2(origin,Vector2(width,55)),25)
        var details:=UI.label(self,record.reference[2+locale],Rect2(origin+Vector2(0,72),Vector2(width,155)),21,Color("503d32"))
        details.mouse_filter=MOUSE_FILTER_IGNORE
        caption=_ink(self,"",Rect2(origin+Vector2(0,233),Vector2(width,130)),20)
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    caption.name="ClaimFeedback"
    lanes=range(order.options.size())
    var saved:Variant=paper.answer.get("slots",[])
    if saved is Array:saved=saved.map(func(i):return int(i))
    if saved is Array and saved.size()==lanes.size() and lanes.all(func(i):return i in saved):
        lanes=saved.map(func(i):return int(i))
    elif register!=null:
        lanes.shuffle()
        paper.answer.slots=lanes.duplicate()
    for i in order.options.size():_item(i)
    bag=Transfer.Destination.new()
    bag.name="PickupBag"
    bag.station=self
    _object_button(bag)
    bag.accessibility_name=paper._tr("交给 Theo","Give to Theo") if envelopes else paper._tr("装进邮袋","Put in the mailbag")
    var slot:=Rect2(1240,588,200,191)
    if register==null:slot=Rect2(1080,531,208,220) if envelopes else Rect2(763,597,205,216)
    if envelopes:slot.size.y=76.0
    UI.place(bag,self,slot)
    var art:Control
    if envelopes:
        art=UI.paper_leaf(bag,Rect2(Vector2.ZERO,bag.size))
    else:
        var pouch:=UI.texture(bag,"",Rect2(Vector2.ZERO,bag.size))
        pouch.texture=OpenBag
        art=pouch
    art.mouse_filter=MOUSE_FILTER_IGNORE
    var label_box:=Rect2(0,(bag.size.y-39)*.5,bag.size.x,39) if envelopes else Rect2(0,bag.size.y*.54,bag.size.x*.89,39)
    var label:=_ink(art,bag.accessibility_name if envelopes else paper._tr("装袋","Pack"),label_box,24)
    label.name="BagAction"
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    bag.focus_entered.connect(func():art.position.y=-6)
    bag.focus_exited.connect(func():art.position.y=0)
    bag.pressed.connect(_pack_selection)
    bag.received.connect(_put_away)
    if register!=null:
        # Avoid the close button on the shelf and keep the bag directly
        # beneath the comparison slip, even on the smallest viewport.
        _align_bag.call_deferred()
        # CampaignPaper moves the tool rest into place after configure().
        _extend_glass.call_deferred()
        register.pencil_mode_changed.connect(_pencil_mode)
        register.pencil_changed.connect(_save_strike)
        active_tag=Book.marked_row(paper.event_id,paper.answer)
        if envelopes and not paper.answer.has("receipt") and Book.complete("theo",paper.answer.get("ties",[])) and 2 not in register.crossed_rows:
            active_tag=2
    _refresh()

func _align_bag()->void:
    if not is_inside_tree() or not is_instance_valid(register):return
    var tab:Control=register.comparison_tab
    var anchor:=get_global_transform().affine_inverse()*(tab.get_global_transform()*Vector2(tab.size.x*.5,tab.size.y))
    bag.position=(anchor+Vector2(-.5*bag.size.x,17)).round()

func _extend_glass()->void:
    if not is_inside_tree() or not is_instance_valid(register):return
    var old_reading:Rect2=register.inspect_rect
    var reachable:=old_reading
    var local:Transform2D=register.get_global_transform().affine_inverse()
    for item in pieces:reachable=reachable.merge(local*item.get_global_rect())
    register.move_rect=register.move_rect.merge(reachable)
    register.key_rect=register.key_rect.merge(reachable)
    register.lens.z_index=6
    register.lens.visibility_changed.connect(func():
        if not is_inside_tree() or not is_instance_valid(register):return
        register.inspect_rect=reachable if register.lens.visible else old_reading
        if register.lens.visible:_drop_selection()
        else:_refresh())

func _ink(parent:Control,words:String,box:Rect2,points:int)->Label:
    var line:=UI.label(parent,"",box,points,Color("503d32"))
    line.mouse_filter=MOUSE_FILTER_IGNORE
    line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    line.autowrap_mode=TextServer.AUTOWRAP_OFF
    line.text=words
    var font:=line.get_theme_font("font")
    while points>14 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>box.size.x-3:
        points-=1
    line.add_theme_font_size_override("font_size",points)
    return line

func _object_button(button:Button)->void:
    Desk.bare(button)
    button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    button.set_meta("owns_interaction_feedback",true)
    button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func _receipt()->void:
    var id:String=paper.event_id
    var heading:=register.find_child("ClaimGoal",true,false) as Label
    heading.position=Vector2(47,16)
    heading.size=Vector2(425,39)
    var clerk:=_ink(heading.get_parent(),paper._tr("经手  Mossner","Clerk  Mossner") if envelopes else paper._tr("入库单","Intake log"),Rect2(489,16,190,39),20)
    clerk.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    clerk.add_theme_font_override("font",Hand)
    var widths:Array=Book.WIDTH[id]
    var x:=47
    for col in widths.size():
        var title:=_ink(heading.get_parent(),Book.HEAD[id][col][locale],Rect2(x,54,widths[col],33),18)
        title.add_theme_color_override("font_color",Color("805a41"))
        x+=int(widths[col])
    # Use the same coordinates for the optical glass, pencil and mouse.
    var match_row:int=paper.InspectionPages.data[id+":1"].pages[0].match
    register.other_rows.clear()
    register.search_regions.clear()
    for i in Book.CELLS[id].size():
        var text:=register.find_child("LedgerInk%d"%i,true,false) as Label
        text.hide()
        var h:=50 if envelopes else 63
        var dimensions:=Rect2(47,88+h*i,641,h)
        var optical:=Rect2(dimensions.position+register.OBJECT.position,dimensions.size)
        register.pickup_rows[i].rect=optical
        register.search_regions.append(optical)
        if i==match_row:
            register.mark=optical
            var marker:=register.get_node("InspectMark") as Control
            marker.position=optical.position
            marker.size=optical.size
        else:
            register.other_rows.append({"rect":optical,"note":Book.LINES[id][i][locale]})
        var hit:Control=register.ledger_hits[i]
        hit.position=dimensions.position
        hit.size=dimensions.size
        var row:=Button.new()
        row.name="LedgerMatch%d"%i
        _object_button(row)
        var at:Transform2D=get_global_transform().affine_inverse()*text.get_parent().get_global_transform()
        UI.place(row,self,at*dimensions)
        row.accessibility_name=Book.LINES[id][i][locale]
        x=0
        for col in widths.size():
            var word:String=Book.CELLS[id][i][col][locale]
            var cell:=_ink(row,word,Rect2(x,0,widths[col]-5,h),20 if locale else 22)
            cell.name="Field%d"%col
            if col==0:cell.add_theme_color_override("font_color",Color("784932"))
            x+=int(widths[col])
        row.draw.connect(func():
            var ink:=Color("8b664769")
            var active:bool=active_tag==i
            if active or row.is_hovered() or row.has_focus():
                row.draw_rect(Rect2(Vector2(0,1),row.size-Vector2(0,2)),Color("b787483b") if active else Color("b787481c"))
            row.draw_line(Vector2(0,0),Vector2(row.size.x,0),ink,1.3,true)
            if active:
                row.draw_line(Vector2(0,row.size.y-3),row.size-Vector2(0,3),Color("39675d"),2.5,true))
        for sig:Signal in [row.focus_entered,row.focus_exited,row.mouse_entered,row.mouse_exited]:
            sig.connect(row.queue_redraw)
        row.pressed.connect(_read.bind(i))
        tabs.append(row)

func _pencil_mode(enabled:bool)->void:
    for row in tabs:
        row.mouse_filter=MOUSE_FILTER_IGNORE if enabled else MOUSE_FILTER_STOP
        row.focus_mode=FOCUS_NONE if enabled else FOCUS_ALL
    _drop_selection()

func _stow_tools()->void:
    if register==null:return
    if register.pencilling:register._toggle_pencil()
    if register.lens.visible:register._return_lens()

func _read(i:int)->void:
    if paper.locked:return
    _stow_tools()
    var next:=-1 if i==active_tag else i
    if _save_rows(next):paper.sound.play("paper",-5)

func _save_strike()->void:
    if paper.locked:
        register.crossed_rows=_saved_strikes()
        return
    var next:=-1 if active_tag in register.crossed_rows else active_tag
    var cue:="note_write" if register.crossed_rows.size()>_saved_strikes().size() else "brush_pass"
    if _save_rows(next):paper.sound.play(cue,-1.0)

func _saved_strikes()->Array:
    return paper.Desk._row_indices(paper.answer.get("pencil_rows",{}).get("0",[]),tabs.size())

# Selecting a crossed row explicitly, or taking the parcel directly, restores it.
func _set_row(next:int)->void:
    var strikes:Array=register.crossed_rows.duplicate()
    strikes.erase(next)
    var marks:Dictionary=paper.answer.get("pencil_rows",{}).duplicate(true)
    if strikes.is_empty():marks.erase("0")
    else:marks["0"]=strikes.duplicate()
    paper.answer.pencil_rows=marks
    paper.answer.receipt=Book.CELLS[paper.event_id][next][0][0] if next>=0 else ""

func _save_rows(next:int)->bool:
    var previous:Dictionary=paper.answer.duplicate(true)
    _set_row(next)
    var saved:bool=paper._persist()
    if saved:
        active_tag=next
        _refresh()
    else:
        paper.answer=previous
        caption.text=paper.notice.text
        paper.notice.text=""
    register.crossed_rows=_saved_strikes()
    for row in register.ledger_hits:row.queue_redraw()
    return saved

func _item(i:int)->void:
    var id:String=order.options[i].id
    var item:=Piece.new()
    item.station=self
    item.name="Choice_"+id
    _object_button(item)
    item.set_meta("claim",id)
    item.set_meta("row",Book.RETURNED[id])
    var stock_no:String=Book.TICKETS[id]
    var pos:int=lanes[i]
    var bounds:=Rect2(98+335*pos,612,304,178)
    if register==null:
        bounds=Rect2(549,95+192*pos,321,172) if envelopes else Rect2(1025,92+194*pos,311,172)
    UI.place(item,self,bounds)
    var face:=Control.new()
    face.name="Face"
    face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,item,Rect2(Vector2.ZERO,bounds.size))
    pieces.append(item)
    if envelopes:
        var art:=Mail.place(face,"ordinary_closed",Rect2(Vector2.ZERO,bounds.size))
        var ink:=ShaderMaterial.new()
        ink.shader=preload("res://scripts/campaign/claim_envelope.gdshader")
        ink.set_shader_parameter("paper_colour",Color("bbb9bb") if id=="b" else Color("f2d99c"))
        art.get_child(0).material=ink
        var line:=_ink(face,"№ "+stock_no,Rect2(60,112,123,41),23)
        line.add_theme_font_override("font",Hand)
        line.rotation=-.035
        var origin:String=Book.CELLS.theo[Book.RETURNED[id]][2][locale]
        var port:=_ink(face,origin,Rect2(164,122,106,34),17)
        port.add_theme_color_override("font_color",Color("783b32"))
        item.accessibility_name=stock_no+" · "+origin
        if register==null:
            line.text=["Theo","↩","Théo"][i]
            item.accessibility_name=line.text+" · "+origin
    else:
        Carton.parcel(face,id,locale)
        item.accessibility_name=stock_no+" · "+Book.ADDRESS[id]
    item.pressed.connect(func():
        _stow_tools()
        _select(item)
        if not pressed_by_mouse:
            if register!=null and envelopes and active_tag<0:tabs[0].grab_focus()
            else:bag.grab_focus())
    item.picked.connect(func():
        holding_piece=true
        _select(item))
    item.returned.connect(func():
        if chosen==item:_drop_selection())
    item.mouse_entered.connect(_lift.bind(item,true))
    item.mouse_exited.connect(_lift.bind(item,false))
    item.focus_entered.connect(_lift.bind(item,true))
    item.focus_exited.connect(_lift.bind(item,false))

func _lift(item:Transfer.Source,up:bool)->void:
    if register!=null and register.lens.visible:up=false
    var face:=item.get_node("Face") as Control
    if item.has_meta("motion"):
        var old:Tween=item.get_meta("motion")
        if old and old.is_valid():old.kill()
    var target:float=-18.0 if item==chosen else (-8.0 if up else 0.0)
    var move:=face.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    move.tween_property(face,"position:y",target,.12)
    item.set_meta("motion",move)

func _select(item:Transfer.Source)->void:
    chosen=item
    paper.notice.text=""
    _refresh()
    paper.sound.play("paper",-5)

func _row_conflict(item:Transfer.Source)->String:
    # The radio can be collected directly. A row the player did mark must
    # agree with the physical label, even after reopening the register.
    if register==null or active_tag<0:return ""
    if envelopes and active_tag==0:return Book.NOTES.theo[0][locale]
    if not is_instance_valid(item) or active_tag==int(item.get_meta("row")):return ""
    var marked:String=Book.CELLS[paper.event_id][active_tag][0][0]
    var label:String=Book.TICKETS[item.get_meta("claim")]
    return paper._tr("%s 和 %s 对不上。换一件，或再点本行取消。","%s vs %s. Switch items or tap the row to clear.")%[marked,label]

func _refresh()->void:
    for tab in tabs:tab.queue_redraw()
    for piece in pieces:_lift(piece,false)
    caption.add_theme_color_override("font_color",Color("315e55"))
    var conflict:=_row_conflict(chosen)
    if register!=null and register.pencilling:
        caption.text=paper._tr("点一下划去，再点恢复。","Tap to cross out or restore a row.")
    elif register!=null and register.lens.visible:
        caption.text=""
    elif not conflict.is_empty():
        caption.text=conflict
        caption.add_theme_color_override("font_color",Color("8d4026"))
    elif register!=null and envelopes and active_tag<0:
        caption.text=paper._tr("在签收单上点选姑妈寄的那一行。","Select the row for Theo’s aunt in the log.")
    elif chosen!=null:
        var id:String=chosen.get_meta("claim")
        var row:int=Book.RETURNED[id]
        if register==null:
            caption.text=chosen.accessibility_name
        elif envelopes:
            var fact:String=Book.NOTES.theo[row][locale]
            caption.text=fact if not fact.is_empty() else paper._tr("把这封信交给 Theo。","Hand this letter to Theo.")
        else:
            caption.text=Book.LINES.radio[row][locale]
    elif active_tag>=0:
        caption.text=paper._tr("找同件号的信封。","Find the envelope with that number.") if envelopes else paper._tr("核对寄件方，找同件号的包裹。","Check the sender and match the parcel number.")
    elif envelopes:
        caption.text=paper._tr("找出姑妈寄给 Theo 的信。","Find the letter from Theo’s aunt.")
    else:
        caption.text=paper._tr("核对寄件方，找出 Arthur 的包裹。","Check the sender to find Arthur’s parcel.")

func _pack_selection()->void:
    _put_away(chosen)

func _reject(reason:String)->void:
    _drop_selection()
    caption.text=reason
    caption.add_theme_color_override("font_color",Color("8d4026"))

func _put_away(item:Transfer.Source)->void:
    if paper.locked:return
    var conflict:=_row_conflict(item)
    if not conflict.is_empty():
        _reject(conflict)
        return
    if not is_instance_valid(item):
        _reject(paper._tr("先选一件邮件。","Choose an item first."))
        return
    var id:String=item.get_meta("claim")
    if register!=null and envelopes and active_tag<0:
        _reject(paper._tr("先选签收单上的记录。","Select a receipt entry first."))
        return
    if id!=str(order.correct):
        _reject(Book.NOTES[paper.event_id][Book.RETURNED[id]][locale])
        return
    var before:Dictionary=paper.answer.duplicate(true)
    if register!=null:
        _set_row(Book.RETURNED[id])
        paper.answer.claim_piece=id
        paper.answer.seen=[0]
        paper.answer.ties=[Book.TICKETS[id],id]
    else:paper.answer.choice=id
    # The bag and its register share one verified write. On failure the
    # highlighted item must still belong to the uncommitted register.
    await paper._submit()
    if is_inside_tree() and is_instance_valid(paper) and not paper.locked:
        paper.answer=before
        if register!=null:
            caption.text=paper.notice.text
            paper.notice.text=""

func _drop_selection()->void:
    chosen=null
    _refresh()

func _notification(what:int)->void:
    if what!=NOTIFICATION_DRAG_END or not is_inside_tree():return
    if holding_piece and is_instance_valid(chosen) and not is_drag_successful():_drop_selection()
    holding_piece=false

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or paper.locked:return
    if event is InputEventMouseButton:pressed_by_mouse=true
    elif event is InputEventKey:pressed_by_mouse=false
    if register!=null and (register.lens.visible or register.pencilling):return
    var right:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed
    if not right and not event.is_action_pressed("ui_cancel"):return
    var viewport:=get_viewport()
    if viewport.gui_is_dragging():
        viewport.gui_cancel_drag()
        viewport.set_input_as_handled()
    elif chosen!=null:
        _drop_selection()
        viewport.set_input_as_handled()

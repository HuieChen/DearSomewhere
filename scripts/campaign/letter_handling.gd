extends Control
## Each pair is the thing in the player's hand and the part of the desk it belongs on.
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const LetterPocket = preload("res://scripts/campaign/letter_pull.gd")
const WORK := {
    "rae":[["rae_folded","rae_closed"]],
    "portfolio":[["carton_lid","packed_carton"],["stamp","application_parcel"]],
    "returned_mayor":[["cici_sheet","cici_open"],["flap","cici_open"],["stamp","cici_closed"]],
    "future_self":[["folded","ordinary_closed"],["folded","ordinary_closed"],["folded","ordinary_closed"]],
    "old_quarrel":[["folded","ordinary_closed"],["flap","ordinary_closed"]],
    "maya_private":[["private_verso","fold"],["folded","thanks_open"],["flap","thanks_open"],["stamp","thanks_closed"]],
    "solmere":[["folded","unfold"],["pin","thanks_sheet"]],
    "dog_gift":[["carton_lid","packed_carton"],["band","parcel"],["tag","parcel"]],
    "cover_letter":[["zhou_sheet","application_box"],["zhou_note","application_box"],["lid","parcel"],["stamp","application_parcel"]],
    "somewhere":[["personal_sheet","fold"],["folded","collage_empty"],["flap","collage_empty"],["pencil","collage_closed"],["collage_closed","outbox"]]
}
const SOURCE := Rect2(70, 72, 335, 260)
const DEST := Rect2(454, 44, 520, 311)
const OUTGOING_ENVELOPE := Vector2(402,278)
const SLOT_SIZE := Vector2(OUTGOING_ENVELOPE.x+14,34)
const PACKED_SOURCE := Rect2(52, 92, 366, 244)
const PACKED_DEST := Rect2(482, 92, 366, 244)
const CENTRE := Rect2(169, 0, 698, 400)
const INSERT_SHEET := Rect2(36, 84, 414, 288)
const INSERT_ENVELOPE := Rect2(490, 31, 382, 391)
# On the writing desk the tall reply and its pocket can move closer together.
# Keep the pocket at this scale until the flap has been folded over.
const REPLY_ENVELOPE := Rect2(457,-3,448,459)
const TOWN_SHEET := Rect2(168,-18,700,436)
const GiftCarton = preload("res://scripts/campaign/gift_parcel.gd")
const Marks=preload("res://scripts/campaign/postal_marks.gd")
const ReceiptLens=preload("res://scripts/ui/inspection_loupe.gd")
const PAW_CENTER := Vector2(.5,.34)
const LENS_SIZE:=Vector2(160,160)
var pin_paper:=Rect2()
var pin_ratio:=.5
var receipt_lens:Control
var dock_quad:=PackedVector2Array()
var loose_quad:=PackedVector2Array()
var loose_mark:Polygon2D
signal handled
var from_piece: Button
var to_piece: Button
var base_position: Vector2
var down_at: Vector2
var tracking := false
var moving := false
var held := false
var caption: String
var localized: Callable
var folded_stock: String
var public_signoff := ""
var packed_contents: Callable
var closing_carton := false
var writer:String
var paper_tint := Color.WHITE
var writing_contact: Label
var host_sound: Node
var crease := false
var unfolding := false
var moving_art: Control
var fold_art: Control
var fold_clip: Control
var lifted_ink: Control
var motion: Tween
var committing := false
var packing_step := 0
var placement_cue := "letter_settle"
var hinge_amount := 0.0
var postage := false
var inserting := false
var boxing := false
var fold_line := 0.0
var envelope_mouth := Vector2.ZERO
var inside_mouth:=false
var mail_slot:=Rect2()
var insert_bounds:=Rect2()
var envelope_bounds := Rect2()
var envelope_face: Control
var insert_cue: Control
var stamp_guide: Control
var reusable_envelope: LetterPocket
var envelope_period := 1
var contact_played := false
var dispatching := false

func _ready() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    set_process_input(false)

func configure(event_id: String, index: int, words: String, tr_text: Callable, sound: Node, outbox_item := "", display_only:=false) -> void:
    writer=event_id
    localized = tr_text
    host_sound = sound
    caption = words
    if event_id == "future_self": envelope_period = 0
    paper_tint = Mail.letter_tint(event_id,index if event_id=="future_self" else 0)
    folded_stock = str(WORK[event_id][0][0])
    if event_id=="solmere":folded_stock="thanks_sheet"
    if event_id=="future_self":folded_stock="jo_sheet"
    if event_id=="old_quarrel":folded_stock="cici_sheet"
    dispatching = not outbox_item.is_empty()
    var parcel := outbox_item in ["parcel","application_parcel"]
    var pair: Array = [outbox_item,"dispatch_tray" if parcel else "outbox"] if dispatching else WORK[event_id][index]
    var source: String = pair[0]
    var destination: String = pair[1]
    packing_step = index
    placement_cue = _material_cue(source, destination)
    postage = source in ["stamp","tag"]
    crease = destination in ["fold","unfold"] or source == "flap"
    unfolding = destination == "unfold"
    inserting = event_id=="rae" or (source in ["folded","cici_sheet","zhou_sheet","zhou_note"]
        and destination in ["ordinary_closed","cat_closed","cici_open","thanks_open","zhou_open","collage_empty"])
    boxing = destination=="application_box"
    closing_carton = source=="carton_lid"
    var source_rect := INSERT_SHEET if inserting else SOURCE
    var target_rect := INSERT_ENVELOPE if inserting else DEST
    if inserting and destination=="cici_open":target_rect=REPLY_ENVELOPE
    if event_id=="somewhere" and source=="pencil":
        target_rect.position.x-=112 # Leave the loupe on its usual patch of wood.
    if closing_carton:
        source_rect = PACKED_SOURCE
        target_rect = PACKED_DEST
    if source=="pin":
        source_rect=Rect2(SOURCE.get_center()-Vector2(31,32),Vector2(62,64))
        target_rect=TOWN_SHEET
    if source=="loupe":source_rect=Rect2(SOURCE.get_center()-LENS_SIZE*.5,LENS_SIZE)
    if dispatching and parcel:
        target_rect.position.x -= 68
    # The stamp and its hit area follow the envelope. Leave the upper
    # corner clear of the resting magnifier, including its handle.
    if postage or source in ["band","lid"] or boxing:
        target_rect.position.x -= 88
    if dispatching and not parcel:
        # Align the right edge with the parcel tray. Move the envelope
        # with it to keep the crane clear of both the slot and the lens.
        source_rect=Rect2(SOURCE.get_center()-Vector2(68,0)-OUTGOING_ENVELOPE*.5,OUTGOING_ENVELOPE)
        target_rect.position.x-=92
    if postage:
        var extent:=Vector2(110,68) if source=="tag" else Vector2(86,86)
        source_rect=Rect2(SOURCE.get_center()-extent*.5,extent)
    if event_id=="rae":
        source_rect=Mail.RAE_ENCLOSURE
        target_rect=Mail.RAE_ENVELOPE
    var receiver: Control
    if source=="flap" and destination=="ordinary_closed":
        # Same pocket, same position as the preceding insert. Only the triangular
        # flap pivots. The glued seams and the body never enter a sheet fold.
        fold_art=_render(self,"standard_envelope",INSERT_ENVELOPE)
        var body:=fold_art.get_transform()*reusable_envelope.bounds
        var height:=body.size.y*.50
        source_rect=Rect2(body.position-Vector2(0,height),Vector2(body.size.x,height))
        target_rect=body
        fold_line=height
    elif crease:
        var paper_rect := CENTRE
        if source=="private_verso":paper_rect=Rect2(146,-30,744,460)
        if source=="folded":paper_rect=TOWN_SHEET
        if source=="flap":paper_rect=REPLY_ENVELOPE if destination=="cici_open" else INSERT_ENVELOPE
        var paper_role := destination if source == "flap" else source
        # Use both halves of the actual sheet. Inserting a folded letter
        # elsewhere still uses the cropped stock.
        fold_art = _render(self, folded_stock if unfolding else paper_role, paper_rect)
        fold_line = paper_rect.size.y*.5
        if source=="flap":
            var outline:=_mail_outline(fold_art)
            var seam:=.35 if destination=="thanks_open" else (.41 if destination=="cici_open" else .39)
            fold_line=outline.position.y-paper_rect.position.y+outline.size.y*seam
        source_rect = Rect2(paper_rect.position, Vector2(paper_rect.size.x, fold_line))
        target_rect = Rect2(paper_rect.position + Vector2(0,fold_line), Vector2(paper_rect.size.x, paper_rect.size.y-fold_line))
        if unfolding:
            var edges := _mail_outline(fold_art)
            var axis := paper_rect.position.y + fold_line
            source_rect = Rect2(edges.position.x,axis,edges.size.x,edges.end.y-axis)
            target_rect = Rect2(edges.position,Vector2(edges.size.x,axis-edges.position.y))
            _prepare_fold()
            _pose_fold(0.0)
    else:
        var receiver_role := destination
        if inserting and destination in ["cat_closed","ordinary_closed"]:
            receiver_role = "cat_pocket" if destination=="cat_closed" else "standard_envelope"
        receiver = _render(self, receiver_role, target_rect)
        if source=="pin":
            pin_paper=_mail_outline(receiver)
            target_rect=pin_paper.grow(12.0)
        elif source=="loupe":
            # Aim at the print itself while leaving enough room to grip the handle.
            target_rect=Rect2(target_rect.position+target_rect.size*PAW_CENTER-Vector2(84,84),Vector2(168,168))
        if dispatching:
            var drop_size := Vector2(368,264) if parcel else SLOT_SIZE+Vector2(0,24)
            target_rect = Rect2((target_rect.get_center()+Vector2(0,15) if parcel else mail_slot.get_center())-drop_size*.5,drop_size)
        if boxing:
            envelope_bounds=Rect2(target_rect.position+Vector2(49,74),target_rect.size-Vector2(98,146))
            target_rect=envelope_bounds
        if inserting:
            var outline := receiver.get_transform() * reusable_envelope.bounds if reusable_envelope else _mail_outline(receiver)
            # On the open crane envelope the folded wing projects to the
            # left of the pocket. Centre the insert between the glued seams.
            if destination=="thanks_open":
                var wing:=outline.size.x*.165
                outline.position.x+=wing
                outline.size.x-=wing
            envelope_bounds = outline
            var lip := .23 if reusable_envelope else (.39 if destination == "collage_empty" else .41)
            if destination=="thanks_open":lip=.35
            envelope_mouth = Vector2(outline.get_center().x, outline.position.y + outline.size.y * lip)
            target_rect = Rect2(outline.position + Vector2(0, outline.size.y * .16), Vector2(outline.size.x, outline.size.y * .84))
            if destination=="rae_closed":
                envelope_mouth=Vector2(outline.get_center().x,outline.position.y+outline.size.y*.64)
                target_rect=Rect2(outline.position+outline.size*Vector2(.15,.09),outline.size*Vector2(.70,.57))
        if postage:
            dock_quad=receiver.get_transform()*_mark_on(receiver,destination)
            target_rect=Rect2(dock_quad[0],Vector2.ZERO)
            for v in dock_quad:target_rect=target_rect.expand(v)
            target_rect=target_rect.grow(9)
    to_piece = _handle("SequenceTarget", target_rect, caption)
    from_piece = _handle("SequenceAction", source_rect, caption)
    if postage and not display_only:
        _prepare_stamp_guide(target_rect.get_center())
        from_piece.mouse_entered.connect(_guide_postage)
        from_piece.mouse_exited.connect(_guide_postage)
    if unfolding and not display_only:
        from_piece.draw.connect(_draw_free_edge)
        # Let the loose edge settle once. Grabbing it cancels this movement.
        motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        motion.tween_method(_pose_fold,0.0,.18,.21)
        motion.tween_method(_pose_fold,.18,0.0,.32)
        from_piece.mouse_entered.connect(_lift_edge)
        from_piece.mouse_exited.connect(_lift_edge)
    if inserting: from_piece.z_index = 1
    # The carton wall draws at 3. Loose papers clear it until they land.
    if closing_carton or boxing:
        from_piece.z_index = 4
    if not crease:
        moving_art = _render(from_piece, source, Rect2(Vector2.ZERO, source_rect.size))
    if dispatching:
        Marks.print_mark(moving_art,writer,_mark_on(moving_art,source))
    if inserting:
        # Fit the visible paper, not its much wider invisible handhold.
        var paper := _insert_paper_bounds()
        var paper_fit := minf(1.0,envelope_bounds.size.x*.92/paper.size.x)
        if writer!="rae":
            var room:=envelope_bounds.end.y-envelope_mouth.y-12
            paper_fit=minf(paper_fit,room/paper.size.y)
            moving_art.pivot_offset=paper.get_center()
        moving_art.scale *= paper_fit
        insert_bounds=_insert_paper_bounds(true)
        _mount_envelope_face(receiver)
        if writer=="future_self":
            var label:=Label.new()
            label.name="LetterPeriod"
            label.text=Mail.period_name(index,localized.call("中","en")=="en")
            label.add_theme_font_override("font",UI.ACTION_FONT)
            label.add_theme_font_size_override("font_size",25)
            label.add_theme_color_override("font_color",Color("593e32"))
            label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            label.mouse_filter=MOUSE_FILTER_IGNORE
            var frame:=moving_art.get_transform().affine_inverse()*_insert_paper_bounds()
            UI.place(label,moving_art,Rect2(frame.get_center()-Vector2(frame.size.x*.5,21),Vector2(frame.size.x,42)))
    if boxing:
        moving_art.scale*=_box_sheet_fit(envelope_bounds.size)
        moving_art.pivot_offset=moving_art.size*.5
        GiftCarton.packing_front(receiver.get_node("ApplicationBoxFloor"))
    if display_only:
        # Stop after the same folds, fitted inserts and postage as the
        # playable desk. The parent viewport never accepts GUI input.
        return
    if crease:
        _focus_art(from_piece,fold_art)
        _focus_art(to_piece,fold_art)
    else:
        _focus_art(from_piece,moving_art)
        _focus_art(to_piece,receiver)
    base_position = from_piece.position
    from_piece.gui_input.connect(_press_source)
    if pin_paper.has_area():
        to_piece.gui_input.connect(func(event:InputEvent):
            if held and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
                _pin_at(to_piece.position.x+event.position.x))
    from_piece.pressed.connect(func(): _pick())
    to_piece.pressed.connect(func():
        if held: _place()
        elif not committing:
            from_piece.grab_focus()
            if crease:
                _prepare_fold()
                _pose_fold(.14)
            elif is_instance_valid(moving_art):
                moving_art.position.y = -5
            _return_piece(false))
    _describe_handles()

func use_counter_lens(rest:Rect2)->void:
    var local:=get_global_transform().affine_inverse()*rest
    base_position=local.position
    from_piece.position=base_position
    from_piece.size=local.size
    moving_art.size=local.size
    receipt_lens.size=local.size

func _focus_art(button:Button, art:CanvasItem)->void:
    button.set_meta("owns_interaction_feedback",true)
    button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    button.focus_entered.connect(_shade_art.bind(art,Color(1.12,1.09,1.03)))
    button.focus_exited.connect(_shade_art.bind(art,Color.WHITE))

func _shade_art(art:CanvasItem,tint:Color)->void:
    art.modulate=tint
    if art==fold_art and is_instance_valid(fold_clip):
        fold_clip.get_child(0).modulate=tint

func _mail_outline(receiver: Control) -> Rect2:
    var mail := receiver.get_child(0) as Control
    return receiver.get_transform() * mail.get_transform() * Mail.stock_bounds(mail)

func _mount_envelope_face(receiver: Control) -> void:
    if reusable_envelope:
        reusable_envelope.front.reparent(self)
        reusable_envelope.front.name = "EnvelopeFront"
    else:
        # Repeat just the front of the supplied open envelope over the moving paper.
        envelope_face = Control.new()
        envelope_face.name = "EnvelopeFront"
        envelope_face.mouse_filter = MOUSE_FILTER_IGNORE
        envelope_face.clip_contents = true
        UI.place(envelope_face, self, Rect2(0, envelope_mouth.y, size.x, size.y - envelope_mouth.y))
        var face := receiver.duplicate() as Control
        envelope_face.add_child(face)
        face.position = receiver.position - envelope_face.position
    insert_cue = Control.new()
    insert_cue.name = "EnvelopeMouthCue"
    insert_cue.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(insert_cue, self, Rect2(Vector2.ZERO, size))
    insert_cue.draw.connect(_draw_insert_cue)

func _insert_paper_bounds(settled := false) -> Rect2:
    var pickup_position := moving_art.position
    var pickup_rotation := moving_art.rotation
    if settled:
        moving_art.position=Vector2.ZERO
        moving_art.rotation=0.0
    var stock := moving_art.get_child(0) as Control
    var result: Rect2
    if writer=="rae":
        result=moving_art.get_transform()*Rect2(Vector2.ZERO,stock.size)
    elif stock.clip_contents:
        # The folded sheet is the portion of the source stock inside this clip.
        var fold_art := stock.get_child(0) as Control
        var leaf := fold_art.get_child(0) as Control
        var paper := (fold_art.get_transform()*leaf.get_transform()*Mail.stock_bounds(leaf)).intersection(Rect2(Vector2.ZERO,stock.size))
        result = moving_art.get_transform() * stock.get_transform() * paper
    else:result = moving_art.get_transform()*stock.get_transform()*Mail.stock_bounds(stock)
    if settled:
        moving_art.position=pickup_position
        moving_art.rotation=pickup_rotation
    return result

func _draw_insert_cue() -> void:
    if committing or writer=="rae":return
    var ink := Color("926039") if writer=="maya_private" else Color("eed8ae")
    ink.a = .95 if held else .78
    var end:=envelope_mouth-Vector2(0,8)
    var start:=end+Vector2(-40,-26)
    var shaft:=Curve2D.new()
    shaft.add_point(start,Vector2.ZERO,Vector2(24,-5))
    shaft.add_point(end,Vector2(-10,-13))
    insert_cue.draw_polyline(shaft.tessellate(5, 2.0), ink, 2.6, true)
    var direction := -shaft.get_point_in(1).normalized()
    var across := Vector2(-direction.y, direction.x)
    var wing := end - direction * 11.0
    var head := Curve2D.new()
    head.add_point(wing + across * 6.0, Vector2.ZERO, direction * 4.0)
    head.add_point(end, across * 1.5, -across * 1.5)
    head.add_point(wing - across * 6.0, direction * 4.0)
    insert_cue.draw_polyline(head.tessellate(5, 2.0), ink, 2.6, true)

func _handle(id: String, rect: Rect2, words: String) -> Button:
    var button := Button.new()
    button.name = id
    button.flat = true
    button.accessibility_name = words
    button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    Desk.bare(button)
    if inserting:
        button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    UI.place(button, self, rect)
    return button

func _mark_on(art:Control,role:String)->PackedVector2Array:
    if role in ["parcel","application_parcel"]:return Marks.on_carton(art.size,role=="parcel")
    var paper:=art.get_child(0) as Control
    var printed:=paper.get_transform()*Mail.stock_bounds(paper)
    # The paper crane extends 22% above the envelope. Keep the whole stamp
    # between the upper edge of the flap and the crease, also while held.
    return Marks.on_paper(printed,.42 if role=="thanks_closed" else .24)

func _pose_mark(fraction:float)->void:
    var quad:=PackedVector2Array()
    var offset:=from_piece.size*.5-to_piece.get_rect().get_center()
    for i in 4:quad.append(loose_quad[i].lerp(dock_quad[i]+offset,fraction))
    loose_mark.polygon=quad

func _prepare_stamp_guide(center: Vector2) -> void:
    stamp_guide=Control.new()
    stamp_guide.name="StampCorners"
    stamp_guide.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(stamp_guide,self,Rect2(center-to_piece.size*.5,to_piece.size))
    stamp_guide.draw.connect(func():
        for i in 4:
            var v:=dock_quad[i]-stamp_guide.position
            var line:=PackedVector2Array([v+dock_quad[i].direction_to(dock_quad[(i+1)%4])*10,v,v+dock_quad[i].direction_to(dock_quad[(i+3)%4])*10])
            stamp_guide.draw_polyline(line,Color("614127"),4.0,true)
            stamp_guide.draw_polyline(line,Color("fff3cf"),2.0,true))
    stamp_guide.hide()

func _guide_postage() -> void:
    stamp_guide.visible = not committing and (held or from_piece.is_hovered())
    stamp_guide.modulate.a = 1.0 if held else .75

func _draw_free_edge() -> void:
    if not is_instance_valid(fold_clip) or fold_clip.scale.y >= 0.0: return
    # The upper leaf casts a short shadow on the paper immediately below it.
    # The penumbra widens as the edge rises and disappears after it turns over.
    var y := -fold_clip.scale.y*to_piece.size.y
    var width := from_piece.size.x
    var depth := minf(from_piece.size.y-y,5.0+sin(hinge_amount*PI)*13.0)
    var opacity := .31*clampf(-fold_clip.scale.y*2.2,0.0,1.0)
    for band in 6:
        var top := y+depth*band/6.0
        var strength := 1.0-float(band)/6.0
        from_piece.draw_rect(Rect2(1,top,width-2,depth/6.0),Color(.30,.17,.08,opacity*strength*strength))

func _lift_edge() -> void:
    if held or tracking or committing: return
    if motion != null and motion.is_valid(): motion.kill()
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(_pose_fold,hinge_amount,.17 if from_piece.is_hovered() else 0.0,.11)

func _material_cue(source: String, destination: String) -> String:
    if destination == "outbox" or destination == "file": return "letter_slot"
    if destination in ["application_box","parcel","packed_carton","dispatch_tray"] or source=="lid": return "letter_wood"
    if source == "stamp": return "letter_postage"
    if source == "flap": return "letter_seal"
    if destination in ["fold","unfold"]: return "letter_fold"
    if source == "pencil": return "letter_address"
    if destination == "parcel" or source == "loupe": return "letter_wood"
    return "letter_slide"

func _describe_handles() -> void:
    var instruction: String
    if inserting:
        instruction = localized.call("把信纸滑进开口", "Slide the paper into the opening") if held else localized.call("拿起信纸", "Pick up the paper")
        insert_cue.queue_redraw()
    elif crease:
        instruction = localized.call("把上沿带到下沿", "Bring the top edge down")
        if WORK[writer][packing_step][0]=="flap":instruction=localized.call("合上封舌","Close the flap")
        if unfolding: instruction = localized.call("把下沿往上展开", "Lift the lower edge up")
    elif postage:
        _guide_postage()
        instruction = localized.call("把标签贴到箱侧","Stick the tag on the side") if writer=="dog_gift" else localized.call("把邮票贴在预留的位置", "Set the stamp within the corner marks")
    elif held:
        instruction = caption
    elif is_instance_valid(receipt_lens):
        instruction=localized.call("用放大镜看爪印","Look at the paw print through the glass")
    else:
        instruction = localized.call("先拿起左边的物件", "Pick up the item on the left")
    from_piece.accessibility_name = caption if instruction==caption else caption + " · " + instruction
    to_piece.accessibility_name = caption + " · " + str(localized.call("放在这里","Place here"))

func _prepare_fold() -> void:
    if reusable_envelope or is_instance_valid(fold_clip): return
    # Keep the receiving half on the wood. Only the lifted half hinges at the crease.
    var original := fold_art.get_rect()
    var lift_y := 0.0
    var fixed_y := fold_line
    var lift_height := fold_line
    var fixed_height := original.size.y-fold_line
    var lifted := fold_art.duplicate() as Control
    lifted.name = "LiftedStock"
    # One-sided ink is revealed as the flap turns face-up.
    var ink_name := "OwnLetterFace"
    if unfolding:ink_name="DogImpression" if writer=="mayor" else "PublicLetterSignoff"
    lifted_ink=lifted.find_child(ink_name,true,false) as Control
    var stationary := Control.new()
    stationary.name = "FixedStock"
    stationary.clip_contents = true
    stationary.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(stationary,self,Rect2(original.position+Vector2(0,fixed_y),Vector2(original.size.x,fixed_height)))
    fold_art.reparent(stationary,false)
    fold_art.position = Vector2(0,-fixed_y)
    fold_clip = Control.new()
    fold_clip.name = "FoldHinge"
    fold_clip.clip_contents = true
    fold_clip.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(fold_clip,self,Rect2(original.position+Vector2(0,lift_y),Vector2(original.size.x,lift_height)))
    fold_clip.pivot_offset = Vector2(original.size.x*.5,lift_height)
    UI.place(lifted,fold_clip,Rect2(0,-lift_y,original.size.x,original.size.y))

func _pose_fold(amount: float) -> void:
    hinge_amount = amount
    if crease and reusable_envelope:
        reusable_envelope._pose(1.0-amount)
        return
    if unfolding and is_instance_valid(from_piece):from_piece.queue_redraw()
    var folded := 1.0-amount if unfolding else amount
    var edge := cos(folded * PI)
    if is_instance_valid(lifted_ink): lifted_ink.visible = edge >= 0.0
    # A narrow reveal at the free edge gives the fingers a place to lift.
    if unfolding and edge < 0.0: edge *= .925
    fold_clip.scale.y = (-1.0 if edge < 0.0 else 1.0)*maxf(absf(edge),.035)
    fold_clip.modulate = Color.WHITE.lerp(Color("d6c2a8"),sin(folded*PI)*.6+folded*.4)

func _pick() -> void:
    if committing or held: return
    if motion != null and motion.is_valid(): motion.kill()
    host_sound.play("letter_lift")
    held = true
    if crease:
        _prepare_fold()
        if unfolding and not moving: _pose_fold(.19)
    if reusable_envelope and not crease:
        motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        motion.tween_method(reusable_envelope._pose,reusable_envelope.fold_position,1.0,.18)
    if is_instance_valid(moving_art):
        moving_art.position = Vector2(0,-7)
        moving_art.rotation = -.028
    _describe_handles()
    queue_redraw()
    if not moving: to_piece.grab_focus()

func _place() -> void:
    if committing or not held: return
    committing = true
    tracking = false
    moving = false
    set_process_input(false)
    from_piece.mouse_filter = MOUSE_FILTER_IGNORE
    to_piece.mouse_filter = MOUSE_FILTER_IGNORE
    if motion != null and motion.is_valid(): motion.kill()
    motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if crease:
        motion.tween_method(_pose_fold,hinge_amount,1.0,lerpf(.22,.065,hinge_amount))
    elif inside_mouth:
        # The player's stroke has already crossed the lip. Never pull the
        # sheet out to replay the two-click animation.
        insert_cue.queue_redraw()
        _contact()
        var depth:float=-18.0 if writer=="somewhere" else 6.0
        motion.tween_property(from_piece,"position:y",envelope_mouth.y-insert_bounds.position.y+depth,.14)
    elif inserting:
        insert_cue.queue_redraw()
        if reusable_envelope: reusable_envelope._pose(1.0)
        # Clear the closed side first, then move above the top mouth. Only the
        # vertical leg is occluded by the front. A diagonal tween used to make
        # the sheet appear to pass straight through the left glued seam.
        # Settled paper bounds exclude the seven-pixel pickup lift and rotation.
        var paper := _insert_paper_bounds(true)
        var clear_y := minf(from_piece.position.y,envelope_mouth.y-paper.end.y-12.0)
        var clear := Vector2(from_piece.position.x,clear_y)
        var above := Vector2(envelope_mouth.x-paper.get_center().x,clear_y)
        motion.tween_property(from_piece,"position",clear,minf(.12,from_piece.position.distance_to(clear)/1800.0))
        motion.tween_property(moving_art,"rotation",0.0,.09)
        motion.tween_property(moving_art,"position",Vector2.ZERO,.09)
        motion.chain().tween_property(from_piece,"position",above,minf(.14,clear.distance_to(above)/1600.0))
        motion.chain().tween_callback(func():from_piece.z_index=0)
        var lip := Vector2(above.x,envelope_mouth.y-paper.end.y)
        motion.chain().tween_property(from_piece,"position",lip,minf(.10,above.distance_to(lip)/1250.0))
        motion.chain().tween_callback(_contact)
        var depth:float=-18.0 if writer=="somewhere" else 6.0
        motion.chain().tween_property(from_piece,"position",Vector2(above.x,envelope_mouth.y-paper.position.y+depth),.24 if writer=="rae" else .13)

    elif boxing:
        var target:=envelope_bounds.position+_box_sheet_center(envelope_bounds.size,packing_step)-moving_art.size*.5
        motion.tween_property(from_piece,"position",target,.28)
        motion.tween_property(moving_art,"rotation",0.0,.20)
        motion.tween_property(moving_art,"position",Vector2.ZERO,.20)
        motion.chain().tween_callback(func():from_piece.z_index=0)
    else:
        var target := to_piece.position + (to_piece.size - from_piece.size) * .5
        if dispatching and mail_slot.has_area():
            # Land the bottom edge on the actual slit in the wood.
            target=mail_slot.get_center()-from_piece.size*Vector2(.5,1.0)
        if pin_paper.has_area():
            # Pin the unused margin, never the children's words or signature.
            moving_art.queue_redraw()
            target = pin_paper.position + pin_paper.size*Vector2(pin_ratio,.058)-from_piece.size*.5+Vector2(0,5)
        elif is_instance_valid(receipt_lens):
            target += receipt_lens.size*(Vector2(.5,.5)-ReceiptLens.CENTER)
        motion.tween_property(from_piece,"position",target,.16)
        motion.tween_property(moving_art,"rotation",0.0,.16)
        # Set down the lifted object before centering the lens or seating the tack.
        if postage or pin_paper.has_area() or is_instance_valid(receipt_lens):
            motion.tween_property(moving_art,"position",Vector2.ZERO,.16)
        if postage:
            motion.tween_method(_pose_mark,0.0,1.0,.16)
            var tint:=moving_art.modulate
            motion.chain().tween_callback(_contact)
            motion.chain().tween_property(moving_art,"modulate",tint*Color(.90,.85,.75),.055)
            motion.chain().tween_property(moving_art,"modulate",tint,.10)
        elif dispatching:
            if mail_slot.has_area():
                # Envelope and stamp move as a single piece. Only clip after
                # contact, so the raised corner can pass over the wooden rim.
                motion.tween_property(moving_art,"position",Vector2.ZERO,.16)
                motion.chain().tween_callback(func():
                    from_piece.clip_contents=true
                    _contact())
                motion.chain().tween_property(moving_art,"position:y",moving_art.size.y+2.0,.21).set_ease(Tween.EASE_IN_OUT)
            else:
                motion.tween_property(moving_art,"position",Vector2.ZERO,.16)
                motion.chain().tween_callback(_contact)
        elif not closing_carton and not is_instance_valid(receipt_lens) and not pin_paper.has_area():
            motion.tween_property(moving_art,"modulate:a",.18 if placement_cue in ["letter_slide","letter_slot"] else .83,.16)
    if inserting and reusable_envelope and (writer=="rae" or (writer=="future_self" and packing_step==2)):
        motion.chain().tween_callback(from_piece.hide)
        motion.chain().tween_method(reusable_envelope._pose,1.0,0.0,.26)
    if postage:
        stamp_guide.hide()
    elif not inserting and not dispatching:
        motion.chain().tween_callback(_contact)
    if is_instance_valid(receipt_lens):
        motion.chain().tween_interval(.48)
    elif pin_paper.has_area():
        motion.chain().tween_interval(.28)
    if is_instance_valid(writing_contact):
        motion.chain().tween_property(writing_contact,"visible_ratio",1.0,.23)
        motion.chain().tween_interval(.12)
    motion.chain().tween_callback(func(): handled.emit())

func _contact() -> void:
    if contact_played: return
    contact_played = true
    host_sound.play(placement_cue)

func _return_piece(play_feedback: bool = true) -> void:
    pin_ratio=.5
    inside_mouth=false
    held = false
    tracking = false
    moving = false
    var withdrawing:=inserting and from_piece.z_index==0
    if boxing:from_piece.z_index=4
    set_process_input(false)
    if motion != null and motion.is_valid(): motion.kill()
    motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if withdrawing:
        motion.tween_property(from_piece,"position:y",envelope_mouth.y-insert_bounds.end.y-6,.11)
        motion.chain().tween_callback(func():from_piece.z_index=1)
        motion.chain()
    motion.tween_property(from_piece,"position",base_position,.14)
    if is_instance_valid(fold_clip):
        motion.tween_method(_pose_fold,hinge_amount,0.0,.14)
    if reusable_envelope:
        motion.tween_method(reusable_envelope._pose,reusable_envelope.fold_position,.78 if writer=="rae" else 1.0,.14)
    if is_instance_valid(moving_art):
        motion.tween_property(moving_art,"position",Vector2.ZERO,.14)
        motion.tween_property(moving_art,"rotation",0.0,.14)
    if play_feedback: motion.chain().tween_callback(func():host_sound.play("letter_return"))
    _describe_handles()
    queue_redraw()

func _press_source(event: InputEvent) -> void:
    if committing: return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        tracking = true
        moving = false
        # gui_input reports position in the button, while _input reports it in the viewport.
        var viewport_point: Vector2 = from_piece.get_global_transform_with_canvas() * event.position
        down_at = get_global_transform_with_canvas().affine_inverse() * viewport_point
        set_process_input(true)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and (tracking or held) and not committing:
        _return_piece(false)

func _pin_at(at_x:float)->void:
    pin_ratio=clampf((at_x-pin_paper.position.x)/pin_paper.size.x,.17,.83)

func _guide_sheet(point:Vector2)->void:
    var center:=from_piece.position+insert_bounds.get_center()
    var lip:=envelope_mouth.y
    var distance:=absf(center.x-envelope_mouth.x)
    var aligned:=distance<=envelope_bounds.size.x*(.24 if inside_mouth else .17)
    var bottom:=center.y+insert_bounds.size.y*.5
    # Once within the pocket the paper must clear its lip before going sideways.
    inside_mouth=bottom>=lip-5.0 and (inside_mouth or (aligned and point.y<=envelope_bounds.end.y+15.0))
    from_piece.z_index=0 if inside_mouth else 1
    moving_art.position=Vector2.ZERO if inside_mouth else Vector2(0,-7)
    moving_art.rotation=0.0 if inside_mouth else -.028
    if not inside_mouth:return
    if reusable_envelope:reusable_envelope._pose(1.0)
    from_piece.position.x=envelope_mouth.x-insert_bounds.get_center().x
    # Leave a finger-width of visible paper for a player who pulls back.
    from_piece.position.y=clampf(from_piece.position.y,lip-insert_bounds.end.y,lip-insert_bounds.position.y-minf(38.0,insert_bounds.size.y*.48))

func _drop_fits(point:Vector2)->bool:
    var landing:=to_piece.get_rect()
    if inside_mouth and landing.grow(15.0).has_point(point):return true
    if crease:
        # Judge a stroke by the crease it crossed, not a hidden far boundary.
        # Returning to the starting half or pulling off the side cancels.
        var direction := -1.0 if unfolding else 1.0
        var axis := landing.end.y if unfolding else landing.position.y
        var travel := (point.y-down_at.y)*direction
        if (point.y-axis)*direction < 0.0 or travel < 18.0:return false
        return point.x >= landing.position.x-10.0 and point.x <= landing.end.x+10.0
    if postage or pin_paper.has_area() or is_instance_valid(receipt_lens):
        var contact:=base_position+(point-down_at)+moving_art.get_transform()*(from_piece.size*.5)
        if is_instance_valid(receipt_lens):
            contact+=moving_art.get_transform().basis_xform(receipt_lens.size*(ReceiptLens.CENTER-Vector2(.5,.5)))
        if not landing.has_point(point) and not landing.has_point(contact):return false
        if pin_paper.has_area():_pin_at(contact.x)
        return true
    return landing.has_point(point)

func _input(event: InputEvent) -> void:
    if not tracking or committing: return
    var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position if event is InputEventMouse else Vector2.ZERO
    var released:bool = event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed
    # A fast lift can deliver the last position only with button-up.
    if event is InputEventMouseMotion or (released and not event.canceled):
        if not moving and down_at.distance_to(point) > 7 and (not released or crease or inserting):
            moving = true
            _pick()
        if moving:
            if crease:
                var travel := (down_at.y-point.y) if unfolding else (point.y-down_at.y)
                _pose_fold(clampf(travel/maxf(from_piece.size.y*.96,1.0),0,1))
            else:
                from_piece.position = base_position + point-down_at
                if inserting and writer!="rae":_guide_sheet(point)
            queue_redraw()
            get_viewport().set_input_as_handled()
    if released:
        tracking = false
        set_process_input(false)
        if not moving: return
        get_viewport().set_input_as_handled()
        if not event.canceled and _drop_fits(point):
            _place()
        else:
            _return_piece()

func _box_sheet_fit(floor_size:Vector2)->float:
    var room:=floor_size-Vector2(16,16)
    return minf(1.0,minf(room.x*.66/SOURCE.size.x,room.y/SOURCE.size.y))

func _box_sheet_center(floor_size:Vector2,index:int)->Vector2:
    return floor_size*Vector2(.34 if index==0 else .66,.5)

func _render(parent: Control, role: String, frame: Rect2) -> Control:
    var art := Control.new()
    art.name = "WorkArt"
    art.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(art,parent,frame)
    var box := Rect2(Vector2.ZERO,frame.size)
    var mid := box.size*.5
    match role:
        "application_box":
            var floor:=Control.new()
            floor.name="ApplicationBoxFloor"
            floor.mouse_filter=MOUSE_FILTER_IGNORE
            UI.place(floor,art,Rect2(49,74,box.size.x-98,box.size.y-146))
            GiftCarton.packing_tray(floor,true)
            if writer=="cover_letter" and packing_step==1:
                # Match the first sheet's landing instead of relaying it
                # at an unrelated size when the second slip is picked up.
                var fitted:=SOURCE.size*_box_sheet_fit(floor.size)
                Mail.place(floor,"zhou_sheet",Rect2(_box_sheet_center(floor.size,0)-fitted*.5,fitted))
        "application_parcel":
            GiftCarton.place(art,box,1 if writer=="portfolio" else 2)
        "carton_lid":
            GiftCarton.packing_lid(art)
        "packed_carton":
            packed_contents.call(art)
        "rae_folded":
            Mail.place_rae_enclosure(art,box)
        "folded":
            var visible_half := Vector2(box.size.x*.95,box.size.y*.74) if inserting else Vector2(box.size.x*.79,box.size.y*.63)
            var fold := Control.new()
            fold.mouse_filter = MOUSE_FILTER_IGNORE
            fold.clip_contents = true
            UI.place(fold,art,Rect2((box.size-visible_half)*.5,visible_half))
            _render(fold,folded_stock,Rect2(0,-visible_half.y,visible_half.x,visible_half.y*2))

        "personal_sheet","private_verso":
            Mail.place(art,Mail.COMMON_SHEET,box).modulate=Color("fbf3e6")
            if role=="private_verso":
                var outside:=UI.label(art,localized.call("收信人亲启","For the recipient only"),Rect2(box.size*Vector2(.10,.66),box.size*Vector2(.8,.26)),19,UI.INK)
                outside.name="PrivateOutside"
                outside.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
                outside.mouse_filter=MOUSE_FILTER_IGNORE
        "flap": pass
        "receipt":
            Mail.place(art,"cici_sheet",box)
            preload("res://scripts/campaign/letter_ink.gd").impression(art,"dog",box.size*PAW_CENTER,box.size.y*.15,-13,.83)
        "loupe":
            receipt_lens=ReceiptLens.new()
            receipt_lens.name="ReceiptLens"
            UI.place(receipt_lens,art,Rect2(mid-LENS_SIZE*.5,LENS_SIZE))
        "file":
            Mail.place(art,"thanks_sheet",box)
            Mail.place(art,"war_sheet",Rect2(8,20,box.size.x-16,box.size.y-20))
            _strip(art,mid+Vector2(-64,-53),Vector2(128,13),Color("a89168"))
        "parcel","lid":
            GiftCarton.place(art,box,mini(2,packing_step) if writer=="dog_gift" else 0,role=="lid")
        "outbox","dispatch_tray":
            var parcel := role=="dispatch_tray"
            var outside := Vector2(408,334) if parcel else SLOT_SIZE+Vector2(40,96)
            var inside := Vector2(368,264) if parcel else SLOT_SIZE
            var tray := UI.panel(art,Rect2(mid-outside*.5,outside),Color("8f6041"))
            tray.name="DispatchFrame"
            var rim := UI.style(Color("8f6041"),Color("614534"),6)
            rim.shadow_color = Color(0.18,0.11,0.08,0.35)
            rim.shadow_size = 7
            rim.shadow_offset = Vector2(0,5)
            tray.add_theme_stylebox_override("panel",rim)
            tray.mouse_filter = MOUSE_FILTER_IGNORE
            var opening := mid-inside*.5+Vector2(0,15 if parcel else 9)
            if not parcel:mail_slot=Rect2(frame.position+opening,inside)
            var recess := Color("634631") if parcel else Color("352823")
            var slit := UI.panel(art,Rect2(opening,inside),recess)
            slit.add_theme_stylebox_override("panel",UI.style(recess,Color("634731"),4))
            slit.mouse_filter = MOUSE_FILTER_IGNORE
            _strip(art,opening,Vector2(inside.x,10 if parcel else 5),Color("473021"))
            _strip(art,opening+Vector2(0,inside.y),Vector2(inside.x,3),Color("c08b5b"))
            if dispatching:
                var plate := Rect2(mid.x-92,mid.y-outside.y*.5+7,184,30)
                var brass:=UI.panel(art,plate,Color("bf9972"))
                brass.add_theme_stylebox_override("panel",UI.style(Color("d8b47b") if parcel else Color("e1c597"),Color("614534"),3))
                brass.mouse_filter=MOUSE_FILTER_IGNORE
                brass.name="DispatchPlaque"
                # One engraved line. Never measure wrapped text before the plaque has a width.
                var label:=Label.new()
                label.name="DispatchInk"
                label.text=localized.call("待运包裹","Outgoing parcels") if parcel else localized.call("发信格","Outgoing mail")
                label.add_theme_font_size_override("font_size",19)
                label.add_theme_color_override("font_color",Color("41291d"))
                label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
                label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
                label.mouse_filter=MOUSE_FILTER_IGNORE
                UI.place(label,brass,Rect2(Vector2.ZERO,plate.size))
        "stamp","tag":
            loose_quad=Marks.corners(box.grow(-3))
            loose_mark=Marks.print_mark(art,writer,loose_quad)
        "band": GiftCarton.swatch(art,Rect2(mid-Vector2(108,10),Vector2(216,20)),[GiftCarton.BAND[3],GiftCarton.BAND[0],GiftCarton.BAND[1],GiftCarton.BAND[2]])
        "pin":
            # The same round tack as the one seen on the wall the next morning.
            art.draw.connect(func():
                var cap:=mid-Vector2(0,5)
                var tip:=cap+Vector2(0,27)
                if not committing:
                    art.draw_line(cap,tip,Color("71675a"),3,true)
                    art.draw_line(cap-Vector2(1,0),tip-Vector2(1,0),Color("d9c7a9"),1.4,true)
                art.draw_circle(cap+Vector2(1.6,2.5),13,Color("64383188"),true,-1,true)
                art.draw_circle(cap,12,Color("9d5448"),true,-1,true)
                art.draw_circle(cap-Vector2(4,4),4,Color("e89e79"),true,-1,true))
        "pencil": place_pencil(art,mid)
        "ordinary_closed":
            var envelope := Mail.place(art, role, box)
            var material := ShaderMaterial.new()
            material.shader = Mail.STATIONERY
            material.set_shader_parameter("paper_stock", Color(.91, .81, .65, .42))
            envelope.get_child(0).material = material
        "standard_envelope","cat_pocket","rae_closed":
            reusable_envelope = LetterPocket.new()
            UI.place(reusable_envelope,art,box)
            var signed_rae:=role=="rae_closed"
            var artwork:=role if signed_rae else ("cat_closed" if role=="cat_pocket" else "ordinary_closed")
            reusable_envelope.configure(artwork,"",false,true,Color.WHITE,box)
            if signed_rae:reusable_envelope._pose(.78)
            reusable_envelope.mouse_filter = MOUSE_FILTER_IGNORE
            reusable_envelope.focus_mode = FOCUS_NONE
            reusable_envelope.show_period(envelope_period)
        "jo_sheet":
            var stock := Mail.place(art,role,box)
            stock.modulate = paper_tint
            stock.get_child(0).material = Mail.period_finish(packing_step if writer=="future_self" else envelope_period)
        _:
            var stock:=Mail.place(art,role,box)
            stock.modulate=paper_tint
            if role in ["thanks_sheet","cici_sheet"] and not public_signoff.is_empty():
                var page := Mail.stock_bounds(stock)
                var ink:=Label.new()
                ink.name="PublicLetterSignoff"
                ink.mouse_filter=MOUSE_FILTER_IGNORE
                ink.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
                ink.clip_text=true
                ink.add_theme_color_override("font_color",Color("4e433a"))
                ink.add_theme_font_size_override("font_size",18 if writer=="returned_mayor" else 21)
                # Give the empty label its real width before measuring the handwriting.
                UI.place(ink,stock,Rect2(page.position+page.size*Vector2(.12,.18),page.size*Vector2(.76,.67)))
                if writer=="returned_mayor":
                    # Reserve the lower quarter for the paw print. Longer
                    # replies use the blank left and right margins first.
                    ink.position=page.position+page.size*Vector2(.08,.105)
                    ink.size=page.size*Vector2(.84,.625)
                ink.text=public_signoff
                if writer=="returned_mayor" and ink.get_line_count()>ink.get_visible_line_count():
                    ink.add_theme_font_size_override("font_size",16)
            if role in ["cici_sheet","thanks_sheet"]:
                var edges:=Mail.stock_bounds(stock)
                if writer=="returned_mayor" and role=="cici_sheet":
                    preload("res://scripts/campaign/letter_ink.gd").impression(stock,"dog",edges.position+edges.size*Vector2(.77,.83),edges.size.x*.15,-11,.75)
                else:preload("res://scripts/campaign/letter_ink.gd").margin_art(stock,edges,writer,0)
    return art

# The pencil put down next to Anne's draft is the one used for the address.
func place_pencil(parent:Control,centre:Vector2)->Control:
    var body:=Control.new()
    body.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(body,parent,Rect2(centre-Vector2(73,8),Vector2(146,16)))
    body.pivot_offset=body.size*.5
    body.rotation=-.21
    _strip(body,Vector2(19,4),Vector2(129,15),Color("381d1666"))
    _strip(body,Vector2(17,0),Vector2(129,16),Color("663e2a"))
    _strip(body,Vector2(17,2),Vector2(109,12),Color("d79040"))
    _strip(body,Vector2(17,2),Vector2(109,4),Color("efbc60"))
    _strip(body,Vector2(17,11),Vector2(109,3),Color("bc6936"))
    _strip(body,Vector2(125,2),Vector2(10,12),Color("afbcac"))
    _strip(body,Vector2(125,2),Vector2(10,4),Color("e5ddb8"))
    _strip(body,Vector2(136,2),Vector2(8,12),Color("d57b64"))
    var nib:=Polygon2D.new()
    nib.polygon=PackedVector2Array([Vector2(-2,8),Vector2(18,0),Vector2(18,16)])
    nib.color=Color("ebc895")
    body.add_child(nib)
    var tip:=Polygon2D.new()
    tip.polygon=PackedVector2Array([Vector2(-3,8),Vector2(6,4.5),Vector2(6,11.5)])
    tip.color=Color("3d3430")
    body.add_child(tip)
    return body

func _strip(parent: Control, pos: Vector2, dimensions: Vector2, shade: Color) -> ColorRect:
    var strip := ColorRect.new()
    strip.color = shade
    strip.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(strip,parent,Rect2(pos,dimensions))
    return strip

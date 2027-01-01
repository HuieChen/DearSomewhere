extends RefCounted
## Drag the artwork itself, or pick it up and then activate its destination.
class Source extends Button:
    signal picked
    signal returned
    var station:Control
    var grip:Vector2
    var in_transit:=false
    var _routed:=false
    var _return_ink:Tween

    func begin_routed_drag()->void:
        # Take the full artwork, even when we caught it halfway back.
        if _return_ink and _return_ink.is_valid():_return_ink.kill()
        get_node("Face").modulate.a=1.0
        in_transit=true
        _routed=true

    func _get_drag_data(at:Vector2)->Variant:
        grip=at
        in_transit=true
        var preview:=Control.new()
        preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
        var face:=get_node("Face").duplicate(0) as Control
        preview.add_child(face)
        face.position-=at
        set_drag_preview(preview)
        picked.emit()
        self_modulate.a=.5
        get_node("Face").modulate.a=.32
        return self

    func _notification(what:int)->void:
        if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT] and in_transit and is_inside_tree():
            var viewport:=get_viewport()
            if viewport.gui_is_dragging() and viewport.gui_get_drag_data()==self:
                viewport.gui_cancel_drag()
        # Viewport broadcasts DRAG_END even to other mail left on this counter.
        if what==NOTIFICATION_DRAG_END and in_transit:
            in_transit=false
            if not is_instance_valid(get_node_or_null("Face")):return
            self_modulate.a=1.0
            var face:=get_node("Face") as Control
            var cancelled:=not is_drag_successful()
            if _routed and cancelled and face.is_visible_in_tree():
                _return_ink=face.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
                _return_ink.tween_property(face,"modulate:a",1.0,.085)
            else:face.modulate.a=1.0
            _routed=false
            if cancelled and not _finish_release():returned.emit()

    func _finish_release()->bool:
        return false

# A delivery carries its own action slip. Keep it off the dragged artwork
# without changing pickup, sorting or map drags that share Source.
class OfferedLetter extends Source:
    var lift_motion:Tween
    var comparing:=false
    var recipient:Destination
    var released_outside:=false
    var _pressed_here:=false
    var _released_here:=false
    var release_at:=Vector2.ZERO
    var lift_id:=0

    func _gui_input(event:InputEvent)->void:
        if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.canceled:
            released_outside=false
            _pressed_here=true
            _released_here=false
            # A second grip can start anywhere on the already lifted paper.
            grip=event.position
            set_process_input(true)

    # Windows can deliver a quick sweep with no intermediate motion, or
    # button-up over a different control than the last motion sample. Use
    # the actual release on the same portrait / label as the two-click path.
    func _finish_release()->bool:
        if not _released_here or not is_instance_valid(recipient):return false
        _released_here=false
        if station.get_meta("offering",false) or not is_visible_in_tree():return false
        if not recipient.visible:picked.emit()
        if not recipient.visible:return false
        recipient.received.emit(self)
        return true

    func _notification(what:int)->void:
        # A drop schedules the handover after DRAG_END. During that gap
        # and the flight itself the viewport no longer owns a drag.
        if what==NOTIFICATION_DRAG_END:
            _pressed_here=false
            _released_here=false
        if what not in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:return
        if is_inside_tree() and is_processing_input() and not in_transit:
            _withdraw()

    func _withdraw()->void:
        # Before the drag threshold the Button still owns the original click.
        # Clear that press too, or releasing the same finger lifts the letter again.
        if _pressed_here and not in_transit:
            disabled=true
            disabled=false
        _pressed_here=false
        _released_here=false
        var viewport:=get_viewport()
        if in_transit and viewport.gui_is_dragging() and viewport.gui_get_drag_data()==self:
            viewport.gui_cancel_drag() # DRAG_END returns the paper once.
        else:returned.emit()

    func _ready()->void:
        set_process_input(false)

    func _input(event:InputEvent)->void:
        var left:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
        if left and event.canceled:
            # A cancelled button-up over the label must not become a GUI drop.
            if _pressed_here or in_transit or (is_instance_valid(recipient) and recipient.visible):
                _withdraw()
            return
        if _pressed_here and left and not event.pressed:
            _pressed_here=false
            # With no motion event BaseButton can still emit pressed after
            # a distant release. Let it clear its native state but skip the tap.
            release_at=get_global_transform_with_canvas().affine_inverse()*event.position
            released_outside=not Rect2(Vector2.ZERO,size).has_point(release_at)
            _reset_release.call_deferred()
            if not is_instance_valid(recipient):return
            var local:Vector2=recipient.get_global_transform_with_canvas().affine_inverse()*event.position
            _released_here=recipient._has_point(local)
            # The viewport may still remember the previous hover when the
            # last pointer move and the release arrived together.
            if not in_transit:_finish_release()
            elif not _released_here:_withdraw()
            return
        var back:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT
        # Keep the quick Esc exit when no page or active gesture would be lost.
        if not back:
            if not event.is_action_pressed("ui_cancel"):return
            if not _pressed_here and not comparing and not in_transit and not station.get_meta("offering",false):return
        get_viewport().set_input_as_handled()
        _withdraw()

    func _reset_release()->void:
        released_outside=false

    func _get_drag_data(at:Vector2)->Variant:
        if not _pressed_here or station.get_meta("offering",false):return null
        get_node("Face/LetterAction").hide()
        return super._get_drag_data(at)

class Destination extends Button:
    signal received(item:Source)
    var station:Control

    # Keep the label at hand height, but accept the paper over the resident
    # too. Other stations have no portrait and retain their exact old bounds.
    var portrait_hit:=Rect2()

    func _has_point(at:Vector2)->bool:
        return Rect2(Vector2.ZERO,size).has_point(at) or portrait_hit.has_point(at)

    # A receiving mark appears only while the player has the letter in hand.
    func enable_receiving_mark() -> void:
        draw.connect(_draw_receiving_mark)
        for change:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
            change.connect(queue_redraw)

    func _draw_receiving_mark() -> void:
        var engaged:=has_focus() or is_hovered()
        var center:=Vector2(size.x*.5,74)
        var ink:=Color("574734")
        var stock:=Color("fff0cf")
        var paper:=Rect2(center-Vector2(12,20 if engaged else 25),Vector2(24,15))
        draw_rect(paper,stock)
        draw_rect(paper,ink,false,2,true)
        draw_polyline(PackedVector2Array([paper.position,paper.get_center()+Vector2(0,2),Vector2(paper.end.x,paper.position.y)]),ink,1.8,true)
        var tray:=PackedVector2Array([center+Vector2(-17,-8),center+Vector2(-14,2),center+Vector2(14,2),center+Vector2(17,-8)])
        draw_polyline(tray,ink,5,true)
        draw_polyline(tray,stock,2.4,true)

    func _can_drop_data(_at:Vector2,data:Variant)->bool:
        return data is Source and is_instance_valid(station) and data.station==station

    func _drop_data(at:Vector2,data:Variant)->void:
        if _can_drop_data(at,data):received.emit(data)

# Keep the first observation in view while comparing it with other sources.
# This control only holds a snapshot. Reading and cancelling never touch the save.
class FieldNotes extends Control:
    signal paper_handled(kind:String)
    const UI=preload("res://scripts/ui/paper_ui.gd")
    const MapPaper=preload("res://scripts/rebuild/final_paper_map.gd")
    var slip:Control
    var comparison:Label
    var pages:Array[String]=[]
    var page:=0
    var tab:Button
    var title:String

    func setup(sources:Array[String],envelope:Rect2,english:bool,inside_shop:bool)->void:
        name="FieldNotes"
        mouse_filter=Control.MOUSE_FILTER_IGNORE
        set_process_input(false)
        sources=sources.filter(func(line:String)->bool:return not line.strip_edges().is_empty())
        if sources.is_empty():return
        title="Journal" if english else "随信手记"
        tab=UI.tool_action(self,title,Rect2(envelope.get_center().x-132,envelope.end.y+6,264,58),_toggle)
        tab.name="ReadCarriedObservations"
        tab.add_theme_font_size_override("font_size",28)
        # Compare beside the envelope, above the street. Size once for the
        # tallest page so that turning back and forth never shifts the arrows.
        var paper_x:=640 if envelope.position.x<800 else 38
        slip=UI.stationery(self,Rect2(paper_x,40,922,444))
        slip.name="CarriedObservationSlip"
        slip.hide()
        var first:=_row("FieldObservation",26,UI.ACTION_INK)
        var first_source:Array[String]=[sources[0]]
        pages=MapPaper.source_pages(first_source,first,3)
        first.text=pages.pop_front()
        first.size.y=first.get_line_count()*44+4
        var bottom:=first.position.y+first.size.y
        var rest:Array[String]=sources.slice(1)
        if not pages.is_empty() or not rest.is_empty():
            comparison=_row("FieldComparison",bottom+18,Color("365c55"))
            pages.append_array(MapPaper.source_pages(rest,comparison,4))
            var lines:=1
            for words in pages:
                comparison.text=words
                lines=maxi(lines,comparison.get_line_count())
            comparison.size.y=lines*44+4
            bottom=comparison.position.y+comparison.size.y
            _turn(0)
        if pages.size()>1:
            var back:=UI.tool_action(slip,"◀",Rect2(361,bottom+10,82,64),_turn.bind(-1))
            back.name="PreviousFieldSource"
            back.accessibility_name="Previous note" if english else "上一条"
            var forward:=UI.tool_action(slip,"▶",Rect2(479,bottom+10,82,64),_turn.bind(1))
            forward.name="NextFieldSource"
            forward.accessibility_name="Next note" if english else "下一条"
            bottom+=74
        slip.size.y=bottom+26
        # Portraits stand higher behind an indoor shop counter.
        slip.position.y=872-slip.size.y if inside_shop else roundf(266-slip.size.y*.5)
        var stock:=slip.get_node("PaperStock") as NinePatchRect
        stock.size=slip.size
        # Carry the existing fibre at its native density within the cut edges.
        stock.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
        var grain:=TextureRect.new()
        grain.mouse_filter=Control.MOUSE_FILTER_IGNORE
        grain.self_modulate.a=.55
        grain.texture=preload("res://scripts/ui/paper_fibre.gd").MASK
        grain.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        grain.stretch_mode=TextureRect.STRETCH_TILE
        UI.place(grain,stock,Rect2(Vector2.ZERO,slip.size))

    func _row(id:String,y:float,ink:Color)->Label:
        var row:=UI.label(slip,"",Rect2(36,y,850,180),30,ink)
        row.name=id
        row.add_theme_font_override("font",UI.ACTION_FONT)
        row.add_theme_constant_override("line_spacing",-2)
        row.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        row.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        return row

    func _toggle()->void:
        slip.visible=not slip.visible
        set_process_input(slip.visible)
        paper_handled.emit("letter_fold" if slip.visible else "letter_return")
        _caption()

    func _caption()->void:
        tab.text=title+"  %d/%d"%[page+1,pages.size()] if slip.visible and pages.size()>1 else title

    func _turn(delta:int)->void:
        if pages.size()<2:return
        page=posmod(page+delta,pages.size())
        comparison.text=pages[page]
        paper_handled.emit("sheet_turn")
        _caption()

    func _input(event:InputEvent)->void:
        if not slip.is_visible_in_tree():return
        if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
            get_viewport().set_input_as_handled()
            _toggle()
            var mail:=get_parent().get_node_or_null("PresentEnvelope") as Control
            if mail:mail.grab_focus()
            return
        if pages.size()<2:return
        var step:=UI.paper_step(event,slip)
        if step==0:return
        get_viewport().set_input_as_handled()
        if event is InputEventMouseButton and (page+step<0 or page+step>=pages.size()):return
        _turn(step)

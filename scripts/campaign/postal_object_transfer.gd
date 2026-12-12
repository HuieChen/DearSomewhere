extends RefCounted
## Drag the artwork itself, or pick it up and then activate its destination.
class Source extends Button:
    signal picked
    signal returned
    var station:Control
    var grip:Vector2

    func _get_drag_data(at:Vector2)->Variant:
        grip=at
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
        if what==NOTIFICATION_DRAG_END and is_instance_valid(get_node_or_null("Face")):
            self_modulate.a=1.0
            get_node("Face").modulate.a=1.0
            if not is_drag_successful():returned.emit()

class Destination extends Button:
    signal received(item:Source)
    var station:Control

    # A receiving mark appears only while the player has the letter in hand.
    func enable_receiving_mark() -> void:
        draw.connect(_draw_receiving_mark)
        for change:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
            change.connect(queue_redraw)

    func _draw_receiving_mark() -> void:
        var engaged:=has_focus() or is_hovered()
        var center:=size*Vector2(.5,.75)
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
    const UI=preload("res://scripts/ui/paper_ui.gd")
    const MapPaper=preload("res://scripts/rebuild/final_paper_map.gd")
    var slip:Control
    var comparison:Label
    var pages:Array[String]=[]
    var page:=0
    var tab:Button
    var title:String

    func setup(sources:Array[String],envelope:Rect2,english:bool)->void:
        name="FieldNotes"
        mouse_filter=Control.MOUSE_FILTER_IGNORE
        set_process_input(false)
        if sources.is_empty():return
        title="Field notes" if english else "随信手记"
        tab=UI.tool_action(self,title,Rect2(envelope.get_center().x-132,envelope.end.y+6,264,58),_toggle)
        tab.name="ReadCarriedObservations"
        tab.add_theme_font_size_override("font_size",28)
        slip=UI.stationery(self,Rect2(104,574,1392,306))
        slip.name="CarriedObservationSlip"
        slip.hide()
        var first:=_row("FieldObservation",16,UI.ACTION_INK)
        pages=MapPaper.source_pages(sources,first,3)
        if pages.is_empty():
            tab.hide()
            return
        first.text=pages.pop_front()
        first.size.y=first.get_line_count()*44+4
        first.position.y=18
        var compare_at:=first.position.y+first.size.y+8
        slip.size.y=compare_at+(158 if not pages.is_empty() else 16)
        slip.position.y=882-slip.size.y
        slip.get_node("PaperStock").size=slip.size
        if not pages.is_empty():
            comparison=_row("FieldComparison",compare_at,Color("365c55"))
            _turn(0)
        if pages.size()>1:
            var back:=UI.tool_action(slip,"◀",Rect2(26,compare_at+34,76,68),_turn.bind(-1))
            back.name="PreviousFieldSource"
            back.accessibility_name="Previous note" if english else "上一条"
            var forward:=UI.tool_action(slip,"▶",Rect2(1290,compare_at+34,76,68),_turn.bind(1))
            forward.name="NextFieldSource"
            forward.accessibility_name="Next note" if english else "下一条"
            set_process_input(true)

    func _row(id:String,y:float,ink:Color)->Label:
        var row:=UI.label(slip,"",Rect2(118,y,1156,138),31,ink)
        row.name=id
        row.add_theme_font_override("font",UI.ACTION_FONT)
        row.add_theme_constant_override("line_spacing",-2)
        row.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        row.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        return row

    func _toggle()->void:
        slip.visible=not slip.visible
        _caption()

    func _caption()->void:
        tab.text=title+"  %d/%d"%[page+1,pages.size()] if slip.visible and pages.size()>1 else title

    func _turn(delta:int)->void:
        page=posmod(page+delta,pages.size())
        comparison.text=pages[page]
        _caption()

    func _input(event:InputEvent)->void:
        if not slip.is_visible_in_tree():return
        if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
            _turn(1 if event.keycode==KEY_PAGEDOWN else -1)
            get_viewport().set_input_as_handled()

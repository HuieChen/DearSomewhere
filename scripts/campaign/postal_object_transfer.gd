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

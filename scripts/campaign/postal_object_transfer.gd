extends RefCounted
## Drag the artwork itself, or pick it up and then activate its destination.
class Source extends Button:
    signal picked
    signal returned
    var station:Control

    func _get_drag_data(at:Vector2)->Variant:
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

    func _can_drop_data(_at:Vector2,data:Variant)->bool:
        return data is Source and is_instance_valid(station) and data.station==station

    func _drop_data(at:Vector2,data:Variant)->void:
        if _can_drop_data(at,data):received.emit(data)

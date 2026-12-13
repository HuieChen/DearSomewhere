extends Control
## One visible grip in the same canvas as the desk. Use the routed event in
## viewport coordinates, even when the system pointer is in another window.
static func place(surface:Control,art:Control,origin:Vector2)->Control:
    var grip:Control=new()
    grip.name="HeldPost"
    grip.mouse_filter=Control.MOUSE_FILTER_IGNORE
    grip.z_index=20
    grip.position=surface.get_global_transform().affine_inverse()*origin
    surface.add_child(grip)
    grip.add_child(art)
    return grip

const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const CARRY_SCALE:=.52

static func offset_for(dimensions:Vector2)->Vector2:
    return Vector2(8,-9)-dimensions*CARRY_SCALE

static func lift(source:Transfer.Source,at:Vector2,clear_tip:bool)->void:
    var sheet:Control=source.get_node("Face")
    var print_copy:=sheet.duplicate(0) as Control
    print_copy.position-=at
    var grip:=place(source.get_parent(),print_copy,source.get_global_transform()*at)
    if clear_tip:
        # Leave the pencil point free so the player can see the destination.
        var rise:=grip.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        rise.tween_property(print_copy,"scale",Vector2.ONE*CARRY_SCALE,.12)
        rise.tween_property(print_copy,"position",offset_for(print_copy.size),.12)
    # The routed preview bypasses Source._get_drag_data. Enrol only this
    # source in its normal release/cancel cleanup, including a rejected bag.
    source.in_transit=true
    sheet.modulate.a=.32

func _input(event:InputEvent)->void:
    if event is InputEventMouseMotion:
        var surface:=get_parent() as Control
        position=surface.get_global_transform_with_canvas().affine_inverse()*event.position

func _notification(what:int)->void:
    if what==NOTIFICATION_DRAG_END:
        hide()
        set_process_input(false)
        queue_free()

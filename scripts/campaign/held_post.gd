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
var clear_caption:=Rect2()
var exchange_with:=Rect2()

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
        rise.tween_property(print_copy,"scale",Vector2.ONE*CARRY_SCALE,.105)
    else:grip.set_process(false)
    # The routed preview bypasses Source._get_drag_data. Enrol only this
    # source in its normal release/cancel cleanup, including a rejected bag.
    source.in_transit=true
    sheet.modulate.a=.32

func _process(delta:float)->void:
    if not is_visible_in_tree() or get_child_count()==0:return
    var paper:=get_child(0) as Control
    var extent:=paper.size*paper.scale
    # The grip owns the event position. Only the illustration can move to
    # clear a destination, another piece of mail, or the edge of the screen.
    var space:=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect().grow(-8)
    var far:=space.end-extent
    var offset:=offset_for(paper.size)
    if exchange_with.has_area():
        var other:=get_global_transform().affine_inverse()*exchange_with
        offset=Vector2(other.end.x+10,-extent.y*.5)
    elif offset.y<space.position.y:
        # Keep the cursor clear while moving along the upper edge.
        offset.x=-extent.x-10 if space.position.x<=-extent.x-10 else 10.0
    offset=offset.clamp(space.position,far)
    if clear_caption.has_area():
        var strip:=get_global_transform().affine_inverse()*clear_caption.grow(10)
        if strip.intersects(Rect2(offset,extent)):
            if strip.position.x-extent.x>=space.position.x:offset.x=strip.position.x-extent.x
            elif strip.end.x<=far.x:offset.x=strip.end.x
            elif strip.position.y-extent.y>=space.position.y:offset.y=strip.position.y-extent.y
            else:offset.y=strip.end.y
    paper.position=paper.position.move_toward(offset,3200.0*delta).clamp(space.position,far)

func _input(event:InputEvent)->void:
    if event is InputEventMouseMotion:
        var surface:=get_parent() as Control
        position=surface.get_global_transform_with_canvas().affine_inverse()*event.position

func _notification(what:int)->void:
    if what==NOTIFICATION_DRAG_END:
        hide()
        set_process(false)
        set_process_input(false)
        queue_free()

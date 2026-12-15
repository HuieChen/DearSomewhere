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
const RESPONSE:=48.0
var clear_caption:=Rect2()
var exchange_with:=Rect2()
var _lift_age:=0.0
var _velocity:=Vector2.ZERO
var _beside:=false
var _on_right:=false

static func offset_for(dimensions:Vector2)->Vector2:
    return Vector2(8,-9)-dimensions*CARRY_SCALE

static func lift(source:Transfer.Source,at:Vector2,clear_tip:bool)->void:
    var sheet:Control=source.get_node("Face")
    source.begin_routed_drag()
    var print_copy:=sheet.duplicate(0) as Control
    print_copy.position-=at
    var grip:=place(source.get_parent(),print_copy,source.get_global_transform()*at)
    if not clear_tip:grip.set_process(false)
    sheet.modulate.a=.32

func _process(delta:float)->void:
    if not is_visible_in_tree() or get_child_count()==0:return
    var paper:=get_child(0) as Control
    # Scale and distance follow the same critically damped response. Use the
    # resting footprint to decide which side fits, even mid-lift.
    _lift_age=minf(_lift_age+delta,.18)
    var phase:=RESPONSE*_lift_age
    var remaining:float=(1.0+phase)*exp(-phase) if _lift_age<.18 else 0.0
    paper.scale=Vector2.ONE*lerpf(CARRY_SCALE,1.0,remaining)
    var extent:=paper.size*CARRY_SCALE
    # The grip owns the event position. Only the illustration can move to
    # clear a destination, another piece of mail, or the edge of the screen.
    var space:=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect().grow(-8)
    var far:=space.end-extent
    var offset:=offset_for(paper.size)
    if exchange_with.has_area():
        var other:=get_global_transform().affine_inverse()*exchange_with
        offset=Vector2(other.end.x+10,-extent.y*.5)
    else:
        # At a corner a one-pixel reversal must not send a full envelope
        # across the pointer twice. Wait for room before switching back.
        _beside=space.position.y>offset.y-(12.0 if _beside else 0.0)
        if _beside:
            _on_right=-space.position.x<extent.x+(26.0 if _on_right else 10.0)
            offset.x=10.0 if _on_right else -extent.x-10.0
        else:_on_right=false
    offset=offset.clamp(space.position,far)
    if clear_caption.has_area():
        var strip:=get_global_transform().affine_inverse()*clear_caption.grow(10)
        if strip.intersects(Rect2(offset,extent)):
            if strip.position.x-extent.x>=space.position.x:offset.x=strip.position.x-extent.x
            elif strip.end.x<=far.x:offset.x=strip.end.x
            elif strip.position.y-extent.y>=space.position.y:offset.y=strip.position.y-extent.y
            else:offset.y=strip.end.y
    var gap:=paper.position-offset
    var step:=(_velocity+RESPONSE*gap)*delta
    var decay:=exp(-RESPONSE*delta)
    var next:=offset+(gap+step)*decay
    _velocity=(_velocity-RESPONSE*step)*decay
    paper.position=next.clamp(space.position,space.end-paper.size*paper.scale)
    if paper.position.x!=next.x:_velocity.x=0.0
    if paper.position.y!=next.y:_velocity.y=0.0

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

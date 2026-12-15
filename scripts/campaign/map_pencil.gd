extends Control
## While the existing pencil is out, a tap and a hand-drawn loop share
## the map's save / undo path. Never follow a line to a different street.
const UI = preload("res://scripts/ui/paper_ui.gd")
const INK := Color("894436")
const TAP := 12.0
var map:Control
var panel:Control
var points:=PackedVector2Array()
var tapped:Button
var fade:Tween
var tracing:=false
var fading:=false

func install(chart:Control)->void:
    name="RoutePencil"
    map=chart
    panel=map.get_parent()
    mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(self,panel,Rect2(map.position,map.size))
    z_index=3

func _cancel()->void:
    if fade:fade.kill()
    tracing=false
    fading=false
    tapped=null
    points.clear()
    modulate.a=1.0
    queue_redraw()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and tracing:_cancel()

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or not panel.get_meta("pinning_hunch",false):
        if tracing:_cancel()
        return
    var viewport:=get_viewport()
    if viewport.gui_is_dragging():return
    var trail:=panel.get_node_or_null("LetterTrail")
    if trail!=null and trail.held:return
    if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
        _cancel()
        panel.get_node("MapHunch").pressed.emit()
        viewport.set_input_as_handled()
        return
    if event is InputEventKey and event.pressed and tracing:
        _cancel()
        return
    if not event is InputEventMouse:return
    var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
    if event is InputEventMouseMotion and tracing:
        viewport.set_input_as_handled()
        _append(p)
        return
    if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:return
    if event.pressed:
        if not Rect2(Vector2.ZERO,size).has_point(p) or map._host().busy:return
        var close:=panel.get_node("ClosePaperMap") as Button
        if close.get_global_rect().has_point(event.position):return
        _cancel()
        tapped=map._hotspot_at(event.position)
        tracing=true
        points.append(p)
    elif tracing:
        _append(p)
        var chosen:Button
        if points.size()==1:
            if tapped==map._hotspot_at(event.position):chosen=tapped
        else:
            chosen=_enclosed_building()
        tracing=false
        if is_instance_valid(chosen) and not map._host().busy:
            chosen.pressed.emit()
        if points.size()>1:
            fading=true
            fade=create_tween()
            fade.tween_property(self,"modulate:a",0,.20)
            fade.tween_callback(_cancel)
        else:_cancel()
    else:return
    viewport.set_input_as_handled()

func _append(p:Vector2)->void:
    if points.size()>=512:return
    if points[-1].distance_to(p)<(TAP if points.size()==1 else 3.0):return
    if points.size()==1:map._host().sound.play("letter_slide",-7.0)
    points.append(p.clamp(Vector2.ZERO,size))
    queue_redraw()

func _enclosed_building()->Button:
    if points.size()<6:return null
    var box:=Rect2(points[0],Vector2.ZERO)
    var twice_area:=0.0
    for i in points.size():
        box=box.expand(points[i])
        twice_area+=points[i-1].cross(points[i])
    # A streak across a row of buildings, a scribble and a wide-open C
    # mustn't pin whatever happened to be at the release point.
    if minf(box.size.x,box.size.y)<32 or absf(twice_area)<box.get_area()*.64:return null
    if points[0].distance_to(points[-1])>box.size.length()*.32:return null
    var target:Button
    for child in map.get_children():
        if not child is Button or not str(child.name).begins_with("Map_"):continue
        if not Geometry2D.is_point_in_polygon(child.get_rect().get_center(),points):continue
        if target!=null:return null
        target=child
    return target

func _draw()->void:
    if points.size()<2:return
    draw_polyline(points,INK,3.1,true)
    if not fading:
        draw_circle(points[0],3,INK,true,-1,true)
        draw_circle(points[-1],4,INK,true,-1,true)

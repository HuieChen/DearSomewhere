extends Control
## Work in envelope coordinates so the grip follows the same fibres at every window size.
signal opened
signal cue(kind:String)

const Art = preload("res://scripts/campaign/campaign_art.gd")
const Cord = preload("res://scripts/campaign/first_letter_cord.gd")
const BODY := Rect2(210, 551, 1080, 700)
const CLOSED_IMAGE := Rect2(165, 490, 1170, 850)
const OPEN_IMAGE := Rect2(190, 267, 1115, 1040)
const MOUTH_Y := 730.0
const BUTTON := Vector2(769, 750)
const STRING_END := Vector2(1044, 820)
const WINDING_CENTER := Vector2(769, 990)
const UNWIND_ANGLE := TAU - 1.22
# The blocker sits inside the painted paper button. The visible cord runs at
# radius 63, so tracing that rim must not erase the player's completed winding.
const MIN_GRIP_RADIUS := 52.0
const MAX_GRIP_RADIUS := 560.0
const KEY_TURN := PI / 12.0
var art:Texture2D=Art.texture("grandmother_closed")
var open_art:Texture2D=Art.texture("grandmother_opened")
var cord_art:Texture2D=Art.texture("grandmother_cord")
var lift:=0.0:
    set(value):
        lift=value
        queue_redraw()
var flap:=0.0:
    set(value):
        flap=value
        queue_redraw()
var slip:=0.0:
    set(value):
        slip=value
        queue_redraw()
var pulling:=false
var opening:=false
var armed:=false
var rubbed:=false
var motion:Tween
var end_point:=STRING_END
var grab_offset:=Vector2.ZERO
var unwound:=0.0
var grip_start_winding:=0.0
var keyboard_grip:=false

func _ready()->void:
    preload("res://scripts/campaign/authored_mail.gd").filter_paper(self)
    mouse_default_cursor_shape=CURSOR_DRAG
    set_process(false)

func _has_point(point:Vector2)->bool:
    var pixel:=BODY.position+point/size*BODY.size
    return pixel.distance_to(end_point)<=48.0

func _gui_input(event:InputEvent)->void:
    if opening:return
    if event.is_action_pressed("ui_accept"):
        if armed:open_seal()
        else:keyboard_grip=true
        accept_event();return
    if event.is_action_pressed("ui_right",true) or event.is_action_pressed("ui_left",true):
        keyboard_grip=true
        var turn:=KEY_TURN if event.is_action_pressed("ui_right",true) else -KEY_TURN
        var radial:=end_point-WINDING_CENTER
        if radial.length()<MIN_GRIP_RADIUS+8.0:
            radial=Vector2.from_angle(radial.angle())*(MIN_GRIP_RADIUS+12.0)
            end_point=WINDING_CENTER+radial
        _move_end(WINDING_CENTER+radial.rotated(turn))
        accept_event();return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            _stop_motion()
            pulling=true
            keyboard_grip=false
            rubbed=false
            grip_start_winding=unwound
            grab_offset=end_point-(BODY.position+event.position/size*BODY.size)
        elif pulling:
            _track(event.position)
            pulling=false
            if not event.canceled and armed:
                open_seal()
            else:
                _settle()
        accept_event()
    elif event is InputEventMouseMotion and pulling:
        _track(event.position)
        accept_event()

func _track(point:Vector2)->void:
    _move_end(BODY.position+point/size*BODY.size+grab_offset)

func _move_end(point:Vector2)->void:
    var radial:=point-WINDING_CENTER
    var previous:=end_point-WINDING_CENTER
    var next:=radial.limit_length(MAX_GRIP_RADIUS)
    var closest:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous,next)
    if closest.length()<MIN_GRIP_RADIUS:
        # Stop at the first contact, instead of letting the tip cross the button
        # and resetting a half-completed turn. Moving around its rim resumes
        # immediately; moving through its centre cannot manufacture winding.
        var travel:=next-previous
        var length_squared:=travel.length_squared()
        if length_squared>0.0001:
            var b:=2.0*previous.dot(travel)
            var c:=previous.length_squared()-MIN_GRIP_RADIUS*MIN_GRIP_RADIUS
            var discriminant:=maxf(0.0,b*b-4.0*length_squared*c)
            var contact:=clampf((-b-sqrt(discriminant))/(2.0*length_squared),0.0,1.0)
            next=previous+travel*contact
            next=next.normalized()*(MIN_GRIP_RADIUS+0.01)
    # The same angle drives the visible winding and the completion gate.
    # No distance pull or final-arc tolerance is allowed to finish the gesture.
    unwound=clampf(unwound+previous.angle_to(next),0.0,UNWIND_ANGLE)
    end_point=WINDING_CENTER+next
    lift=unwound/UNWIND_ANGLE
    armed=unwound>=UNWIND_ANGLE-0.00001
    if not rubbed and end_point.distance_to(STRING_END)>13.0:
        rubbed=true
        cue.emit("cord_friction")
    queue_redraw()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and pulling:
        pulling=false
        _settle()

func _stop_motion()->void:
    if motion and motion.is_valid():motion.kill()

func _settle()->void:
    _stop_motion()
    # Put the released tip within reach even if mouse capture ended off the desk.
    var canvas:=get_global_transform_with_canvas()
    var tip:=canvas*((end_point-BODY.position)/BODY.size*size)
    var view:=get_viewport_rect().grow(-16.0)
    var visible_tip:=tip.clamp(view.position,view.end)
    if not visible_tip.is_equal_approx(tip):
        end_point=BODY.position+(canvas.affine_inverse()*visible_tip)/size*BODY.size
    grip_start_winding=unwound
    queue_redraw()

func open_seal()->void:
    if opening or not armed:return
    opening=true
    pulling=false
    _stop_motion()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if not rubbed:
        rubbed=true
        cue.emit("cord_friction")
        motion.tween_property(self,"lift",.88,.115)
    motion.tween_callback(func():cue.emit("cord_release"))
    motion.tween_property(self,"slip",1.0,.13)
    motion.tween_property(self,"flap",1.0,.25)
    motion.tween_callback(opened.emit)

func _draw()->void:
    var ratio:=size/BODY.size
    if flap>0.0 and open_art:
        var lip:=(MOUTH_Y-BODY.position.y)*ratio.y
        var top:=Rect2(OPEN_IMAGE.position,Vector2(OPEN_IMAGE.size.x,MOUTH_Y-OPEN_IMAGE.position.y))
        var bottom:=Rect2(top.position.x,MOUTH_Y,top.size.x,OPEN_IMAGE.end.y-MOUTH_Y)
        var left:=(top.position.x-BODY.position.x)*ratio.x
        var height:=top.size.y*ratio.y*smoothstep(0.0,1.0,flap)
        draw_texture_rect_region(open_art,Rect2(left,lip,bottom.size.x*ratio.x,bottom.size.y*ratio.y),bottom)
        if height>.1:draw_texture_rect_region(open_art,Rect2(left,lip-height,top.size.x*ratio.x,height),top)
    if flap>=1.0 or not art:return
    var opacity:=1.0-smoothstep(.04,.86,flap)
    draw_set_transform(-BODY.position*ratio,0.0,ratio)
    draw_texture_rect_region(art,CLOSED_IMAGE,CLOSED_IMAGE,Color(1,1,1,opacity))
    if pulling or keyboard_grip or end_point!=STRING_END or opening:
        Cord.draw_on(self,cord_art,art,end_point,unwound,slip,opacity)
        _button_face(BUTTON,Vector2(65,58),opacity)
        _button_face(WINDING_CENTER,Vector2(66,59),opacity)
    draw_set_transform(Vector2.ZERO)


func _button_face(center:Vector2,radius:Vector2,opacity:float)->void:
    var points:=PackedVector2Array()
    var uv:=PackedVector2Array()
    for i in 48:
        var point:=center+Vector2.from_angle(TAU*i/48.0)*radius
        points.append(point)
        uv.append(point/art.get_size())
    draw_polygon(points,PackedColorArray([Color(1,1,1,opacity)]),uv,art)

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
const UNWIND_ANGLE := Cord.WOUND_ARC
# Motion across the button does not unwind it. This is a progress guard, not a
# collider: the held free end must keep following the pointer over the cap.
const MIN_GRIP_RADIUS := 52.0
const KEY_TURN := PI / 12.0
static func add_address(face:Control,bounds:Rect2,english:bool)->Label:
    var font:=preload("res://scripts/rebuild/character_handwriting.gd").font_for("外婆")
    var origin:=bounds.position+bounds.size*Vector2(.085,.62)
    var scale_factor:=bounds.size.x/628.0
    for row in [["Anne",33,0],["Hold for collection" if english else "邮局留交",17,36]]:
        var label:=Label.new()
        label.name="OutsideAddress" if row[2]==0 else "HoldForCollection"
        label.text=row[0]
        label.mouse_filter=Control.MOUSE_FILTER_IGNORE
        label.add_theme_font_override("font",font)
        label.add_theme_font_size_override("font_size",row[1])
        label.add_theme_color_override("font_color",Color("554236"))
        face.add_child(label)
        label.position=origin+Vector2(0,row[2])*scale_factor
        label.scale=Vector2.ONE*scale_factor
    return face.get_node("HoldForCollection") as Label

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
var released_slack:=0.0:
    set(value):
        released_slack=value
        queue_redraw()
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
            released_slack=0.0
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
    var next:=radial
    var closest:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous,next)
    # The same angle drives the visible winding and the completion gate.
    # Reject angular credit on a chord through the cap, while retaining the
    # completed winding and updating the tip to the actual hand position.
    # Otherwise a held pointer on the far side leaves the tip stuck forever at
    # the first near-side contact and subsequent motion cannot resume.
    if closest.length()>=MIN_GRIP_RADIUS:
        unwound=clampf(unwound+next.angle_to(previous),0.0,UNWIND_ANGLE)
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
    # Let a stretched loose end fall back onto the envelope. Clamping only to the
    # window can leave it behind another control or too far away to finish a turn.
    # Returning the tip never awards winding.
    var rest_vector := (end_point - WINDING_CENTER).limit_length(STRING_END.distance_to(WINDING_CENTER))
    var paper := BODY.grow(-24.0)
    end_point = (WINDING_CENTER + rest_vector).clamp(paper.position, paper.end)
    var canvas:=get_global_transform_with_canvas()
    var tip:=canvas*((end_point-BODY.position)/BODY.size*size)
    var view:=get_viewport_rect().grow(-16.0)
    var visible_tip:=tip.clamp(view.position,view.end)
    if not visible_tip.is_equal_approx(tip):
        end_point=BODY.position+(canvas.affine_inverse()*visible_tip)/size*BODY.size
    released_slack=1.0
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(self,"released_slack",0.0,.24)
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
    if pulling or keyboard_grip or end_point!=STRING_END or released_slack>0.0 or opening:
        Cord.draw_on(self,cord_art,art,end_point,unwound,slip,opacity,released_slack)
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
